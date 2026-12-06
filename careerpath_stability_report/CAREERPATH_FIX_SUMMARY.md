# CareerPath — Bug Fix & Stability Summary

**Branch:** `careerpath-stability-fixes` (branched from `main` commit `8cc88fdce996cfaefeecb3a331121444f25e1fbb`)  
**Backup Snapshot:** `scratch/backup_pre_stability_2026_12_06` (225 source/config files, gitignored)

---

## 1. Root-Cause Fixes Implemented

### A. Database Error Taxonomy & Automated Test Isolation
- **Files:** `backend/careerpath/database.py`, `backend/careerpath/conftest.py`, `backend/careerpath/main.py`
- **Issues Resolved:**
  1. `database.py` previously evaluated `.env` credentials before checking explicit test mode, causing offline tests to attempt live Supabase HTTP requests when `.env` was present locally.
  2. Raw exceptions were either re-raised unclassified or swallowed silently (`return []` in `get_student_skills` / `get_student_interests`), masking DNS outages vs timeouts vs permission errors.
  3. `set_profile_image()` and `get_profile_image_file_id()` failed when `_mock_profiles` had no pre-inserted row for the test UID.
- **Fixes Applied:**
  - Short-circuited `get_supabase_client()` so explicit `TESTING=true` returns `None` unless `RUN_LIVE_DB_TESTS=true`.
  - Added `classify_db_error()`, `_raise_for_db_exception()`, `reset_test_stores()`, and structured `error_type` inside `DatabaseUnavailableError` (`dns_failure`, `network_timeout`, `permission_denied`, `schema_error`, `database_unavailable`).
  - Added `ClientOptions(postgrest_client_timeout=15, storage_client_timeout=20)`.
  - Created `conftest.py` to enforce `TESTING=true` and isolate `_mock_*`, `_profile_cache`, `_mock_storage_objects`, and `app.dependency_overrides` around every test.
  - Updated `database_unavailable_handler` in `main.py` to include `"error_type"` in HTTP 503 responses.

### B. Recommendation Engine Domain Filtering & Skill Normalization
- **Files:** `backend/careerpath/recommendation_engine.py`, `backend/careerpath/backend/build_master_db.py`, `backend/careerpath/backend/master_roles.json`, `backend/careerpath/backend/skills_dictionary.json`, `backend/careerpath/database.py`
- **Issues Resolved:**
  1. Naive substring domain filtering produced `0` roles for `Cybersecurity` and `Cloud & DevOps` and pulled unrelated occupations via broad description matches.
  2. `build_master_db.py` sliced alphabetical `tech_skills[:15]` and `in_demand[:8]`, truncating `Python`, `SQL`, `React`, `TypeScript`, `Spring Boot`, `PostgreSQL`, `MongoDB`, and `TensorFlow` from core roles.
  3. Starter chip `HTML/CSS` did not match separate O*NET skills (`Hypertext markup language HTML` and `Cascading style sheets CSS`).
  4. Search-query URLs (Coursera search & LinkedIn search) lacked explicit search-link flags.
- **Fixes Applied:**
  - Expanded O*NET skill limits in `build_master_db.py` (`tech_skills[:30]`, `in_demand_skills[:25]`), regenerating 901 roles and 437 unique skills.
  - Implemented `DOMAIN_ROLE_MAP` mapping `Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, and `Electronics` to verified O*NET SOC codes, plus exact `RIASEC_CATEGORIES` filtering and explicit `is_fallback_match: True` general fallback when an unknown custom domain matches 0 roles.
  - Added `expand_student_skills()` (`HTML/CSS` -> `HTML`, `CSS`; `C/C++` -> `C`, `C++`) and extended `SKILL_ALIASES` (`html5`, `css3`, `sklearn`, `dotnet`, `azure`, `terraform`, `ansible`, `splunk`, `nessus`, etc.) while keeping `Java` strictly separated from `JavaScript`.
  - Added `is_search_link: true` / `is_live_verified_listing: false` flags on generated Coursera/LinkedIn links in `recommendation_engine.py` and `database.py`, and labeled roadmap milestones (`[Skill-Personalized]`, `[Foundation Template]`, `[Career Readiness Template]`).
  - Wired `GET /api/v1/job-roles` (`list_job_roles`) and `POST /career-chat` to use canonical `RecommendationEngine` logic and converted CPU-bound/blocking handlers cleanly via `def` / `run_in_threadpool`.

### C. Resume Parsing Boundary Security & Validation
- **File:** `backend/careerpath/main.py`
- **Issues Resolved:**
  1. Substring matching (`skill.lower() in full_text`) falsely extracted single-letter `'C'` and `'R'` from ordinary English words.
  2. Common resume terms (`SQL`, `Java`, `HTML`, `CSS`, `AWS`, `Azure`, `AutoCAD`, `SolidWorks`, `MATLAB`, `Power BI`, `Terraform`, `Ansible`, `Splunk`, `.NET`, `Golang`) were missed unless written using verbose O*NET strings.
  3. `/parse-resume` bypassed PDF security validation (5 MB limit, `%PDF-` header, 15-page cap, encryption checks).
  4. `POST /update-profile` allowed payload email mismatch without UID verification.
- **Fixes Applied:**
  - Implemented `extract_skills_from_text()` with word boundaries, case-sensitive protection for `C`, `R`, and `Go`, trailing-punctuation awareness (`Kubernetes.`), and `_RESUME_SHORT_FORM_PATTERNS`.
  - Applied `validate_pdf_content()` inside `POST /parse-resume` via `run_in_threadpool`.
  - Bound `POST /update-profile` key ownership to `auth_user.email` / `auth_user.uid` checks.

### D. Flutter UI, Onboarding, Resume Management & API Resilience
- **Files:** `lib/models/models.dart`, `lib/services/api_service.dart`, `lib/core/auth_gate.dart`, `lib/screens/login_screen.dart`, `lib/screens/onboarding_wizard_screen.dart`, `lib/screens/role_detail_screen.dart`, `lib/screens/dashboard_screen.dart`
- **Fixes Applied:**
  - Added `isFallbackMatch`, `CourseItem.isSearchLink`, and `InternshipItem.isSearchLink` in `models.dart`.
  - Added `40s` timeouts and `_getWithRetry` to resume, profile-image, selected-career, and skill-gap/resource calls in `api_service.dart`.
  - Added explicit HTTP 503 `"Database Service Unavailable"` error classification in `auth_gate.dart`.
  - Replaced rigid `480px` `TabBarView` in `login_screen.dart` with dynamic `AnimatedSize`, added `FittedBox` inside `_buildGoogleSignInButton` (eliminating 71px mobile overflow at `375x667`), tightened registration password validation to `>= 6` characters, and replaced the misleading hardcoded demo credential box with accurate verification instructions.
  - Updated `onboarding_wizard_screen.dart`: optional College & Department fields, O*NET-aligned starter skills across all tracks, custom skill `TextField` + chip removal, boundary-safe `Paste Text` extraction, private saved resume list (`listResumes` / `getResumeDownloadUrl` / `deleteResume`), and `pushAndRemoveUntil` navigation stack cleanup.
  - Updated `role_detail_screen.dart` & `dashboard_screen.dart`: live `_selectedCareer` sync upon returning from `RoleDetailScreen`, `"My Private Resumes"` modal sheet in Dashboard AppBar, `"Reset Filters"` action in Dashboard empty state, fallback catalog banner, and clear labels for Coursera/LinkedIn external search links.
  - Removed unimported orphan Dart files `lib/firebase_options_live.dart` and `lib/services/firestore_profile_service.dart` (preserved in backup).

---

## 2. External Cloud Blocker (Requires Owner Dashboard Action)
- **Supabase Host:** `mtudkdnmrmeonpdzhxwz.supabase.co` currently fails DNS resolution (`NXDOMAIN` locally, on `8.8.8.8`, and on live Render `/api/v1/database/health` returning `"dns_failure"`).
- **Impact:** Live PostgreSQL persistence and Supabase Storage operations fail with HTTP 503 until the Supabase project is restored or `SUPABASE_URL` / `SUPABASE_SECRET_KEY` are updated in `.env` and Render environment variables.
