# CareerPath — Self-Contained AI Assistant Context (Knowledge Transfer)

**Audit Date:** 2026-12-06  
**Repository Branch:** `main`  
**Latest Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb`  
**Owner OS:** Windows (PowerShell)

---

## 1. Purpose & Project Snapshot
**CareerPath** is a cross-platform (Flutter Web + Android) and Python FastAPI career guidance application for undergraduate engineering students. It matches student profiles (academic year, target domain, skills, and PDF resume skills) against **901 O*NET 28.0 occupations** and **408 software/technical skills**, computes a weighted readiness score `[0, 100]`, shows skill gaps, builds a year-aware roadmap, persists a Target Career Goal, and stores resumes/profile photos in private cloud buckets.

## 2. Critical Path Structure (Do Not Guess!)
Both the FastAPI backend and the Flutter frontend share the **same folder**:
- **Repo Root:** `C:\Users\ambat\OneDrive\Desktop\careerpath`
- **Combined Backend & Flutter Root (has `main.py` AND `pubspec.yaml`):** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath`
- **O*NET JSON Catalogs:** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath\backend\master_roles.json` & `skills_dictionary.json`
- **SQL Migrations:** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath\supabase\deploy_all_migrations.sql`
- **Render Config:** `C:\Users\ambat\OneDrive\Desktop\careerpath\render.yaml` (`rootDir: backend/careerpath`)
- **Firebase Config:** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath\firebase.json` (`public: "build/web"`, project: `careerpath-26fa0`)

## 3. Architecture & Production URLs
- **Frontend:** Flutter `3.47.8` / Dart `3.13.7` -> Firebase Hosting: `https://careerpath-26fa0.web.app`
- **Backend:** FastAPI `0.162.0` / Python `3.12.10` -> Render Free Tier (Oregon): `https://careerpath-api-xf3m.onrender.com`
- **Auth:** Firebase Authentication (Email/Password + Google OAuth Sign-In; **mandatory email verification** via `REQUIRE_EMAIL_VERIFICATION=true` on both client and server)
- **Database & Storage:** Supabase PostgreSQL (13 relational tables, RLS enabled, private access via `SUPABASE_SECRET_KEY` on backend only) + 2 private buckets (`resumes`, `profile-images`, 60s signed URLs)

## 4. Core Business Logic & Algorithms (Exact Facts)
1. **Recommendation Engine (`backend/careerpath/recommendation_engine.py`):**
   - **NOT ML / NOT cosine / NOT Jaccard.** It is a **deterministic rule-based weighted skill recall** algorithm (`RecommendationEngine.match_role` & `rank_roles`).
   - Required role skills carry weight `1.5` if listed in `in_demand_skills` else `1.0`.
   - `readiness_score = int(round(min(100, max(0, (matched_weight / total_weight) * 100))))`.
   - `is_skill_match()` normalizes aliases (`SKILL_ALIASES`) and matches exact string or regex word boundary `(?<![a-z0-9])skill(?![a-z0-9])` (blocking substring match for 1-char skills).
   - Sorted by `(-readiness_score, -len(matched_skills), title)`.
2. **Roadmap (`build_roadmap` in `recommendation_engine.py`):**
   - Rule-based templates for Academic Year 1, 2, 3, or 4+, interpolating top 3 prioritized missing skills (`recommended_next`). No persistent completion tracking yet.
3. **Resume Parser (`main.py:371-435`, `storage_service.py`):**
   - Validates PDF (<=5MB, `%PDF-`, <=15 pages, unencrypted), uploads to `{uid}/{uuid4}.pdf`, extracts text via PyMuPDF (`fitz`).
   - **Known Bug:** Matches skills via `skill.lower() in full_text` without word boundaries, causing false positives on 1-char skills (`"C"`, `"R"`).
4. **AI Career Chat (`main.py:878-991`):**
   - **Rule-based template engine** (no external LLM/Gemini/OpenAI API). Filters `ROLES_DB` by message words/domain and emits year-based advice templates.

## 5. Known Active Issues & Working vs. Broken State (As of 2026-12-06)
- **CRITICAL LIVE OUTAGE (2026-12-06):** Supabase host `mtudkdnmrmeonpdzhxwz.supabase.co` currently fails DNS resolution (`NXDOMAIN` / `[Errno -2] Name or service not known`). Render API is online for stateless/public endpoints (`/`, `/api/v1/job-roles`), **but `/api/v1/database/health` reports `live: false`**, so all DB-backed endpoints fail live until Supabase is restored.
- **CRITICAL ALGO BUG:** `OnboardingWizardScreen` presents 8 domains (`Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, `Electronics`, `Enterprising`), but `rank_roles()` matches them as substrings against RIASEC categories (`Realistic`, `Investigative`, etc.) + title/desc. **`Cloud & DevOps` and `Cybersecurity` return 0 roles!**
- **SKILL VOCABULARY GAP:** 7 of 25 starter skills in `OnboardingWizardScreen` (`Flutter`, `Machine Learning`, `Data Analysis`, `Cybersecurity`, `HTML/CSS`, `Spring Boot`, `FastAPI`) match **0 roles** in `master_roles.json`. Also `15-1252.00 Software Developers` omits `Python` and `SQL` due to `[:15]` truncation in `build_master_db.py`.
- **TESTING GOTCHA:** `database.py` loads `.env` before `is_explicit_test_mode()`, so running bare `python -m pytest` hits live Supabase (failing 14/54 tests while Supabase is down). Overriding `SUPABASE_URL`/`SUPABASE_SECRET_KEY` to placeholders in env yields **54/54 passed** using the in-memory double.
- **LOCAL VS DEPLOYED GIT DRIFT:** `main` is at `8cc88fd`. Uncommitted local changes exist in `database.py`, `render.yaml` (not on Render), and 4 Dart files (`app_config.dart`, `auth_gate.dart`, `login_screen.dart`, `api_service.dart` — already built & deployed to Firebase Hosting on 2026-11-19).
- **UNUSED FEATURES / DEAD ENDPOINTS:** `FirestoreProfileService` is unused in UI; `listResumes`/`getResumeDownloadUrl`/`deleteResume` have no UI; `RoleDetailScreen` does not call `/api/v1/job-roles/{id}/skills|resources|internships|interview-questions` (it renders inline data from `RecommendationEngine.match_role`).

## 6. Key Constraints for Future Development
- Preserve `REQUIRE_EMAIL_VERIFICATION=true` default across Flutter and FastAPI.
- Never place Supabase service role keys or Firebase service account JSON inside `backend/careerpath/lib/` or `web/`.
- Keep `backend/careerpath/database.py` UID-scoped (`firebase_uid` extracted strictly from verified JWT, never from client request body).
- Keep automatic HTTP retries in `ApiService` restricted strictly to idempotent reads (`_getWithRetry`, read-only `_postWithRetry`), never mutations or uploads.
- Keep local `flutter run -d chrome` pinned to `--web-port 3000` for CORS compatibility.
