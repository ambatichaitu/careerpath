# CareerPath — Changed Files Manifest

**Branch:** `careerpath-stability-fixes` (from `main` `8cc88fdce996cfaefeecb3a331121444f25e1fbb`)

---

## 1. Backend & Data Pipeline Files

| File | Action | Summary of Changes |
| :--- | :--- | :--- |
| `backend/careerpath/conftest.py` | **Added** | Pytest session/function isolation forcing `TESTING=true`, resetting `_mock_*`, `_profile_cache`, `_mock_storage_objects`, `app.dependency_overrides`, and guarding against live Supabase calls unless `RUN_LIVE_DB_TESTS=true`. |
| `backend/careerpath/database.py` | **Modified** | Added `classify_db_error()`, `_raise_for_db_exception()`, `error_type` on `DatabaseUnavailableError`, `reset_test_stores()`, `is_live_db_tests_enabled()`, timeouts (`15s` PostgREST, `20s` storage), explicit test-mode short-circuit before Supabase init, `set_profile_image`/`get_profile_image_file_id` mock fix, and `is_search_link`/`is_live_verified_listing` metadata on fallback internship links. |
| `backend/careerpath/recommendation_engine.py` | **Modified** | Added curated `DOMAIN_ROLE_MAP` O*NET SOC mappings, exact `RIASEC_CATEGORIES` filtering, labeled `is_fallback_match` catalog fallback, `expand_student_skills()` (`HTML/CSS`, `C/C++`), expanded `SKILL_ALIASES`, milestone source markers in `build_roadmap()`, and explicit `is_search_link: True` metadata. |
| `backend/careerpath/main.py` | **Modified** | Added `extract_skills_from_text()` and `extract_skills_from_pdf_bytes()` with token boundaries + case-sensitive `C`/`R`/`Go` guards + resume shorthand patterns; enforced `validate_pdf_content` on `/parse-resume`; converted blocking sync/CPU endpoints using `def` / `run_in_threadpool`; aligned `/api/v1/job-roles` and `/career-chat` with `RecommendationEngine`; secured `/update-profile` email/UID ownership; added `error_type` to 503 JSON responses; aligned `/` version `"2.4.0"`. |
| `backend/careerpath/backend/build_master_db.py` | **Modified** | Raised per-role `tech_skills` cap from `15` to `30` and `in_demand_skills` cap from `8` to `25`. |
| `backend/careerpath/backend/master_roles.json` | **Regenerated** | Regenerated 901 O*NET roles via `build_master_db.py` restoring truncated high-value tools (`Python`, `SQL`, `React`, `TypeScript`, `Spring Boot`, `TensorFlow`, etc.). |
| `backend/careerpath/backend/skills_dictionary.json` | **Regenerated** | Expanded from `408` to `437` O*NET technical skills cleanly from official CSVs. |
| `backend/careerpath/test_backend.py` | **Modified** | Added 5 Stage 9 regression tests covering domain tracks, aliases/compound splits, resume false-positive prevention & 5 MB validation, DB error taxonomy, and additional endpoints. |

---

## 2. Frontend Flutter Files

| File | Action | Summary of Changes |
| :--- | :--- | :--- |
| `backend/careerpath/lib/models/models.dart` | **Modified** | Added `JobRole.isFallbackMatch`, `CourseItem.isSearchLink`, and `InternshipItem.isSearchLink`. |
| `backend/careerpath/lib/services/api_service.dart` | **Modified** | Applied `_getWithRetry` and `40s` timeouts to resume, profile-image, selected-career, skill-gap, and resource requests; supported `roleSnapshot` caching in `setSelectedCareer()`. |
| `backend/careerpath/lib/core/auth_gate.dart` | **Modified** | Added explicit HTTP 503 (`Database Service Unavailable`) and HTTP status error handling distinguishing DB outages from container cold starts. |
| `backend/careerpath/lib/screens/login_screen.dart` | **Modified** | Replaced fixed-height `480px` `TabBarView` with dynamic `AnimatedSize`, fixed mobile Google button overflow with `FittedBox`, updated password validation to `>= 6` characters, and replaced misleading hardcoded demo credentials notice. |
| `backend/careerpath/lib/screens/onboarding_wizard_screen.dart` | **Modified** | Added optional College & Branch fields, O*NET-verified starter skills across all tracks, custom skill input + chips, boundary-safe paste scanner, saved private resume manager (`listResumes` / download / delete), and `pushAndRemoveUntil` navigation stack cleanup. |
| `backend/careerpath/lib/screens/role_detail_screen.dart` | **Modified** | Cached selected career comparison in `initState`, passed `roleSnapshot` on save, added snackbar feedback for failed URL launches, added roadmap template disclosure and external search labels on Coursera/LinkedIn buttons. |
| `backend/careerpath/lib/screens/dashboard_screen.dart` | **Modified** | Added AppBar `"My Private Resumes"` bottom sheet, fallback-domain info banner, live `_selectedCareer` sync on return from `RoleDetailScreen`, and `"Reset Filters"` action in empty state. |
| `backend/careerpath/lib/firebase_options_live.dart` | **Removed** | Unused unimported generated duplicate file (preserved in `scratch/backup_pre_stability_2026_12_06`). |
| `backend/careerpath/lib/services/firestore_profile_service.dart` | **Removed** | Unused unimported dead service (preserved in `scratch/backup_pre_stability_2026_12_06`). |
| `backend/careerpath/test/widget_test.dart` | **Modified** | Fixed stale Step 3 assertions and added 5 widget/responsive/component regression tests (`22` total Flutter tests). |

---

## 3. Documentation & Pre-Existing Uncommitted Changes

| File | Action | Notes |
| :--- | :--- | :--- |
| `README.md` | **Modified** | Aligned onboarding steps (3), endpoint counts (29 active / 21 protected), dataset counts (901 / 437), weighted recall formula, and 81-test count. |
| `CareerPath_Final_Submission/02_SYSTEM_ARCHITECTURE.md` | **Modified** | Updated SQL table count (`12` -> `13`). |
| `CareerPath_Final_Submission/04_DATABASE_DESIGN.md` | **Modified** | Updated SQL table count (`12` -> `13`, noting `student_files`). |
| `CareerPath_Final_Submission/05_APPLICATION_MODULES.md` | **Modified** | Aligned 3-step onboarding tracks, `437` skill catalog, `15`-page PDF limit, boundary extraction, and `1.50x` weight. |
| `CareerPath_Final_Submission/06_RECOMMENDATION_ALGORITHM.md` | **Modified** | Updated formula weights (`1.50x`), removed non-existent `1.10x` domain multiplier, documented `DOMAIN_ROLE_MAP`. |
| `CareerPath_Final_Submission/08_TESTING_REPORT.md` | **Modified** | Updated verified test metrics (`59` pytest + `22` Flutter + `0` analyze issues). |
| `CareerPath_Final_Submission/09_INSTALLATION_GUIDE.md` | **Modified** | Updated startup skill log count (`408` -> `437`). |
| `render.yaml`, `lib/core/app_config.dart`, plugin registrants | **Preserved** | Pre-existing uncommitted working-tree changes preserved cleanly from branch creation. |
