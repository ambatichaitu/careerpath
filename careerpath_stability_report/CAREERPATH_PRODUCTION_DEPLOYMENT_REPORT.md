# CareerPath — Production Deployment Report (`v2.4.0`)

**Deployment Date:** December 6, 2026  
**Production Branch & Commit:** `main` @ `3c59a42b2c632b2439b6415183af961a310d402d` (merged `--no-ff` from `careerpath-stability-fixes` @ `8b51ad7`)  
**Previous Production Baseline:** `main` @ `8cc88fdce996cfaefeecb3a331121444f25e1fbb`  
**Local Release Tag:** `v2.4.0-stable`  
**Local Stable Backup Snapshot:** `scratch/backup_stable_v2.4.0_2026_12_06` (`237` source/config files)

---

## 1. Production Endpoints & Versions

| Service | Production URL | Deployed State Verified |
| :--- | :--- | :--- |
| **Backend API (Render)** | `https://careerpath-api-xf3m.onrender.com` | **ONLINE — `v2.4.0`** (`roles_indexed: 901`, `skills_indexed: 437`, `database_connected: true`) |
| **Frontend Web (Firebase Hosting)** | `https://careerpath-26fa0.web.app` | **ONLINE — Dec 6 Build** (`last-modified: Sun, 06 Dec 2026 11:11:29 GMT`, 43 files uploaded, `REQUIRE_EMAIL_VERIFICATION=true`) |
| **Database & Storage (Supabase)** | `mtudkdnmrmeonpdzhxwz.supabase.co` | **CONNECTED (`live: true`)** (`13` tables verified, `21` existing `student_profiles` rows intact, `resumes` & `profile-images` `public=False`) |

---

## 2. Deployment Timeline (December 6, 2026, IST / UTC)
1. **16:37:49 IST (11:07:49 UTC):** Committed stability fixes (`8b51ad7`), merged `--no-ff` into `main` (`3c59a42`), pushed `main` to `origin` (`github.com/ambatichaitu/careerpath.git`).
2. **16:39:48 IST (11:09:48 UTC):** Verified Render auto-deploy live serving `version: "2.4.0"`, `901` roles, `437` skills, Supabase `live: true`, all `7` career domains, resource endpoints, and `HTTP 401` auth enforcement.
3. **16:41:01 IST (11:11:01 UTC):** Rebuilt `build/web` from `main` in release mode (`53.5s`) with `--dart-define=REQUIRE_EMAIL_VERIFICATION=true` and verified `main.dart.js` markers (`careerpath-api-xf3m.onrender.com`, `My Private Resumes`).
4. **16:41:36 IST (11:11:36 UTC):** Deployed Firebase Hosting (`firebase.cmd deploy --only hosting --project careerpath-26fa0`), uploading `43` files (`last-modified: Sun, 06 Dec 2026 11:11:29 GMT`).
5. **16:42:24 IST (11:12:24 UTC):** Created annotated Git tag `v2.4.0-stable` on `3c59a42`, saved `237`-file stable backup (`scratch/backup_stable_v2.4.0_2026_12_06`), and re-verified Render `v2.4.0` health + Supabase `student_profiles` row count (`21`).
6. **16:46:49 IST (11:16:49 UTC):** Verified live website (`https://careerpath-26fa0.web.app`) in fresh browser session after cache bypass (`Sun, 06 Dec 2026 11:11:29 GMT`), confirming new UI strings (`"Verified Student Access"`), zero console/asset/CORS errors, Desktop + Mobile `390x844` responsiveness, and `/api/v1/database/health` `HTTP 200`.

---

## 3. Verified Production Capabilities & Security Controls
- **Mandatory Email Verification Preserved:** Enabled on both Flutter release build (`REQUIRE_EMAIL_VERIFICATION=true`) and FastAPI (`security.py`).
- **Database Schema & Data Safety:** All `13` Supabase tables verified intact; `21` existing student records untouched; automated test isolation enforced by `conftest.py` (`TESTING=true`).
- **Storage Privacy:** `resumes` and `profile-images` buckets verified private (`public=False`); signed URL access (`60s`) and cross-student `404` isolation verified against live Supabase Storage in pre-deploy integration test.
- **No Exposed Secrets:** Source scan confirmed zero committed `.env`, `service_role`, or private key files.

---

## 4. Remaining Observations & Untested Live Browser Auth Flows
1. **Very Narrow `300px` Width Tab Label Truncation:** On ultra-narrow `300x722` viewports, `"Create Account"` truncates to `"Create Acc"` (`tab width 101px`). Standard mobile (`390x844`) and desktop (`1280x800`) render cleanly with zero truncation or overflow.
2. **Returning-Browser 1-Hour Cache (`max-age=3600`):** Default Firebase Hosting `Cache-Control: max-age=3600` caused an existing browser session that visited right before deployment to retain the cached `Nov 19` bundle until hard reload / cache clear. New visitors receive `Sun, 06 Dec 2026 11:11:29 GMT`.
3. **Live Browser Authenticated Flows Requiring Credentials/Inbox:** Registration email verification link click, Google OAuth popup sign-in, email/password sign-in on `https://careerpath-26fa0.web.app`, and password-reset email dispatch were not run live to avoid polluting production auth without an authorized test account. Follow the manual checklist in `CAREERPATH_LIVE_TEST_RESULTS.md` with an authorized test account to sign off those interactive browser steps.
