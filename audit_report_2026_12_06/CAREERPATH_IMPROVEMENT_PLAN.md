# CareerPath — Prioritized Improvement Plan & Technical Roadmap

**Audit Date:** 2026-12-06  
**Git Branch:** `main`  
**Latest Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb`

This roadmap prioritizes improvements strictly based on verified source-code inspection and live endpoint checks. It preserves the existing **Flutter + FastAPI + Firebase Auth + Supabase** architecture.

---

## 1. Status of Previously Requested Capabilities (Already Present vs. Missing)

| Capability | Current Codebase Status | Gap / Finding |
| :--- | :--- | :--- |
| **Explainable recommendation scores** | Partially Implemented | `RecommendationEngine.match_role` returns a 1-sentence `explanation` text and `matched_skills`/`missing_skills`, but does not show exact point weights (`1.5x` vs `1.0x`) or formula breakdown in UI. |
| **Detailed skill-gap explanations** | Implemented (`match_role` + `RoleDetailScreen` Tab 1) | Shows matched/missing/foundational/priority skills, but `RoleDetailScreen` does not call `/api/v1/job-roles/{id}/skills` dynamically and does not explain *why* in-demand skills are prioritized. |
| **Personalized step-by-step roadmaps** | Partially Implemented | `build_roadmap()` generates 3 static template bullet strings per academic year (1–4) with the top 3 missing skill names interpolated. No topic dependencies, milestones, or time estimates. |
| **Learning progress tracking** | Not Implemented | No DB table, API endpoint, or Flutter UI exists to check off completed skills, courses, or roadmap steps. |
| **Improved internship recommendations** | Partially Implemented | `match_role()` builds a single generic LinkedIn search query URL per role (`RoleDetailScreen` Tab 3); Supabase `internships` table is unseeded and its endpoint isn't called by Flutter. |
| **Improved certification recommendations** | Partially Implemented | `match_role()` builds Coursera search URLs for top 6 missing skills (`RoleDetailScreen` Tab 2); Supabase `certifications` table is unseeded and unused by Flutter. |
| **Student recommendation feedback** | Not Implemented | No thumbs-up/down, rating, or feedback table/endpoint exists. |
| **Resume analysis improvements** | Implemented with Accuracy Bugs | PyMuPDF extracts text and does raw `skill.lower() in full_text` (`main.py:391,422`) without word boundaries — causing false positives on `'C'` and `'R'`. |
| **Career comparison** | Not Implemented | No side-by-side comparison UI or API exists. |
| **Evaluation with real students** | Not Implemented | No precision/recall/NDCG or student satisfaction evaluation framework exists. |
| **Accessibility** | Minimal / Default Flutter | Relies on default Material semantics; lacks explicit `Semantics` labels on custom progress rings, avatar button, and clickable cards. |
| **Performance improvements** | Partially Implemented | Option A in-memory caching + Render warmup + timeouts implemented, but Supabase DNS failure (`NXDOMAIN`) currently breaks all DB-backed paths, and `recommendRoles` has redundant fallback behavior on 0-match domains. |

---

## 2. Prioritized Roadmap

### Priority 1: Critical Fixes (Immediate Attention)

1. **Restore / Re-Verify Live Supabase Project & DNS (`mtudkdnmrmeonpdzhxwz.supabase.co`)**
   - **Finding:** Both local tests and live Render (`/api/v1/database/health`) fail with `[Errno -2] Name or service not known` / `Non-existent domain`.
   - **Benefit:** Restores all authenticated profile, skills, storage, and recommendation endpoints in production.
   - **Complexity:** Low (Ops/Console) | **Affected:** Supabase Console, `.env`, Render Env Vars (`SUPABASE_URL`, `SUPABASE_SECRET_KEY`).
   - **DB Changes:** Re-run `supabase/deploy_all_migrations.sql` and `seed_database.py` if recreating project.
   - **Effort:** 1–2 hours | **Risk:** Low (Operational recovery).

2. **Fix Domain Filtering Mismatch (`Cloud & DevOps`, `Cybersecurity`, `Software`, `Data`, `Mechanical`, `Civil`, `Electronics`)**
   - **Finding:** `OnboardingWizardScreen` offers 8 domain tracks, but `RecommendationEngine.rank_roles` (`recommendation_engine.py:278-285`) matches them via literal substring search against O*NET RIASEC values (`Investigative`, `Realistic`, `Enterprising`, etc.), title, and description. `'Cloud & DevOps'` and `'Cybersecurity'` return **0 roles**; `'Software'` returns only 13.
   - **Solution:** Map UI domain tracks to RIASEC primary interests + curated keyword lists (e.g., `'Cybersecurity'` -> `["security", "network", "information security", "cryptography", "investigative"]`; `'Cloud & DevOps'` -> `["cloud", "systems administrators", "devops", "network", "infrastructure"]`) with graceful fallback to all roles when filtered count is 0.
   - **Complexity:** Low | **Affected:** `recommendation_engine.py` | **DB Changes:** None | **Effort:** 2–3 hours | **Risk:** Low.

3. **Fix Resume Skill Extraction False Positives (`main.py:391, 422`)**
   - **Finding:** `skill.lower() in full_text` matches `'c'` and `'r'` inside ordinary words (`experience`, `career`).
   - **Solution:** Reuse `recommendation_engine.is_skill_match()` or regex word boundaries `(?<![a-z0-9])...(?![a-z0-9])`, requiring exact token match for 1-character skills (`C`, `R`).
   - **Complexity:** Low | **Affected:** `backend/careerpath/main.py` | **DB Changes:** None | **Effort:** 1 hour | **Risk:** Very Low.

4. **Commit Pending Local Fixes & Sync Render Backend (`database.py`, `render.yaml`)**
   - **Finding:** Local deduplication fixes in `database.py` (`set_student_skills`, `set_student_interests`) and `render.yaml` CORS updates are uncommitted while frontend changes are already deployed.
   - **Complexity:** Low | **Affected:** Git repo + Render auto-deploy | **DB Changes:** None | **Effort:** 30 mins | **Risk:** Low.

5. **Prevent `pytest` from Hitting Live Supabase When `.env` Exists**
   - **Finding:** `database.py` loads `.env` before checking `is_explicit_test_mode()`, causing `pytest` to fail offline or pollute live DB online.
   - **Solution:** Check `if is_explicit_test_mode() and not os.getenv("RUN_LIVE_DB_TESTS"): return None` before `is_valid_supabase_config()` in `get_supabase_client()`.
   - **Complexity:** Low | **Affected:** `backend/careerpath/database.py` | **DB Changes:** None | **Effort:** 30 mins | **Risk:** Very Low.

---

### Priority 2: High-Impact, Low-Risk Improvements

6. **Fix Skill Vocabulary Gap Between Onboarding Starter Chips and O*NET `master_roles.json`**
   - **Finding:** 7 of 25 `_allStarterSkills` (`Flutter`, `Machine Learning`, `Data Analysis`, `Cybersecurity`, `HTML/CSS`, `Spring Boot`, `FastAPI`) match **0 roles** in `master_roles.json`. Also `Software Developers` (`15-1252.00`) dropped `Python` and `SQL` due to `[:15]` CSV slicing in `build_master_db.py`.
   - **Solution:** Expand `SKILL_ALIASES` (e.g., `html/css` -> `cascading style sheets css` / `hypertext markup language html`; `machine learning` -> `python` / `tensorflow` / `scikit-learn`; `data analysis` -> `pandas` / `sql` / `tableau`) and increase `tech_skills` limit or prioritize core languages in `build_master_db.py`.
   - **Complexity:** Low–Medium | **Affected:** `recommendation_engine.py`, `backend/build_master_db.py`, `master_roles.json`, `onboarding_wizard_screen.dart` | **DB Changes:** Re-run `seed_database.py` | **Effort:** 4–6 hours | **Risk:** Low.

7. **Wire Already-Built Resume Management Endpoints into Flutter UI**
   - **Finding:** Backend + `ApiService` already implement `listResumes()`, `getResumeDownloadUrl()`, `deleteResume()`, but no UI exposes them.
   - **Solution:** Add a "My Resumes" drawer/section in Dashboard or Profile Settings showing uploaded PDFs with signed download & delete actions.
   - **Complexity:** Low | **Affected:** `dashboard_screen.dart` (or new `resumes_sheet.dart`) | **DB Changes:** None | **Effort:** 3–4 hours | **Risk:** Low.

8. **Fix `OnboardingWizardScreen` Navigation Stack & Profile Editing (`dashboard_screen.dart:310`)**
   - **Finding:** Editing profile from Dashboard opens `OnboardingWizardScreen` via `Navigator.push`, which exits via `Navigator.pushReplacement`, leaving the old `DashboardScreen` under it and failing to reflect `collegeName`/`branch`/`graduationYear` fields anywhere in UI.
   - **Solution:** Use `pushAndRemoveUntil` back to `AuthGate` or return updated profile via `Navigator.pop`, and add optional College/Branch fields to Step 1.
   - **Complexity:** Low | **Affected:** `onboarding_wizard_screen.dart`, `dashboard_screen.dart` | **DB Changes:** None | **Effort:** 2 hours | **Risk:** Low.

9. **Make `flutter build web` Copy Root/Asset Manifests Cleanly & Fix Stale `widget_test.dart`**
   - **Finding:** Test #9 in `widget_test.dart` checks for legacy labels `'Next: Track'` / `'Upload PDF'` and silently passes without asserting Step 3! Also automate manifest presence check after `flutter build web`.
   - **Complexity:** Low | **Affected:** `test/widget_test.dart`, build script | **DB Changes:** None | **Effort:** 1–2 hours | **Risk:** Very Low.

10. **Clean Up Unused / Legacy Artifacts (`firestore_profile_service.dart`, `firebase_options_live.dart`, `users_db.json` legacy fallback)**
    - **Finding:** `FirestoreProfileService` is unused experimental code; `users_db.json` is still written by `/update-profile`.
    - **Complexity:** Low | **Affected:** `lib/`, `main.py` | **DB Changes:** None | **Effort:** 1–2 hours | **Risk:** Low.

---

### Priority 3: Medium-Term Improvements

11. **True Multi-Factor Explainable Scoring (Skill Overlap + RIASEC Alignment + Education Fit)**
    - **Benefit:** Transparent score breakdown (`Skill Match: 60%`, `Interest/RIASEC Fit: 25%`, `Academic Stage Fit: 15%`) shown visually in `RoleDetailScreen`.
    - **Complexity:** Medium | **Affected:** `recommendation_engine.py`, `models.dart`, `role_detail_screen.dart` | **DB Changes:** None | **Effort:** 1–2 days | **Risk:** Medium (requires updating recommendation unit tests).

12. **Personalized Learning Progress Tracking & Interactive Roadmaps**
    - **Benefit:** Students can check off missing skills, roadmap milestones, and courses, updating their readiness score live.
    - **Complexity:** Medium | **Affected:** New Supabase table (`student_roadmap_progress`), `database.py`, `main.py`, `role_detail_screen.dart` | **DB Changes:** Add `student_roadmap_progress` migration | **Effort:** 2–3 days | **Risk:** Low–Medium.

13. **Seed & Connect `learning_resources`, `certifications`, `internships`, and `interview_questions`**
    - **Benefit:** Replaces hardcoded fallback lists and generic Coursera search URLs with curated domain/role-specific resources and makes `RoleDetailScreen` fetch `/api/v1/job-roles/{id}/resources|internships|interview-questions`.
    - **Complexity:** Medium | **Affected:** `seed_database.py`, `database.py`, `role_detail_screen.dart` | **DB Changes:** Seed existing schema tables + add `role_id` / `application_url` alignment | **Effort:** 2 days | **Risk:** Low.

14. **Side-by-Side Career Comparison & Student Feedback Loop**
    - **Benefit:** Compare 2–3 roles across matched skills, missing high-priority skills, education, and readiness; add thumbs-up/down feedback on recommendations.
    - **Complexity:** Medium | **Affected:** New Flutter comparison modal, new `recommendation_feedback` table + endpoint | **DB Changes:** Add `recommendation_feedback` table | **Effort:** 2–3 days | **Risk:** Low.

---

### Priority 4: Advanced Future Enhancements

15. **Semantic / Embedding-Based Skill & Resume Matching (Sentence-Transformers / TF-IDF)**
    - **Benefit:** Bridges vocabulary gaps automatically (e.g., `"Deep Learning"` ~ `"PyTorch"`, `"Backend API"` ~ `"FastAPI"`). Can run offline at build time to precompute O*NET role embeddings.
    - **Complexity:** High | **Effort:** 1 week | **Risk:** Medium (RAM usage on Render Free 512MB tier must be watched carefully!).

16. **LLM-Backed Contextual Career Advisor (`POST /career-chat`)**
    - **Benefit:** Replaces rule-based `if/elif` templates in `main.py:878-991` with grounded RAG over O*NET role data and student profile.
    - **Complexity:** Medium–High | **Effort:** 3–5 days | **Risk:** Medium (API cost, latency, prompt injection defense).

17. **Recommendation Evaluation Harness (Offline Benchmark + Student Cohort Study)**
    - **Benefit:** Measure Precision@5, NDCG@10, and student usefulness ratings using anonymized student profiles or synthetic benchmark personas.
    - **Complexity:** Medium | **Effort:** 3–4 days | **Risk:** Low.

---

### Unnecessary Changes to Avoid
- **Do NOT migrate off Supabase to Cloud Firestore right now:** The Option A in-memory caching + Render warmup already reduced warm latency to ~800ms, and migrating 13 relational tables + private file storage introduces major cost/re-engineering risk without solving the core domain/skill-vocabulary bugs.
- **Do NOT introduce heavy ML frameworks (PyTorch/TensorFlow) inside the Render Free web service:** Render Free has 512 MB RAM; loading heavy models at runtime will OOM-crash the container. Precompute embeddings offline if ever added.
- **Do NOT remove mandatory email verification or client-side/server-side UID isolation.**
