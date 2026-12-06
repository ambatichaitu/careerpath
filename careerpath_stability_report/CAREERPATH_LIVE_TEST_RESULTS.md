# CareerPath — Verification & Live Test Results (`v2.4.0`)

This report strictly separates **(A) Automated Unit/Widget Tests**, **(B) Live Supabase End-to-End Integration Testing**, **(C) Live Production API & Browser Verification**, and **(D) Interactive Live Auth Flows Pending Manual User Verification**.

---

## A. Automated Test Suites (Verified on `careerpath-stability-fixes` Pre-Merge, Unchanged Code in `3c59a42`)
- **Backend Pytest (`python -m pytest test_backend.py -v`):** **59 / 59 PASSED** in `39.16s` (isolated mock-store mode via `conftest.py`, `TESTING=true`).
- **Flutter Static Analysis (`flutter analyze`):** **0 issues found** (`5.8s`).
- **Flutter Test Suite (`flutter test`):** **22 / 22 PASSED** (`session_caching_test.dart` + `widget_test.dart`, `5s`).
- **Production Web Build (`flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true`):** **Built `build/web`** (`53.5s` on `main`); verified `index.html`, `main.dart.js`, `favicon.png`, `icons/`, `assets/FontManifest.json`, `careerpath-api-xf3m.onrender.com`, and `My Private Resumes`.

---

## B. Live Supabase Database & Storage Integration Testing (`run_phase2_live_integ.py`)
Executed locally against **live Supabase PostgreSQL & Storage (`TESTING=false`)** using isolated synthetic test UIDs (`phase2_integ_a_*`, `phase2_integ_b_*`) cleanly deleted afterward (`student_profiles` count `21` before -> `21` after):
- **Database Health & Schema (`13/13` tables + `2` private buckets):** Verified `student_profiles`, `skills`, `student_skills`, `career_domains`, `student_interests`, `job_roles`, `job_role_skills`, `student_career_selections`, `learning_resources`, `certifications`, `internships`, `interview_questions`, `student_files`, plus `resumes` (`public=False`) and `profile-images` (`public=False`).
- **Auth & Verification Enforcement:** Unauthenticated `401` and unverified `403` confirmed.
- **Profile, Academic Info, Skills & Cache Invalidation:** Verified `onboarding-status`, `PUT/GET /api/v1/profile` (`college_name`, `branch`, Year `3`, `Cybersecurity`, `HTML/CSS`, `SQL`), `PUT /api/v1/profile/skills` (adding `Docker`), and `PUT /api/v1/profile/interests`.
- **All 7 Domains + Fallback:** Verified non-empty ranked recommendations (`Software`: 14, `Data`: 13, `Cloud & DevOps`: 11, `Cybersecurity`: 9, `Mechanical`: 13, `Civil`: 8, `Electronics`: 11) + `is_fallback_match: true`.
- **Career Selection, Roadmap & Deep-Dive:** Verified Target Career persistence, skill-gap analysis, 3-step roadmap, courses/certifications, internships, interview Qs, and `/career-chat`.
- **Resume & Profile Image Private Storage Lifecycle:** Verified live PDF resume upload, PyMuPDF skill extraction (`Python`, `Docker`, zero `C`/`R`/`Go` false positives), resume list, 60-second signed URL download (`HTTP 200`, `%PDF-`), deletion, and PNG profile image upload -> signed URL (`HTTP 200`) -> deletion (`404`).
- **Cross-Student Isolation:** Verified Student B receives `404` / empty lists on Student A's profile and files.

---

## C. Live Production API & Website Browser Checks (`3c59a42`)
- **Render API (`https://careerpath-api-xf3m.onrender.com`) — Post-Deploy:**
  - `GET /` (`0.76s`): `200 OK`, `"version": "2.4.0"`, `"roles_indexed": 901`, `"skills_indexed": 437`, `"database_connected": true`.
  - `GET /api/v1/database/health`: `200 OK`, `"status": "connected"`, `"live": true`, `"error": null`.
  - `GET /api/v1/job-roles?domain=<track>` across all `7` domains: `Software` (`14`), `Data` (`13`), `Cloud & DevOps` (`11`), `Cybersecurity` (`9`), `Mechanical` (`13`), `Civil` (`8`), `Electronics` (`11`).
  - Resource endpoints for `role_id=1`: `courses=3`, `certs=4`, `internships=3`, `iqs=3`.
  - Auth guardrails: `HTTP 401` on `/api/v1/profile`, `/api/v1/recommendations`, `/api/v1/resumes`, `/api/v1/job-roles/1/skills`, `POST /recommend-roles`, and `POST /career-chat`.
- **Firebase Hosting (`https://careerpath-26fa0.web.app`) — Post-Deploy Browser Session (`baed817f`, cache bypassed):**
  - **Bundle Freshness:** Verified `main.dart.js` `last-modified: Sun, 06 Dec 2026 11:11:29 GMT`, `"Verified Student Access"` rendered, old demo credential box absent. *(Note: prior non-hard-reloaded visit received cached Nov 19 bundle due to default `max-age=3600`.)*
  - **Desktop (`1280x800`) & Mobile (`390x844`):** Sign In, empty validation errors, Create Account tab, Forgot Password (`Reset Password`) modal, and Google buttons rendered cleanly with zero overflow or clipping.
  - **Very Narrow (`300x722`):** Tab label `"Create Account"` truncates to `"Create Acc"` and input placeholders ellipsize cleanly without horizontal page overflow.
  - **Console & Network:** `0` console errors, `0` HTTP `>= 400` responses, `0` CORS errors; `https://careerpath-api-xf3m.onrender.com/api/v1/database/health` returned HTTP `200`.

---

## D. Untested Interactive Browser Auth Workflows (Manual Test Checklist)
Because no test student password or email inbox access was provided (and existing student accounts must not be modified), perform the following final manual check using an authorized test email/Google account on **`https://careerpath-26fa0.web.app`**:
1. Click **Create Account**, register a test email (`>= 6` char password), verify **Email Verification Pending** screen blocks access until email link is clicked, then click **I've Verified My Email**.
2. Test **Sign Out**, then **Forgot Password?** -> enter test email -> verify reset email arrives.
3. Sign back in via **Email/Password** (and optionally **Continue with Google**), complete the 3-step **Onboarding Wizard** (name, college, branch, Year, domain track, skills + custom skill + PDF resume upload), confirm **Dashboard** & **My Private Resumes** (download/delete), open a **Role Detail** screen (`Set as Target Career`, Coursera/LinkedIn search links, Interview Qs, Career Chat), update profile image, refresh browser (`F5`) to confirm session persistence, and test **Sign Out** -> re-login.
