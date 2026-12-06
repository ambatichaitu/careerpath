# CareerPath — Resume Upload Bug Fix Report

**Branch:** `fix/resume-upload-web` (branched from `main` / `v2.4.0-stable` @ `3c59a42`)  
**Status:** **FIXED & VERIFIED LOCALLY IN CHROME AGAINST LIVE SUPABASE — AWAITING DEPLOYMENT APPROVAL**  
*(Production `main`, Render, and Firebase Hosting have NOT been modified yet.)*

---

## 1. Exact Root Cause
When a newly registered (verified) student signed in for the first time, `AuthGate` checked `GET /api/v1/profile`, received `404 Not Found` (because no row existed in `student_profiles`), and routed the user directly into `OnboardingWizardScreen`.

In Step 3 of `OnboardingWizardScreen` (`_pickAndUploadResumePdf()`), tapping **"Upload PDF Resume"** calls `POST /api/v1/resumes` **before** final onboarding submission (`"Build Roadmap & Dashboard"` -> `PUT /api/v1/profile`). Inside `StorageService.save_student_resume()`, uploading the PDF bytes to the private Supabase `resumes` bucket succeeded, but `database.create_file_record()` then inserted metadata into `student_files`, which enforces a foreign key:

```sql
firebase_uid TEXT NOT NULL REFERENCES student_profiles(firebase_uid) ON DELETE CASCADE
```

Live Supabase PostgreSQL rejected the insert with error code `23503` (`student_files_firebase_uid_fkey` constraint violation), triggering automatic storage rollback and returning **HTTP `500 Internal Server Error`**:
> `{"detail":"Database error recording file metadata. Storage object was safely rolled back."}`

*(The exact same foreign-key failure also affected pre-onboarding `POST /api/v1/profile-image` calls. Offline `pytest` missed the defect previously because `_mock_files` in `database.py` did not enforce `_mock_profiles` foreign-key presence, and the pre-deploy live integration script had called `PUT /api/v1/profile` before uploading a resume.)*

---

## 2. Browser Console & Network Reproduction Findings
Using Chromium (`webview_browser`) connected to the actual Flutter Web `OnboardingWizardScreen` bundle (`file_picker 13.3.0` + `http 1.6.0` `BrowserClient`) and a local FastAPI instance connected to **live Supabase**:
- **Before Fix:**
  - `FilePicker.pickFiles` opened Chrome's `filechooser`, read `sample_resume.pdf` (`918` bytes) cleanly, and `http.MultipartRequest` dispatched `POST http://127.0.0.1:8013/api/v1/resumes` (`multipart/form-data`, `content-length: 1187`).
  - Backend returned **`HTTP 500`** (`{"detail":"Database error recording file metadata. Storage object was safely rolled back."}`), surfacing red SnackBar: `"Resume upload failed: Database error recording file metadata. Storage object was safely rolled back."` and `0` uncaught JS console errors.
- **Live Render CORS Preflight Check:** `OPTIONS https://careerpath-api-xf3m.onrender.com/api/v1/resumes` with `Origin: https://careerpath-26fa0.web.app` returned `HTTP 200` with `access-control-allow-origin: https://careerpath-26fa0.web.app` and `access-control-allow-credentials: true`.

---

## 3. Affected Source Files & Implemented Solution

| File | Change Summary |
| :--- | :--- |
| `backend/careerpath/database.py` | Added `ensure_student_profile_exists(firebase_uid, email, full_name)` using non-destructive `ON CONFLICT (firebase_uid) DO NOTHING` (`upsert(..., on_conflict="firebase_uid", ignore_duplicates=True)`), preserving existing student profiles and keeping `onboarding_completed=False` until Step 3 submission. Added foreign-key presence check to `_mock_files` in `create_file_record()` under `is_explicit_test_mode()`. |
| `backend/careerpath/main.py` | Called `await run_in_threadpool(ensure_student_profile_exists, auth_user.uid, auth_user.email)` in `upload_student_resume()` (`POST /api/v1/resumes`) and `upload_profile_image()` (`POST /api/v1/profile-image`) prior to invoking `StorageService`. |
| `backend/careerpath/lib/screens/onboarding_wizard_screen.dart` | Added `_isPickingResume` duplicate-click guard, client-side `.pdf` extension check, empty-file guard, client-side `5 MB` limit feedback, updated empty-skill message, and `silentError: true` for background `_loadUploadedResumes()` refresh after upload. |
| `backend/careerpath/lib/services/api_service.dart` | Extended multipart upload timeouts (`uploadResume`, `uploadProfileImage`) from `40s` to `60s` for Render Free cold-start tolerance. |
| `backend/careerpath/test_backend.py` | Added `test_stage10_fresh_onboarding_resume_and_image_without_prior_profile` and `test_stage10_comprehensive_pdf_resume_edge_cases`. |
| `backend/careerpath/test/widget_test.dart` | Added Stage 10 widget regression test for `OnboardingWizardScreen` Step 3 resume controls & stability. |

---

## 4. Before-and-After Behavior
- **Before:** Fresh onboarding students clicking `"Upload PDF Resume"` always received HTTP `500` after Supabase Storage rollback; skill extraction dialog never appeared.
- **After (Observed in Chromium against Live Supabase):**
  1. Selecting `sample_resume.pdf` (`918` bytes) immediately sends `POST /api/v1/resumes` -> **`HTTP 200 OK`** (`extracted_skills: ["Docker", "Kubernetes", "Python", "React", "SQL"]`).
  2. Background `GET /api/v1/resumes` -> **`HTTP 200 OK`**.
  3. **"Review Extracted Skills"** dialog opens with all `5` skills pre-selected; clicking `Confirm (5)` updates `Manage Saved Resumes (1)`, shows `"Uploaded "sample_resume.pdf" • 5 skills confirmed!"`, and keeps selected skills synced.
  4. Clicking Delete triggers `DELETE /api/v1/resumes/{id}` -> **`HTTP 200 OK`**, resetting `Manage Saved Resumes (0)` cleanly (`0` console errors).

---

## 5. Regression & Edge-Case Verification Results

| Check | Scope | Result |
| :--- | :--- | :--- |
| `python -m pytest test_backend.py -v` | All `61` backend tests (incl. fresh-onboarding resume/image w/o prior profile, multi-page PDF, spaced filenames, empty-skill PDF, empty file, corrupted PDF, `.txt`, AES-256 encrypted PDF, `>5 MB`, `>15` pages, expired token `401`, cross-student `404` isolation) | **61 / 61 PASSED** (`52.81s`) |
| `flutter analyze` | Full Flutter codebase static analysis | **0 issues found** (`6.1s`) |
| `flutter test` | Full Flutter test suite (`session_caching_test.dart` + `widget_test.dart`) | **23 / 23 PASSED** (`5s`) |
| `flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true` | Production Flutter Web release build (`lib/main.dart`) | **Built `build/web`** (`42.7s`) |
| Chromium Browser Upload Verification (`2d0335a7`) | Live Supabase backend (`127.0.0.1:8013`) + Flutter Web (`127.0.0.1:3013`) | **PASSED** (`POST 200`, `GET 200`, dialog confirm, `DELETE 200`, `0` console errors) |

---

## 6. Deployment Requirements & Commands (Pending Approval)
- **Requires:** **Both Backend (Render) and Frontend (Firebase Hosting)** deployment.
  - **Backend deployment is mandatory** to resolve the live HTTP `500` FK failure (`ensure_student_profile_exists` in `database.py` + `main.py`).
  - **Frontend deployment is recommended** to deliver the client-side `5 MB` / `.pdf` pre-check, double-tap picker guard, and `60s` upload timeout.
- **Production `v2.4.0-stable` (`3c59a42`) Rollback Preserved:** Existing release tag and backups remain untouched (`student_profiles` intact).

### Deployment Commands (Run After User Approval)
```powershell
# 1. Commit fix branch, merge into main, and push to trigger Render backend deploy
cd C:\Users\ambat\OneDrive\Desktop\careerpath
git add -u
git add careerpath_stability_report/CAREERPATH_RESUME_UPLOAD_FIX_REPORT.md
git commit -m "fix(resumes): ensure onboarding student profile exists before student_files insert and harden web PDF upload"
git checkout main
git merge --no-ff fix/resume-upload-web -m "Merge branch 'fix/resume-upload-web' into main"
git push origin main

# 2. Verify updated Render backend health after deploy
Invoke-RestMethod https://careerpath-api-xf3m.onrender.com/
Invoke-RestMethod https://careerpath-api-xf3m.onrender.com/api/v1/database/health

# 3. Build & deploy Flutter Web to Firebase Hosting
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath
flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true
firebase.cmd deploy --only hosting --project careerpath-26fa0
```

### Rollback Commands
```powershell
cd C:\Users\ambat\OneDrive\Desktop\careerpath
git checkout main
git revert -m 1 --no-edit HEAD
git push origin main
# Re-deploy previous Firebase Hosting release from Console or rebuild from v2.4.0-stable:
git checkout v2.4.0-stable -- backend/careerpath
```

---

## 7. Remaining Limitations & Live Production Verification Note
- Production (`https://careerpath-26fa0.web.app` + `https://careerpath-api-xf3m.onrender.com`) currently still runs `3c59a42` (`v2.4.0-stable`) until deployment approval is given; after deploying, perform one live browser PDF upload test using an authorized test account on `https://careerpath-26fa0.web.app`.
- All existing recommendation, authentication, skill-gap, chat, storage privacy, and student isolation behaviors remain intact.
