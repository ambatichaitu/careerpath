# CareerPath — Updated AI Context Transfer

## 1. System State & Architecture
- **Stack:** Flutter (Web + Android) + FastAPI (`v2.4.0`, Python `3.12.10`) + Firebase Authentication (`careerpath-26fa0`) + Supabase PostgreSQL (`13` tables) & Private Storage (`resumes`, `profile-images`) + O*NET 28.0 Catalog (`901` roles, `437` technical skills).
- **Mandatory Verification:** `REQUIRE_EMAIL_VERIFICATION=true` in production (`AuthConfig.isEmailVerificationRequired`, zero compile-time release bypasses).
- **Primary Branch for Fixes:** `careerpath-stability-fixes` (contains all Phase 1–8 stabilization fixes).

---

## 2. Critical Implementation Contracts
- **Recommendation Engine (`recommendation_engine.py`):**
  - **Domain Tracks (`DOMAIN_ROLE_MAP`):** Exact SOC-code allowlists for `Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, and `Electronics` (plus exact `RIASEC_CATEGORIES` matching). Unrecognized domains with `0` curated hits and no search filter trigger an explicit catalog fallback (`is_fallback_match: true`).
  - **Skill Scoring (`match_role`):** Expands compound student inputs (`HTML/CSS` -> `HTML`, `CSS`; `C/C++` -> `C`, `C++`), normalizes via `SKILL_ALIASES`, assigns `1.5x` weight to `in_demand_skills` and `1.0x` to other `technical_skills`, and returns deterministic integer percentage `[0, 100]`.
  - **External Search Metadata:** Coursera/LinkedIn links carry `is_search_link: true` (`is_live_verified_listing: false` for internships).
- **Resume Parsing (`main.py`):**
  - `extract_skills_from_text()` uses word-boundary regexes, case-sensitive protection on `C`, `R`, and `Go`, trailing-punctuation tolerance, and `_RESUME_SHORT_FORM_PATTERNS`.
  - Both `/parse-resume` and `/api/v1/resumes` enforce `validate_pdf_content()` (5 MB max, 15 pages max, `%PDF-` signature, unencrypted) via `run_in_threadpool`.
- **Database Isolation & Error Classification (`database.py`, `conftest.py`):**
  - `conftest.py` enforces `TESTING=true` so tests NEVER touch Supabase unless `RUN_LIVE_DB_TESTS=true`.
  - `classify_db_error()` categorizes `dns_failure`, `network_timeout`, `permission_denied`, `schema_error`, and `database_unavailable`; HTTP 503 handler surfaces `error_type`.
- **Flutter State & Navigation (`lib/`):**
  - `AuthGate` surfaces dedicated HTTP 503 DB outage messaging.
  - `OnboardingWizardScreen` clears stack with `pushAndRemoveUntil(..., (_) => false)` upon completion, supports custom skill addition, and exposes saved private resume list/download/delete.
  - `DashboardScreen` provides an AppBar `"My Private Resumes"` sheet and refreshes `_selectedCareer` via `ApiService.cachedSelectedCareer` on return from `RoleDetailScreen`.

---

## 3. Known Environment Facts & Gotchas
- **Python Environment:** `backend/careerpath/venv` contains only `pip`; run pytest and uvicorn directly with system `python` (`Python 3.12.10`).
- **Active Supabase Outage:** `mtudkdnmrmeonpdzhxwz.supabase.co` fails DNS resolution (`NXDOMAIN`). Restoring/updating Supabase credentials in `.env` and Render is required before live end-to-end persistence works again.
- **Test Baseline:** `59` backend pytest tests + `22` Flutter tests + `0` `flutter analyze` issues.
