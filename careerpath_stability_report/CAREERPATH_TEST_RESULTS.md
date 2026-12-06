# CareerPath — Automated & Manual Verification Results

**Verification Branch:** `careerpath-stability-fixes`  
**Total Automated Tests Executed:** **81** (`59` Backend Pytest + `22` Flutter Tests) — **81 / 81 Passed**  
**Static Analysis:** `flutter analyze` — **0 issues found**

---

## 1. Backend Pytest Suite (`backend/careerpath/test_backend.py`)
- **Command:** `cd backend\careerpath; python -m pytest test_backend.py -v`
- **Result:** **59 passed in 39.62s** (`exit code 0`)
- **Mode:** Isolated mock-store mode enforced by `conftest.py` (`TESTING=true`, verifying zero live Supabase calls)

### Coverage Breakdown
- **Existing Stage 1–8 Suite (54 tests):** All 54 passed (public health, HTTP 410 retired routes, Firebase token & email verification enforcement, student UID isolation, resume PDF & image magic-byte/EXIF/size/page validation, cross-student isolation, Starlette RFC status codes).
- **New Stage 9 Regression Tests (5 tests):** All 5 passed:
  1. `test_stage9_domain_tracks_curated_no_dead_ends`: Confirms non-empty, domain-relevant roles for `Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, and `Electronics`, zero unrelated occupations (`Chief Executives`, `Musical Instrument Repairers and Tuners`), plus labeled `is_fallback_match: True` for unknown custom domains.
  2. `test_stage9_skill_aliases_and_compound_matching`: Confirms `HTML/CSS` compound splitting, `Java` vs `JavaScript` separation, `.NET` / `k8s` / `aws` / `sklearn` alias matching, and single-letter guards (`C` != `CSS`, `R` != `React`).
  3. `test_stage9_resume_parser_boundary_and_validation`: Confirms prose avoids `'C'`/`'R'`/`'Go'`/`'Java'` false positives while explicit technical tokens (`C`, `C++`, `R`, `Go`, `.NET`, `AutoCAD`) extract accurately, and `POST /parse-resume` rejects `>5 MB` PDFs with HTTP `413`.
  4. `test_stage9_database_error_classification_and_503_handler`: Confirms `classify_db_error` identifies `dns_failure`, `network_timeout`, and `permission_denied`, and structured 503 JSON returns `error_type`.
  5. `test_stage9_additional_routes_and_update_profile_isolation`: Confirms `/api/v1/profile/onboarding-status`, `/api/v1/job-roles/{id}/skills`, and `/api/v1/resumes` isolation across students.

---

## 2. Flutter Static Analysis & Automated Tests
- **Static Analysis Command:** `cd backend\careerpath; flutter analyze`
  - **Result:** `No issues found! (ran in 5.1s)`
- **Test Command:** `cd backend\careerpath; flutter test`
  - **Result:** **All 22 tests passed** (`00:07 +22`, `exit code 0`)
- **Test Suites:**
  - `test/session_caching_test.dart`: 4 passed (session cache clear, `UserProfile.copyWith`, unauthenticated state).
  - `test/widget_test.dart`: 18 passed (including fixed Step 3 `OnboardingWizardScreen` assertions and 5 new Stage 9 tests covering mobile `375x667` `LoginScreen` tab switch with zero overflow, `OnboardingWizardScreen` custom skill entry & boundary-safe paste scanner, `DashboardScreen` Private Resumes button / fallback banner / Reset Filters, `RoleDetailScreen` external search link disclosure, and `CareerChatSheet` rendering).

---

## 3. Local Server & Release Web Build Verification
- **Local FastAPI Verification (`uvicorn main:app --host 127.0.0.1 --port 8011`):**
  - `GET /` -> `200 OK` (`version: 2.4.0`, `roles_indexed: 901`, `skills_indexed: 437`, `database_connected: False`)
  - `GET /api/v1/database/health` -> `200 OK` (`error_type: "dns_failure"`, `endpoint: "mtudkdnmrmeonpdzhxwz.supabase.co"`)
  - `GET /api/v1/job-roles?domain=Cybersecurity&limit=5` -> `200 OK` (`total_matching: 9`, including `Information Security Analysts`, `Computer Network Architects`, `Network and Computer Systems Administrators`)
- **Flutter Production Web Build:**
  - **Command:** `flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true`
  - **Result:** Built `build/web` in `44.9s` (`exit code 0`)
  - **Verified Output Assets:** `index.html`, `main.dart.js` (contains `careerpath-api-xf3m.onrender.com`), `favicon.png`, `icons/`, and `assets/FontManifest.json` all verified present (`True`).

---

## 4. Untested / Blocked Checks
- **Live Cloud Database CRUD:** Blocked because `mtudkdnmrmeonpdzhxwz.supabase.co` fails DNS resolution (`NXDOMAIN`). `RUN_LIVE_DB_TESTS=true` cannot pass until Supabase is restored.
- **Interactive Authenticated Browser Flow (Chrome):** Not executed end-to-end with a signed-in Google/Firebase student due to the external Supabase DNS outage.
