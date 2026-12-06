# CareerPath — Complete Project Audit & Technical Architecture Report

**Audit Date:** 2026-12-06  
**Repository:** `C:\Users\ambat\OneDrive\Desktop\careerpath`  
**Git Branch:** `main`  
**Latest Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb` (`perf(profile): implement Option A profile-loading optimizations and in-memory session caching`)  
**Audit Scope:** Read-only code, architecture, security, database, recommendation engine, testing, and live endpoint verification. No application files, schemas, configurations, or student records were altered.

---

## 1. Project Overview

### 1.1 Project Name & Purpose
**CareerPath** (*AI-Powered Student Career Roadmap & Intelligence Platform*; `pubspec.yaml` description: *"PathFinder - Student Career Roadmap & AI Guidance Application"*) is a cross-platform Web and Mobile (Android) career guidance system designed for undergraduate students, particularly engineering students across Software, Data, Cloud, Cybersecurity, Mechanical, Civil, Electronics, and Enterprising tracks.

### 1.2 Problem Statement
Undergraduate students face four recurring challenges while transitioning from academics to employment:
1. **Curriculum-Industry Disconnect:** University coursework updates slowly relative to industry software/tooling expectations.
2. **Opaque Career Alignment:** Students lack quantitative feedback on which occupational roles match their existing skillset and which exact tools they are missing.
3. **Fragmented Preparation:** Skill gap checks, courses, certifications, internship feeds, and interview prep live across disconnected websites.
4. **Unstructured Multi-Year Planning:** Guidance differs drastically between a 1st-year freshman and a 4th-year placement candidate.

### 1.3 Target Users & Main Objectives
- **Target Users:** Undergraduate engineering/STEM students (Years 1–4; schema also supports Year 5/6, Graduate/PG/Alumni strings).
- **Objectives:**
  - Authenticate students securely via Firebase Authentication (Email/Password + Google OAuth) with mandatory email verification.
  - Index 901 standardized O*NET 28.0 occupations and 408 technical skills.
  - Compute deterministic, explainable weighted skill-match scores (`0–100`) and prioritize missing skills.
  - Generate year-aware action roadmaps, curated learning links, internship streams, and interview preparation prompts.
  - Isolate student profiles, career selections, PDF resumes, and profile photos per verified Firebase `uid` using Supabase PostgreSQL and private Supabase Storage.

### 1.4 Current Development Status
- **Prototype / Academic Production Build Complete, with Active Runtime Caveat:** Frontend is built and hosted on Firebase Hosting (`https://careerpath-26fa0.web.app`), and the FastAPI API is hosted on Render Free Tier (`https://careerpath-api-xf3m.onrender.com`).
- **Live Outage Observed During 2026-12-06 Audit:** The configured Supabase host (`mtudkdnmrmeonpdzhxwz.supabase.co`) currently fails DNS resolution (`NXDOMAIN` / `[Errno -2] Name or service not known`). While stateless/catalog endpoints on Render and the Flutter Web shell on Firebase Hosting respond with HTTP 200, all database-backed student operations fail until the Supabase instance is restored or re-provisioned.

### 1.5 Complete End-to-End User Journey
1. **Launch & Warmup (`LoginScreen`):** Flutter Web (`main.dart` -> `AuthGate` -> `LoginScreen`) loads and dispatches a throttled non-blocking warmup ping (`GET /api/v1/database/health`) to wake Render from free-tier sleep.
2. **Authentication:** Student signs in with Google OAuth (`signInWithPopup` on Web / `signInWithProvider` on Android) or registers/logs in via Email & Password (`AuthService`). Registration automatically sends a Firebase verification email.
3. **Email Verification Gate (`AuthGate` + `EmailVerificationScreen`):** Because `REQUIRE_EMAIL_VERIFICATION` defaults to `true`, unverified email/password accounts are held at `EmailVerificationScreen` (with 60s resend cooldown, `reloadCurrentUser()` check, and manual `oobCode` link/code resolver).
4. **Session Initialization (`_StudentSessionLoader` in `auth_gate.dart`):** Calls `ApiService.getProfile()`. If the wait exceeds 4 seconds (Render cold start), the UI displays a live elapsed-seconds notice.
5. **Onboarding (`OnboardingWizardScreen`):** If `profile == null` or `!onboardingCompleted`, routes to a **3-step** wizard:
   - *Step 1:* Full Name + Academic Year (`1` to `4`).
   - *Step 2:* Target Career Track (`Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, `Electronics`, `Enterprising`).
   - *Step 3:* Skills Selection (25 starter chips, custom chip entry, paste-text extractor, or PDF upload to `/api/v1/resumes` with PyMuPDF extraction and confirmation dialog).
6. **Dashboard (`DashboardScreen`):** Displays hero banner (with editable private profile image), KPI metrics (Roles Found, Top Readiness, Active Skills), Target Career Goal banner (if selected), live search/readiness filter chips (`All`, `Ready (>=70%)`, `High Match (>=50%)`), Role Explorer cards, and floating **CareerPath AI** chat button (`CareerChatSheet`).
7. **Role Deep Dive & Target Persistence (`RoleDetailScreen`):** Selecting any role opens a 4-tab view (*Skills & Gap Analysis*, *Courses & Certs*, *Internships*, *Interview Qs*) plus a **Set as Target Career** button (`PUT /api/v1/profile/selected-career`).

---

## 2. Complete Project Folder Structure

- **Project Root Path:** `C:\Users\ambat\OneDrive\Desktop\careerpath`
- **Frontend Root Path (`pubspec.yaml`):** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath`
- **Backend Root Path (`main.py`):** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath` *(shared combined directory)*
- **FastAPI Entry Point:** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath\main.py` (`app = FastAPI(...)`)
- **`pubspec.yaml` Location:** `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath\pubspec.yaml`

### 2.1 Source Directory Tree (Excluding Build Caches & Dependencies)

```text
careerpath/
├── .gitignore                                # Secret, build, and student-data exclusions
├── LICENSE
├── README.md                                 # Main repository README
├── package-lock.json                         # Minimal lockfile stub (packages: {})
├── render.yaml                               # Render Free Web Service blueprint (rootDir: backend/careerpath)
├── CareerPath_Final_Submission/              # Academic review documentation (01..10.md) + debug APK
├── diagrams/                                 # Architecture/Methodology drawio, pdf, png (untracked)
├── scratch/                                  # Helper scripts & cropped assets (gitignored)
├── careerpath using mongodb/                 # Legacy MongoDB prototype folder (gitignored)
└── backend/
    ├── onet_data/                            # Raw O*NET 28.0 CSV datasets (6 files)
    └── careerpath/                           # ACTIVE COMBINED FLUTTER + FASTAPI WORKSPACE
        ├── .env                              # Local env secrets (gitignored)
        ├── .env.example                      # Env var template
        ├── .firebaserc                       # Firebase project alias (careerpath-26fa0)
        ├── firebase.json                     # Hosting public: build/web + FlutterFire metadata
        ├── firestore.rules                   # Security rules for unused experimental Firestore prototype
        ├── Dockerfile                        # Python 3.12-slim production container (port 8080)
        ├── deploy_remote_web.ps1             # Helper script for Cloudflare tunnel + Firebase web deploy
        ├── pytest.ini                        # Pytest warning filters
        ├── requirements.txt                  # Python runtime & test dependencies
        ├── pubspec.yaml / pubspec.lock       # Flutter SDK & Dart dependencies
        ├── analysis_options.yaml             # flutter_lints configuration
        ├── main.py                           # FastAPI app + 31 route handlers
        ├── security.py                       # Firebase Admin SDK & Google cert JWT validator + email policy
        ├── database.py                       # Supabase PostgreSQL client, TTL profile cache & test double
        ├── storage_service.py                # PDF/image validation, EXIF stripping, Supabase Storage ops
        ├── recommendation_engine.py          # Deterministic weighted skill matcher & year roadmap builder
        ├── seed_database.py                  # Idempotent O*NET seeder for Supabase tables
        ├── migrate_legacy_profiles.py        # Legacy users_db.json -> Supabase migration utility
        ├── test_backend.py                   # 54 pytest unit/integration/security tests
        ├── users_db.json                     # Legacy JSON store (gitignored)
        ├── users_db_pre_stage3.json.bak      # Legacy pre-Stage-3 backup (gitignored)
        ├── backend/                          # O*NET data builder & processed JSON catalogs
        │   ├── build_master_db.py            # Merges 6 O*NET CSVs into JSON catalogs
        │   ├── master_roles.json             # 901 O*NET occupations with skills & RIASEC scores
        │   ├── skills_dictionary.json        # 408 extracted technical/workplace skills
        │   ├── main_legacy_v1.py.bak         # Legacy Stage-1 FastAPI implementation
        │   └── *.csv                         # Duplicate copies of the 6 O*NET CSVs
        ├── supabase/
        │   ├── deploy_all_migrations.sql     # Consolidated Stage 3 + Stage 4 DDL & RLS script
        │   └── migrations/
        │       ├── 20261029000000_stage3_initial_schema.sql
        │       └── 20261029000001_stage4_storage_schema.sql
        ├── lib/                              # Flutter application Dart code
        │   ├── main.dart                     # Firebase init, URL probe, CareerPathApp root
        │   ├── firebase_options.dart         # Active FirebaseOptions (Web, Android, iOS)
        │   ├── firebase_options_live.dart    # Unused duplicate FlutterFire config
        │   ├── core/
        │   │   ├── app_config.dart           # Production URL & multi-candidate local prober
        │   │   ├── auth_config.dart          # REQUIRE_EMAIL_VERIFICATION compile-time policy
        │   │   └── auth_gate.dart            # Auth state router, cold-start timer & retry screen
        │   ├── models/models.dart            # UserProfile, JobRole, CourseItem, InternshipItem, ChatMessage
        │   ├── screens/
        │   │   ├── login_screen.dart         # Sign-in/Register tabs, Google Sign-In, Reset Password
        │   │   ├── email_verification_screen.dart # Verification gate, 60s resend cooldown, manual code
        │   │   ├── onboarding_wizard_screen.dart  # 3-step onboarding + PDF resume upload/scan
        │   │   ├── dashboard_screen.dart     # Hero banner, target goal, search/filter, Role Explorer
        │   │   └── role_detail_screen.dart   # 4-tab role analysis + Target Career persistence
        │   ├── services/
        │   │   ├── api_service.dart          # HTTP REST client, UID session cache, bounded retries
        │   │   ├── auth_service.dart         # FirebaseAuth wrapper (Email, Google, OOB, Reload, Logout)
        │   │   └── firestore_profile_service.dart # Unused experimental Firestore REST prototype
        │   ├── theme/app_theme.dart          # Material 3 color palette, typography, shadows
        │   └── widgets/career_chat_sheet.dart # Bottom-sheet advisor chat UI
        ├── test/
        │   ├── session_caching_test.dart     # 4 unit tests for UID cache clearing & copyWith
        │   └── widget_test.dart              # 13 Flutter widget/model/AuthConfig tests
        ├── web/                              # index.html, manifest.json, favicon.png, icons/
        └── android/, ios/, linux/, macos/, windows/ # Flutter platform runners
```

---

## 3. Technology Stack (Verified Installed/Locked Versions)

| Layer | Technology | Exact Verified Version | Purpose in Project |
| :--- | :--- | :--- | :--- |
| **Frontend Framework** | Flutter / Dart | Flutter `3.47.8` / Dart `3.13.7` | Cross-platform Web (CanvasKit) & Android UI |
| **Frontend HTTP** | `http` (Dart) | `1.6.0` (`pubspec.lock`) | Authenticated REST requests, multipart uploads, retries |
| **Frontend Auth SDK** | `firebase_core`, `firebase_auth` | `5.1.0`, `7.0.1` | Email/password, Google OAuth, JWT token generation |
| **File & URL Plugins** | `file_picker`, `url_launcher`, `cupertino_icons` | `13.3.0`, `6.3.3`, `1.0.9` | PDF/image selection, external Coursera/LinkedIn links |
| **Backend Framework** | Python / FastAPI / Uvicorn / Starlette | Python `3.12.10` / FastAPI `0.162.0` / Uvicorn `0.54.0` / Starlette `1.10.0` | Async/sync REST API, Pydantic validation, CORS |
| **Schema Validation** | Pydantic / `pydantic-core` | `2.14.1` / `2.50.1` | Typed request models and field exclusion |
| **Auth Verification** | `firebase_admin` / `google-auth` / `PyJWT` | `7.7.0` / `2.62.0` / `2.15.1` | Server-side Firebase ID token verification & ADC fallback |
| **Database & Storage** | `supabase` (`postgrest`, `storage3`, `realtime`) | `2.33.0` | Managed PostgreSQL 15 client + private Storage buckets |
| **Resume Processing** | PyMuPDF (`pymupdf` / `fitz`) | `2.0` | PDF validation (encryption, page count) & text extraction |
| **Image Sanitization** | Pillow (`PIL`) | `13.0.0` | Format/dimension validation & EXIF-stripping re-encode |
| **Dataset ETL** | `pandas` / `numpy` | `3.1.0` / `2.5.4` | Offline CSV-to-JSON ETL (`build_master_db.py`) |
| **AI / Recommendation** | Deterministic Python Rule Engine (`recommendation_engine.py`) | Custom (`v2.4.0`) | Weighted technical skill recall, alias normalization, template roadmaps/chat. *(No ML model training or LLM inference is used.)* |
| **Testing** | `pytest` / `pytest-cov` / `httpx` / `flutter_test` | `9.2.0` / `7.1.0` / `0.28.1` | Backend API/security suite & Flutter widget/unit tests |
| **Hosting & Infra** | Firebase Hosting, Render Free Tier, O*NET 28.0 | — | Static Web CDN + Python Web Service + occupational dataset |

---

## 4. System Architecture

### 4.1 Component Communication
- **Frontend -> Firebase Auth:** Authenticates user directly using public client config (`firebase_options.dart`), obtaining an RS256 Firebase ID Token (JWT).
- **Frontend -> FastAPI Backend:** Sends HTTPS REST calls (`Authorization: Bearer <id_token>`) to `AppConfig.backendBaseUrl`.
- **FastAPI -> Firebase Verification (`security.py`):** Verifies signature, expiration, revocation, `aud`, and `iss` via `firebase_admin.auth.verify_id_token()`, with automatic fallback to `google.oauth2.id_token.verify_firebase_token()` if ADC/service-account JSON is absent. `get_current_verified_user` rejects unverified emails with HTTP `403` when `REQUIRE_EMAIL_VERIFICATION=true`.
- **FastAPI -> Supabase (`database.py`, `storage_service.py`):** Uses server-only `SUPABASE_SECRET_KEY` to query PostgreSQL and manage private Storage objects under `{firebase_uid}/`. A 60-second in-memory TTL cache (`_profile_cache`) reduces redundant profile lookups.
- **Local vs Production Architecture:**
  - *Local:* `AppConfig.resolveBackendBaseUrl()` probes `127.0.0.1:8000` -> `192.168.1.5:8000` -> `10.0.2.2:8000` (`650ms` each). Local Web runs on `localhost:3000`.
  - *Production:* Release Web compiles `kReleaseMode && kIsWeb` directly to `https://careerpath-api-xf3m.onrender.com`, bypassing local probes.

### 4.2 Architecture & Flow Diagrams

```mermaid
flowchart TB
    subgraph Clients["Client Layer"]
        Web["Flutter Web Release<br/>(Firebase Hosting: careerpath-26fa0.web.app)"]
        Android["Flutter Android App<br/>(com.example.careerpath)"]
    end

    subgraph Auth["Identity Provider"]
        FB["Firebase Authentication<br/>(Email/Password + Google OAuth)"]
    end

    subgraph API["Backend Service (Render Free / Local Uvicorn)"]
        FastAPI["FastAPI main.py (31 routes)"]
        Sec["security.py<br/>(JWT + Email Verification Gate)"]
        Rec["recommendation_engine.py<br/>(901 O*NET Roles in RAM)"]
        Store["storage_service.py<br/>(PyMuPDF + Pillow EXIF Strip)"]
    end

    subgraph CloudData["Supabase Cloud (Currently NXDOMAIN on Dec 6, 2026)"]
        PG[("Supabase PostgreSQL<br/>13 Tables, RLS Enabled")]
        Buckets[("Private Storage Buckets<br/>resumes & profile-images")]
    end

    Web & Android -->|"Sign In / ID Token"| FB
    Web & Android -->|"HTTPS REST + Bearer JWT"| FastAPI
    FastAPI --> Sec
    Sec --> Rec
    Sec --> Store
    FastAPI -->|"Service Role Key"| PG
    Store -->|"Signed URLs / Uploads"| Buckets
```

```mermaid
sequenceDiagram
    actor Student
    participant UI as Flutter AuthGate / LoginScreen
    participant FB as Firebase Auth
    participant API as FastAPI (security.py)
    participant DB as Supabase PostgreSQL

    UI->>API: GET /api/v1/database/health (warmup ping, 60s throttle)
    Student->>UI: Email/Password or Google Sign-In
    UI->>FB: Authenticate & obtain ID Token
    alt !emailVerified & REQUIRE_EMAIL_VERIFICATION=true
        UI-->>Student: Hold at EmailVerificationScreen (Resend / Check / OOB Code)
    else Verified
        UI->>API: GET /api/v1/profile (Bearer JWT, 40s timeout, 2 retries on 502/503)
        API->>API: Verify JWT + email_verified claim -> AuthenticatedUser(uid)
        API->>DB: SELECT * FROM student_profiles WHERE firebase_uid = uid
        DB-->>API: Profile (or 404)
        API-->>UI: JSON Profile -> OnboardingWizardScreen or DashboardScreen
    end
```

```mermaid
flowchart LR
    A["Profile: domain + student_skills + academic_year"] --> B["Deduplicate & normalize_skill()<br/>(SKILL_ALIASES)"]
    B --> C["Filter ROLES_DB (901 roles)<br/>by domain substring & search_query"]
    C --> D["For each role: loop technical_skills (<=15)"]
    D --> E{"is_skill_match()<br/>exact OR regex word-boundary?"}
    E -- Yes --> F["Add to matched_skills<br/>matched_weight += (1.5 if in_demand else 1.0)"]
    E -- No --> G["Add to missing_skills"]
    F & G --> H["readiness_score = round((matched_weight / total_weight) * 100)"]
    H --> I["prioritize_skills_to_learn()<br/>& build_roadmap(year 1..4)"]
    I --> J["Sort by (-readiness_score, -len(matched), title)<br/>Slice [offset : offset+limit]"]
```

---

## 5. Frontend Analysis (`backend/careerpath/lib/`)

### 5.1 Screens & Components Inventory

| Component / Screen | File Path | Purpose | Status |
| :--- | :--- | :--- | :--- |
| **Root App** | `lib/main.dart` | Initializes Firebase & `AppConfig.resolveBackendBaseUrl()`, mounts `MaterialApp` (`CareerPathApp`) | Verified |
| **Auth Gate & Loader** | `lib/core/auth_gate.dart` | Routes unauthenticated -> Login, unverified -> EmailVerification, verified -> `_StudentSessionLoader` (cold-start timer + retry notice) -> Onboarding/Dashboard | Verified (widget tests + code audit; live dashboard unverified without credentials) |
| **Login / Register** | `lib/screens/login_screen.dart` | Dual-tab Sign In / Create Account, Google OAuth, Forgot Password modal, Account Not Found modal, warmup call, demo credential helper card | Verified on live Web (`careerpath-26fa0.web.app`) |
| **Email Verification** | `lib/screens/email_verification_screen.dart` | Enforces verification via `reloadCurrentUser()`, 60s resend cooldown, inline status banner, expandable manual `oobCode`/URL input | Verified (widget test + API verification check) |
| **Onboarding Wizard** | `lib/screens/onboarding_wizard_screen.dart` | 3-step `PageView` (Name & Year 1–4; Domain Track; 25 starter skills + custom input + text paste + PDF upload & review modal) | Widget mount tested; full E2E submission blocked by live Supabase outage |
| **Dashboard** | `lib/screens/dashboard_screen.dart` | Hero banner with profile image sheet (upload/replace/delete), Target Career Goal card, 3 KPI cards, search & score filters, Role cards, FAB to AI Chat | Widget tested; live authenticated session NOT TESTED |
| **Role Detail** | `lib/screens/role_detail_screen.dart` | 4-tab view (Skills & Gap + Year Roadmap; Courses & Certs; Internships; Interview Qs), circular readiness ring, `Set as Target Career` persistence | Widget tested; live authenticated session NOT TESTED |
| **AI Chat Drawer** | `lib/widgets/career_chat_sheet.dart` | Modal bottom sheet with markdown-lite bold/bullet formatting, suggested role cards, quick chips, and `ApiService.careerChat()` call | Implemented; not separately unit tested in `widget_test.dart` |

### 5.2 State Management, Services, Models & UX Evaluation
- **State Management:** Built-in Flutter `StatefulWidget` + `setState` + `StreamBuilder<User?>` + `FutureBuilder<_SessionPayload>`, backed by static UID-scoped in-memory caches inside `ApiService` (`_cachedProfile`, `_cachedRoles`, `_cachedSelectedCareer`, `_cachedProfileImageUrl`). Zero external state library (no Provider/Riverpod/Bloc).
- **Services:** `AuthService` (`lib/services/auth_service.dart`), `ApiService` (`lib/services/api_service.dart`), and an **unused** experimental `FirestoreProfileService` (`lib/services/firestore_profile_service.dart`).
- **Models (`lib/models/models.dart`):** `UserProfile` (parses both Supabase normalized arrays and legacy JSON formats), `JobRole`, `CourseItem`, `InternshipItem`, `ChatMessage`.
- **UI/UX Strengths:** Cohesive Material 3 indigo/teal palette (`AppTheme`), responsive centered `480px` auth card, transparent Render cold-start timer (`_secondsElapsed >= 4`), immediate feedback via `SnackBar`s and progress rings.
- **UI/UX Weaknesses:**
  - `LoginScreen` hardcodes a stale demo credential helper box (`student@careerpath.edu` / `password123`) and displays a fixed `SizedBox(height: 480)` around `TabBarView` (causing awkward scrolling on the 4-field Registration tab).
  - `OnboardingWizardScreen` collects `Name` & `Year`, never exposing `collegeName`, `branch`, or `graduationYear` inputs even though `UserProfile` and backend support them.
  - Editing profile from Dashboard pushes `OnboardingWizardScreen`, which calls `Navigator.pushReplacement`, leaving the stale `DashboardScreen` underneath in the navigation stack.
  - No UI exists to view, download, or delete previously uploaded resumes (`ApiService.listResumes`, `getResumeDownloadUrl`, `deleteResume` are unused).
  - `RoleDetailScreen` fetches `getSelectedCareer()`, but sets `_isTargetCareer = true` with `onPressed: null` once selected — there is no way to unselect, and no way to update skills from Dashboard without redoing the wizard.

---

## 6. Backend Analysis (`backend/careerpath/`)

- **Entry Point (`main.py`):** FastAPI `2.4.0` (root `/` JSON still reports `"version": "2.3.0"`). Loads `master_roles.json` (901 roles) and `skills_dictionary.json` (408 skills) at module import into global RAM lists (`ROLES_DB`, `SKILLS_DICT`).
- **Architecture Pattern:** Monolithic `main.py` containing all 31 route handlers directly (no `APIRouter` modular split), delegating to helper modules: `security.py`, `database.py`, `storage_service.py`, and `recommendation_engine.py`.
- **Middleware & Exception Handling:** `CORSMiddleware` reading comma-separated `ALLOWED_ORIGINS` (credentials enabled, `*` methods/headers). Global `@app.exception_handler(DatabaseUnavailableError)` returns HTTP `503`.
- **Logging:** Standard Python `logging` in `database.py` and `storage_service.py`; `print()` statements in `main.py` and `security.py`. No structured JSON logging or request correlation IDs.
- **Background Tasks:** None (`BackgroundTasks` is not used).
- **Reliability & Caching:** `database.py` caches profiles in `_profile_cache` for `_PROFILE_CACHE_TTL_SECONDS = 60` per `firebase_uid` and invalidates on writes. However, because Supabase SDK is synchronous (`httpx` sync client) and endpoints are a mix of `def` and `async def` (e.g., `recommend_roles` and `career_chat` are `async def` running CPU loops, while `upload_student_resume` is `async def` calling blocking sync `StorageService` & Supabase SDK calls!), blocking calls inside `async def` handlers can stall the Uvicorn event loop under concurrency.
- **Complete API Endpoint Table:** See companion file [`CAREERPATH_DATABASE_AND_API.md`](CAREERPATH_DATABASE_AND_API.md) Section 5 for all 31 route handlers with methods, auth, request schemas, responses, and test statuses.

---

## 7. Database Analysis

- **Migrations (`backend/careerpath/supabase/`):** Two SQL migrations consolidated into `deploy_all_migrations.sql`:
  1. `20261029000000_stage3_initial_schema.sql` (12 tables + RLS)
  2. `20261029000001_stage4_storage_schema.sql` (`student_files` table + `profile_image_file_id` FK on `student_profiles` + private buckets `resumes` and `profile-images` + anon deny policies)
- **Tables (13 Total):** `student_profiles`, `skills`, `student_skills`, `career_domains`, `student_interests`, `job_roles`, `job_role_skills`, `student_career_selections`, `student_files`, `learning_resources`, `certifications`, `internships`, `interview_questions`.
- **Full Columns, Keys, Constraints, Indexes, RLS, and Mermaid ER Diagram:** Documented in [`CAREERPATH_DATABASE_AND_API.md`](CAREERPATH_DATABASE_AND_API.md).
- **Reference Data Counts & Integrity Findings:**
  - Local source JSON catalogs contain **901 roles** (`master_roles.json`), **408 skills** (`skills_dictionary.json`), and **6 primary RIASEC domains**.
  - Live Supabase row counts could **not** be queried on `2026-12-06` because `mtudkdnmrmeonpdzhxwz.supabase.co` resolves to `Non-existent domain` (`NXDOMAIN`) in DNS.
  - **Key Integrity Mismatches:**
    1. `seed_database.py` does **not** populate `learning_resources`, `certifications`, `internships`, or `interview_questions`.
    2. `internships` SQL schema lacks the `application_url` column used in `database.py` fallback dicts, and `learning_resources` / `certifications` link to `skill_id` rather than `role_id`, yet `database.get_*_for_role()` ignores `role_id` and `domain` on DB queries (`client.table(...).select("*").limit(20)`).
    3. Runtime `ROLES_DB` assigns `role_id = idx + 1` in Python memory rather than fetching `job_roles.role_id` from PostgreSQL, creating an implicit ID-sync dependency for the `student_career_selections.selected_role_id` foreign key.
    4. Uncommitted local fix in `database.py` adds case-insensitive deduplication to `set_student_skills` and `set_student_interests` to avoid PK (`23505`) errors; this fix is NOT yet committed or deployed to Render.

---

## 8. Authentication and Security

- **Authentication Providers:** Firebase Authentication supporting Email/Password and Google OAuth (`signInWithPopup` / `signInWithProvider`). Legacy `/login` and `/register` return `410 Gone`.
- **Email Verification:** Strictly enforced by default (`AuthConfig.isEmailVerificationRequired` defaults to `true` in `auth_config.dart`; `security.is_email_verification_enforced()` defaults to `True` in `security.py`; `render.yaml` sets `"true"`). Unverified tokens receive `HTTP 403 Forbidden`.
- **Password Reset & Account Recovery:** Triggered via `AuthService.sendPasswordResetEmail()`, handled natively by Firebase Auth.
- **Session Persistence & Logout:** Firebase SDK persists tokens across reloads; `AuthService.logout()` clears `ApiService` UID caches (`clearSessionCache()`) and signs out of Firebase.
- **Token Verification & Isolation:** `security.py` extracts `uid` from verified JWT (`auth.verify_id_token` or `google_id_token.verify_firebase_token` verifying `iss`, `aud`, `sub`, expiration). Every database query filters strictly by `auth_user.uid` — client payloads cannot specify another user's UID.
- **File Upload Security (`storage_service.py`):** Enforces 5 MB / 15-page / `%PDF-` / unencrypted checks for PDFs; 2 MB / `PNG|JPEG` / `4096x4096` / `16MP` decompression-bomb guard + PIL re-encoding to strip EXIF metadata for images; filename traversal sanitization via `os.path.basename` whitelist; 60-second signed URLs; automatic storage rollback if DB insert fails.
- **Security Weaknesses Identified:**
  1. **No Rate Limiting:** Auth/upload/chat endpoints lack FastAPI rate limiting (DoS / quota exhaustion risk on PDF parsing and storage).
  2. **Legacy `/update-profile` Email Mismatch Risk (`main.py:246-285`):** Uses `req.email` supplied by client as key in local `users_db.json` rather than `auth_user.email` (though Supabase sync still keys by `auth_user.uid`). Also writes unencrypted JSON to disk (`users_db.json`).
  3. **No Server-Side MIME/Filename Enforcement in `/parse-resume` (`main.py:371-392`):** Unlike `/api/v1/resumes`, legacy `/parse-resume` skips `validate_pdf_content()`, so it has no 5 MB file size limit or 15-page cap!
  4. **In-Memory Python Cache Under Multi-Worker Deployments:** `_profile_cache` in `database.py` is process-local (fine for single-worker Render Free, stale across workers if scaled).
  5. **CORS:** Hardcodes `http://localhost:3000` inside `render.yaml` `ALLOWED_ORIGINS` in production, which allows localhost origins to make credentialed browser requests if a user opens an untrusted local app on port 3000 while holding tokens.

---

## 9. Career Recommendation Engine (Core Evaluation)

### 9.1 Honest Classification of Algorithm
Despite README prose mentioning *"modern machine-learning recommendation techniques"* and *"Jaccard skill similarity"*, inspecting `backend/careerpath/recommendation_engine.py` confirms the system uses **neither machine learning nor Jaccard similarity**. There is **no model training, no dataset split, and no evaluation metric**.

Instead, `RecommendationEngine` is a **100% deterministic, rule-based weighted skill-recall engine** paired with substring domain filtering.

### 9.2 Exact Mathematical Formulas & Feature Usage

Given a role $R$ with `technical_skills` list $T_R$ (capped at $\le 15$ skills in `build_master_db.py`) and subset `in_demand_skills` $D_R$, and deduplicated normalized student skills $S$:

1. **Skill Normalization (`normalize_skill`, lines 36–42):** Lowercases, collapses whitespace, maps 22 aliases via `SKILL_ALIASES` (e.g., `py` -> `python`, `aws` -> `amazon web services`, `k8s` -> `kubernetes`).
2. **Skill Matching (`is_skill_match(s, r)`, lines 44–70):** True if `normalize(s) == normalize(r)` OR (when `len(normalize(s)) > 1`) regex word-boundary match `(?<![a-z0-9])normalize(s)(?![a-z0-9])` succeeds inside `normalize(r)`.
3. **Per-Skill Weight (`match_role`, lines 149–163):**
   $$w(r) = \begin{cases} 1.5 & \text{if } \text{normalize}(r) \in \{\text{normalize}(d) : d \in D_R\} \\ 1.0 & \text{otherwise} \end{cases}$$
4. **Readiness / Match Score (`match_role`, lines 166–170):**
   $$\text{readiness\_score} = \begin{cases} 0 & \text{if } \sum_{r \in T_R} w(r) = 0 \\ \text{round}\!\left(\min\!\left(100.0,\; \max\!\left(0.0,\; \frac{\sum_{r \in T_R \cap_{\text{match}} S} w(r)}{\sum_{r \in T_R} w(r)} \times 100.0\right)\right)\right) & \text{otherwise} \end{cases}$$
   *(Note: This is **weighted recall over role requirements**, NOT Jaccard $\frac{|S \cap T_R|}{|S \cup T_R|}$. Extra unmatched student skills are never penalized.)*
5. **Domain & Search Filtering (`rank_roles`, lines 277–296):**
   - Keeps role if `interest_clean == 'all'` or `interest_clean` is a substring of `primary_interest`, `title`, or `description`.
   - Further filters by `search_query` substring in `title`, `description`, or `technical_skills`.
6. **Ranking & Tie-Breaking (`rank_roles`, line 310):**
   Sorted by tuple `(-readiness_score, -len(matched_skills), title)`.
7. **Academic Year & Resume Usage:**
   - `academic_year` does **not** affect score or ranking; it only selects the roadmap text template in `build_roadmap()` and `"Year X+"` eligibility text.
   - Extracted resume skills only influence recommendations if confirmed into `student_skills`.

### 9.3 Critical Dataset & Filtering Findings (Verified by Script Execution)
Running `RecommendationEngine.rank_roles` directly against `master_roles.json` (901 roles) reveals major domain/vocabulary disconnects:
- **`Cloud & DevOps` -> `0` matching roles!**
- **`Cybersecurity` -> `0` matching roles!**
- `Software` -> 13 roles; `Data` -> 63 roles; `Mechanical` -> 23 roles; `Civil` -> 8 roles; `Electronics` -> 6 roles; `Enterprising` -> 97 roles.
- **Starter Skills Coverage:** 7 out of 25 `_allStarterSkills` in `OnboardingWizardScreen` (`Flutter`, `Machine Learning`, `Data Analysis`, `Cybersecurity`, `HTML/CSS`, `Spring Boot`, `FastAPI`) match **0 roles** in `master_roles.json`.
- **CSV Truncation Effect:** `build_master_db.py:46` keeps `[:15]` skills in CSV appearance order; thus `15-1252.00 Software Developers` contains `C`, `C#`, `C++`, `Docker`, `Git`, `Go`, `Angular`, `HTML`, `CSS`, `AWS`, `Kafka`, `JIRA`, `GitHub`, `Terraform`, `JavaScript` — omitting `Python` and `SQL`!

### 9.4 Step-by-Step Worked Example (`15-1252.00` — Software Developers)
Suppose a **Year 3** student has skills `['Python', 'Git', 'Docker', 'AWS', 'SQL']`:
1. **Role `15-1252.00` Requirements:** 15 `technical_skills`, of which 8 are in `in_demand_skills` (`weight = 1.5`) and 7 are standard (`weight = 1.0`). Total weight = $(8 \times 1.5) + (7 \times 1.0) = 19.0$.
2. **Matching:**
   - `'AWS'` -> normalized `'amazon web services'` -> regex matches `'Amazon Web Services AWS software'` (**in-demand**, `+1.5`).
   - `'Docker'` -> matches `'Docker'` (**in-demand**, `+1.5`).
   - `'Git'` -> matches `'Git'` (standard, `+1.0`).
   - `'Python'` & `'SQL'` do not match any of the 15 listed skills for this role.
3. **Final Score Calculation:**
   $$\text{Matched Weight} = 1.5 + 1.5 + 1.0 = 4.0 \implies \text{Score} = \text{round}\!\left(\frac{4.0}{19.0} \times 100\right) = \text{round}(21.0526) = 21\%$$
4. **Output:** `readiness_score = 21`, 3 matched skills, 12 missing skills, `recommended_next_skills` puts `in_demand` missing skills first (`['Apache Kafka', 'Atlassian JIRA', 'C', 'C#', 'C++']`), `explanation = "Career Profile Match: 21%. Early-stage match (3 of 15 skills). Focus on building 'Apache Kafka' first."`.

---

## 10. Skill-Gap Analysis
- **Collection:** Gathered during `OnboardingWizardScreen` Step 3 (chip selection, custom input, paste text, PDF upload) and persisted via `student_skills` junction table (`PUT /api/v1/profile`, `PUT /api/v1/profile/skills`).
- **Gap Calculation & Priority:** Handled inside `RecommendationEngine.match_role` and `prioritize_skills_to_learn()` (`recommendation_engine.py:100-112`), placing missing `in_demand_skills` before general `technical_skills`.
- **Presentation (`RoleDetailScreen` Tab 1):** Shows explanation banner, numbered top-5 `recommended_next_skills` chips, amber `missing_skills` chips, emerald `matched_skills` chips, grey `essential_skills` chips, and a `CircularProgressIndicator` ring.
- **Limitations:** No proficiency levels (`student_skills` lacks a proficiency column despite Stage-4 design doc mentioning one), binary matched/missing classification, and `GET /api/v1/job-roles/{role_id}/skills` is never called by Flutter UI.

---

## 11. Career Roadmap Generation
- **Implementation (`build_roadmap()` in `recommendation_engine.py:72-98`):** Returns a 3-step string list selected purely by `academic_year` (`<=1`, `2`, `3`, or `>=4`), interpolating `recommended_next[:3]` (`top_missing`) and role `title`.
- **What Is Implemented:** Year-differentiated 3-bullet guidance rendered numerically in `RoleDetailScreen` Tab 1.
- **What Is Missing:** No granular topic sequencing, no dependency graph, no weekly/hour time estimates, no persistent progress tracking/checkboxes, and no completion percentage beyond initial skill score.

---

## 12. Resume Analysis
- **Supported Format & Limits:** `.pdf` only, max **5 MB** (`MAX_RESUME_SIZE`), max **15 pages** (`MAX_PDF_PAGES`), unencrypted, `%PDF-` magic header check (`storage_service.py:50-117`). *(Note: Legacy `/parse-resume` skips `validate_pdf_content()`.)*
- **Upload & Storage:** `POST /api/v1/resumes` uploads to private bucket `resumes/{firebase_uid}/{uuid4}.pdf` via `StorageService.save_student_resume()`, writes `student_files` metadata (with automatic storage rollback on DB failure), extracts text with PyMuPDF (`fitz`), and returns up to 25 extracted skills.
- **Extraction Algorithm (`main.py:422`):** `extracted = [skill for skill in SKILLS_DICT if skill.lower() in full_text]`. No NLP, NER, LLM, or section parsing is used.
- **Critical Accuracy Bug:** Because `SKILLS_DICT` contains 1-letter skills (`"C"`, `"R"`) and short tokens (`"Go"`, `"Ada"`), raw substring matching triggers false positives whenever those letters appear inside unrelated words (e.g., `"c"` in `"experience"`, `"go"` in `"google"`).
- **Recommendation Integration:** Extracted skills appear in `_showSkillReviewDialog` during onboarding; only user-confirmed chips are saved to `student_skills`.

---

## 13. Certifications, Internships & Interview Preparation
There are **two disconnected implementations** in the codebase:
1. **Active Codepath (Displayed in UI):** `RecommendationEngine.match_role()` (`recommendation_engine.py:198-228`) synthesizes items dynamically on every recommendation response:
   - *Courses & Certs:* Up to 6 placeholder templates (`"Master {skill} for {title}"`, `"Professional {skill} Credential"`) linking to `https://www.coursera.org/search?query={skill}`. No curated syllabus or validity check.
   - *Internships:* 1 synthetic entry (`"{title} Intern"`) linking to `https://www.linkedin.com/jobs/search/?keywords={title}%20Intern`.
   - *Interview Questions:* 3 templates mentioning `in_demand_skills[:3]` plus 2 hardcoded behavioral/trade-off questions.
2. **Backend DB Endpoints (Unused by UI & Unseeded):** `main.py` exposes `/api/v1/job-roles/{id}/resources`, `/internships`, and `/interview-questions` backed by `database.py`, which query Supabase tables (`learning_resources`, `certifications`, `internships`, `interview_questions`) or return 2–3 generic static fallback items (AWS Cloud Practitioner, CompTIA Security+, AutoCAD; LinkedIn + Wellfound; 3 generic Qs). `RoleDetailScreen` never calls these endpoints.

---

## 14. Complete Feature Inventory

| Feature Name | Description | Frontend | Backend | DB Integration | Testing Status | Current Issues | Completion Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Email/Password Registration & Login** | Firebase Auth account creation & sign-in | `login_screen.dart`, `auth_service.dart` | Token validation in `security.py` | None (Auth in Firebase) | Widget tested; synthetic API login verified Nov 19 | Demo creds box is outdated | **Implemented but not verified** (interactive live login not re-tested Dec 6) |
| **Google Sign-In** | Federated OAuth popup/provider flow | `login_screen.dart`, `auth_service.dart` | Same JWT pipeline | None | Not automated | Requires live user OAuth consent | **Implemented but not verified** |
| **Mandatory Email Verification** | Blocks unverified email users (HTTP 403 / gate) | `auth_gate.dart`, `email_verification_screen.dart` | `get_current_verified_user` | N/A | Backend policy tests PASS; widget test PASS; Nov 19 synthetic 403 test PASS | Resend/OOB live inbox click not automated | **Fully implemented and verified** (policy/gate) |
| **Password Reset Modal** | Sends Firebase reset email | `login_screen.dart` | Firebase client SDK | N/A | Widget test PASS; Nov 19 live click screenshot verified | Reset delivery itself not verified | **Fully implemented and verified** (UI) |
| **3-Step Student Onboarding** | Collects name, year, domain, skills | `onboarding_wizard_screen.dart` | `PUT /api/v1/profile` | `student_profiles`, `student_skills`, `student_interests` | Widget mount test PASS; pytest CRUD PASS in-memory | Live DB offline Dec 6; omits college/branch fields | **Partially implemented** |
| **Career Recommendation Ranking** | Weighted O*NET role matching & ranking | `auth_gate.dart`, `dashboard_screen.dart` | `GET /api/v1/recommendations`, `POST /recommend-roles` | Reads profile/skills/selection | Pytest math tests PASS | `Cloud & DevOps` / `Cybersecurity` return 0 roles | **Partially implemented** (domain filter bug) |
| **Skill-Gap Analysis** | Matched vs missing vs priority skills | `role_detail_screen.dart` Tab 1 | `match_role`, `/job-roles/{id}/skills` | `student_skills` | Pytest + widget test PASS | Separate `/skills` endpoint unused by UI | **Implemented but not verified** (live UI) |
| **Year-Aware Roadmap** | 3 template steps by Year 1–4 | `role_detail_screen.dart` Tab 1 | `build_roadmap()` | None | Pytest PASS | Static templates; no progress tracking | **Partially implemented** |
| **Target Career Selection** | Persist & highlight chosen goal | `role_detail_screen.dart`, `dashboard_screen.dart` | `PUT/GET /api/v1/profile/selected-career` | `student_career_selections` | Pytest PASS in-memory | Cannot clear/unselect; append-only inserts | **Partially implemented** |
| **PDF Resume Upload & Skill Extraction** | Upload PDF to private bucket + PyMuPDF parse | `onboarding_wizard_screen.dart` | `POST /api/v1/resumes`, `/parse-resume` | `student_files` + `resumes` bucket | Pytest PASS in-memory | Substring false positives on `C`/`R`; live storage down Dec 6 | **Partially implemented** |
| **Resume List / Download / Delete** | Manage uploaded PDFs & signed URLs | `ApiService` methods exist; **No UI** | `GET/DELETE /api/v1/resumes*` | `student_files` + `resumes` bucket | Backend tests PASS in-memory | Completely hidden from students in Flutter UI | **Partially implemented** |
| **Profile Photo Upload & Management** | Upload/replace/delete PNG/JPG with EXIF strip | `dashboard_screen.dart` avatar sheet | `POST/GET/DELETE /api/v1/profile-image` | `student_files`, `student_profiles`, `profile-images` bucket | Widget + Pytest PASS in-memory | Live DB/Storage unavailable Dec 6 | **Implemented but not verified** (live) |
| **Courses, Internships & Interview Qs** | Role search URLs & prep prompts | `role_detail_screen.dart` Tabs 2–4 | Inline in `match_role()` + DB endpoints | Reference tables unseeded | Pytest PASS | Generic search links; DB tables unused by UI | **Partially implemented** |
| **AI Career Advisor Chatbot** | Interactive bottom-sheet career advice | `career_chat_sheet.dart` | `POST /career-chat` | None | Pytest PASS | Rule-based templates only; `conversation_history` ignored | **Partially implemented** |
| **Render Cold-Start & Connection Resilience** | Background warmup, 40s timeouts, bounded read retries | `app_config.dart`, `auth_gate.dart`, `api_service.dart`, `login_screen.dart` | `/api/v1/database/health` | N/A | Live Render cold-start & hosting verified Nov 19 | Local backend changes in `database.py` uncommitted | **Fully implemented and verified** (client) |
| **Experimental Firestore Profile Sync** | Direct Firestore REST client & rules | `firestore_profile_service.dart` | None | `firestore.rules` | None | Unused by app; uncommitted prototype | **Not implemented** (in active flow) |
| **Roadmap Progress Tracking & Career Comparison** | Checklists, completion metrics, side-by-side compare | None | None | None | None | Planned only | **Not implemented** |

---

## 15. Deployment & Production Status

### 15.1 Configuration Summary
- **Firebase Hosting (`backend/careerpath/firebase.json`, `.firebaserc`):** Project `careerpath-26fa0`, `public: "build/web"`, SPA rewrite `** -> /index.html`. Deployed frontend URL: `https://careerpath-26fa0.web.app`.
- **Render Hosting (`render.yaml`):** Service `careerpath-api`, Python `3.12.0`, `plan: free`, `region: oregon`, `rootDir: backend/careerpath`, `startCommand: uvicorn main:app --host 0.0.0.0 --port $PORT`. Live backend URL: `https://careerpath-api-xf3m.onrender.com`.
- **Environment Variable Names Only:**
  - *Render / `.env`:* `PYTHON_VERSION`, `ENVIRONMENT`, `HOST`, `PORT`, `DEBUG`, `REQUIRE_EMAIL_VERIFICATION` (`"true"`), `FIREBASE_PROJECT_ID` (`careerpath-26fa0`), `FIREBASE_SERVICE_ACCOUNT_PATH`, `ALLOWED_ORIGINS`, `SUPABASE_URL`, `SUPABASE_SECRET_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_STORAGE_BUCKET`.
  - *Flutter Compile-Time Defines:* `REQUIRE_EMAIL_VERIFICATION` (defaults `true`), `BACKEND_URL` (optional override; Release Web uses `https://careerpath-api-xf3m.onrender.com`).

### 15.2 Live Verification Results (Executed Read-Only on 2026-12-06)

| Target Endpoint | Result (2026-12-06) | Observed Response |
| :--- | :--- | :--- |
| `GET https://careerpath-26fa0.web.app/` | **HTTP 200 OK** | Served Flutter Web `index.html` cleanly. |
| `GET https://careerpath-api-xf3m.onrender.com/` | Timed out on cold request (`10s` timeout), **HTTP 200 OK** once warm | `{"app": "...", "version": "2.3.0", "status": "online", "database_connected": false, "roles_indexed": 901, "skills_indexed": 408}` *(note field omitted in snippet)* |
| `GET https://careerpath-api-xf3m.onrender.com/api/v1/database/health` | **HTTP 200 OK** | `{"status":"error","provider":"Supabase PostgreSQL","live":false,"error":"[Errno -2] Name or service not known"}` |
| `GET https://careerpath-api-xf3m.onrender.com/api/v1/job-roles?limit=2` | **HTTP 200 OK** | Returned 901 O*NET roles from in-memory JSON. |
| `GET .../api/v1/job-roles/1/resources`, `/internships`, `/interview-questions` | **HTTP 200 OK** | Returned fallback resource/internship/question JSONs (because Supabase query caught error and fell back). |

### 15.3 Local vs Production Differences & Reliability Mechanisms
- **Cold Start:** Render Free spins down after ~15 minutes idle (measured 23–28s startup). Flutter Web mitigates this via `warmupBackend()` on `LoginScreen` (throttled to 60s), `AuthGate` elapsed-seconds messaging (`>=4s`), and bounded retries (`_getWithRetry`, read-only `_postWithRetry`) with 35–40s timeouts. Mutations (`saveStudentProfile`, etc.) intentionally use direct HTTP without retries to prevent duplicate database writes.
- **Uncommitted Local-vs-Deployed Divergence:** Frontend reliability fixes in `lib/` were built and deployed to Firebase Hosting on 2026-11-19, **but remain uncommitted in Git**. Backend deduplication fixes in `database.py` and CORS additions in `render.yaml` are local/uncommitted and **not** in Git `HEAD` (`8cc88fd`).

---

## 16. Exact Commands to Run the Project
Provided in full, copy-paste-ready detail for Windows PowerShell in [`CAREERPATH_RUN_COMMANDS.md`](CAREERPATH_RUN_COMMANDS.md) (covering all 14 commands, terminal separation, `venv` package caveats, `firebase.cmd` shim handling, `--web-port 3000` CORS requirement, and common error troubleshooting).

---

## 17. Testing & Quality Assurance (Actual 2026-12-06 Results)

| Suite / Command | Total | Passed | Failed | Skipped / Untested | Details Observed on 2026-12-06 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `flutter analyze` | — | Clean | 0 | 0 | **No issues found!** (6.5s). |
| `flutter test` | 17 | **17** | 0 | **1 internal step unasserted** | `4` tests in `session_caching_test.dart` + `13` in `widget_test.dart` passed. **Caveat:** Test #9 (`widget_test.dart:203-215`) searches for stale button text `'Next: Track'` so the `if (nextBtn.evaluate().isNotEmpty)` guard silently skips checking Step 3 (`Upload PDF Resume`). |
| `python -m pytest -v` *(default, with `.env` loaded)* | 54 | **40** | **14** | 0 | 14 DB/Storage tests failed with `httpx.ConnectError: [Errno 11001] getaddrinfo failed` because `database.py` loads `.env` (`mtudkdnmrmeonpdzhxwz.supabase.co` = NXDOMAIN) instead of using its in-memory mock! |
| `python -m pytest -v` *(with placeholder `SUPABASE_URL`/`KEY` + `TESTING=true`)* | 54 | **54** | 0 | 0 | All 54 backend tests pass against the isolated in-memory test double (41.65s). |
| Live Browser / E2E Flows *(Dec 6)* | — | Public Hosting & API check | Live DB health (`live: false`) | Authenticated Dashboard, Profile, Recommendations, Gap Analysis, Logout/Persistence UI | Live authenticated UI could not pass because live Supabase DNS fails (`NXDOMAIN`) and no interactive user credentials were exercised. |

**Untested Areas in Automated Suites:**
- `CareerChatSheet` widget (`career_chat_sheet.dart`) has zero Flutter widget tests.
- `FirestoreProfileService` has zero unit tests.
- `GET /api/v1/job-roles/{role_id}/skills`, `GET /api/v1/resumes`, and `GET /api/v1/profile/onboarding-status` (authenticated 200 flow) lack assertions in `test_backend.py`.

---

## 18. Current Bugs & Technical Debt

| # | Severity | Issue / File | Cause | Impact | Recommended Solution & Risk |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Critical** | Supabase host `mtudkdnmrmeonpdzhxwz.supabase.co` unreachable (`NXDOMAIN`) | Cloud Supabase project paused/deleted or DNS invalid | Complete outage of all persistent student features in production | Restore/recreate Supabase project, update `.env` & Render env vars, run `deploy_all_migrations.sql` & `seed_database.py`. **Risk: Low.** |
| 2 | **Critical** | Domain filter yields 0 roles for `Cloud & DevOps` & `Cybersecurity` (`recommendation_engine.py:278`) | Substring matching against RIASEC labels instead of mapped technical keywords | Students picking those tracks see an empty dashboard ("No matching roles found") | Add structured domain-to-RIASEC/keyword map + fallback to all roles if 0 match. **Risk: Low.** |
| 3 | **High** | Resume skill parser triggers false positives on `"C"` and `"R"` (`main.py:391, 422`) | Raw `skill.lower() in full_text` instead of word boundaries | Nearly every PDF resume wrongly extracts `C` and `R` | Reuse regex word-boundary matcher from `recommendation_engine.py`. **Risk: Very Low.** |
| 4 | **High** | `pytest` hits live Supabase when `.env` is present (`database.py:53-70`) | `is_valid_supabase_config()` checked before `is_explicit_test_mode()` | Offline test failures (14/54) or unintended mutation of live Supabase DB during tests | Short-circuit to mock store in `is_explicit_test_mode()` unless `RUN_LIVE_DB_TESTS=1`. **Risk: Very Low.** |
| 5 | **High** | 7 of 25 starter skill chips match 0 O*NET roles; `Software Developers` drops `Python` & `SQL` (`build_master_db.py:46`, `onboarding_wizard_screen.dart:57`) | `tech_skills[:15]` truncation + missing aliases (`HTML/CSS`, `Machine Learning`, `Flutter`) | Students enter real skills and get `0%` readiness on target software roles | Expand `SKILL_ALIASES`, raise/smart-rank CSV skill cap, sync chips with `skills_dictionary.json`. **Risk: Low.** |
| 6 | **Medium** | Legacy `/parse-resume` lacks PDF size/page/encryption validation (`main.py:371-392`) | Validation only added to `/api/v1/resumes` | Unbounded memory upload / malformed PDF DoS vector if called directly | Call `validate_pdf_content()` inside `/parse-resume`. **Risk: Very Low.** |
| 7 | **Medium** | Blocking sync Supabase/PyMuPDF calls inside `async def` routes (`main.py:398, 860, 879`) | Mixed sync I/O inside ASGI async handlers | Blocks FastAPI event loop under concurrent requests | Change route functions to `def` (FastAPI threadpool) or use async client. **Risk: Low.** |
| 8 | **Medium** | Dead/unused frontend features & endpoints (`api_service.dart`, `role_detail_screen.dart`, `firestore_profile_service.dart`, `firebase_options_live.dart`) | Incomplete Stage 4/5 UI wiring and leftover Firestore experiment | Dead code, unexposed resume download/delete UI, unseeded DB resource tables | Wire resume manager UI, decide on DB resources vs inline links, archive unused files. **Risk: Low.** |
| 9 | **Medium** | `OnboardingWizardScreen` stack bug & missing fields (`dashboard_screen.dart:311`, `onboarding_wizard_screen.dart:125`) | `push` -> `pushReplacement` leaves stale Dashboard; no College/Branch inputs | Duplicate Dashboard on back stack; unused profile columns | Pop or `pushAndRemoveUntil`; add optional college/branch fields. **Risk: Low.** |
| 10 | **Low** | Stale `widget_test.dart` assertions (lines 203–215), stale demo creds card (`login_screen.dart:459`), `venv/` unpopulated, LF/CRLF warnings, `/career-chat` ignores `conversation_history` | Iterative UI/env changes without updating test/helper copy | Test #9 skips Step 3 check; students see misleading demo login box; new devs confuse `venv` vs system python | Update test & demo UI, document/sync `venv`, remove unused params. **Risk: Very Low.** |

---

## 19. Git & Backup Status

- **Current Branch:** `main` (up to date with `origin/main` at commit `8cc88fdce996cfaefeecb3a331121444f25e1fbb`, committed `2026-11-05 22:44:21 +0530`).
- **Uncommitted Modified Tracked Files (13 total):**
  - Logic/Config changes (6 files): `backend/careerpath/database.py`, `backend/careerpath/lib/core/app_config.dart`, `backend/careerpath/lib/core/auth_gate.dart`, `backend/careerpath/lib/screens/login_screen.dart`, `backend/careerpath/lib/services/api_service.dart`, `render.yaml`.
  - Flutter auto-generated line-ending/registrant diffs (7 files): `linux/flutter/generated_*`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_*`.
- **Untracked Files:** `backend/careerpath/.coverage`, `diagrams/`.
- **Secrets Audit (`.gitignore` & `git ls-files`):** `.env`, `secrets/`, `*.pem`, `*.key`, `users_db.json`, `*.bak`, `build/`, `venv/`, and `scratch/` are properly ignored. `git ls-files` contains only `.env.example` and client-side `android/app/google-services.json` (which contains public Firebase project/app identifiers, standard for Android apps). No server secrets or private keys are tracked.
- **Local vs Deployed Consistency:**
  - *Firebase Hosting (`careerpath-26fa0.web.app`):* Serves the `2026-11-19` release build containing the **uncommitted** local Dart fixes (`app_config.dart`, `auth_gate.dart`, `login_screen.dart`, `api_service.dart`).
  - *Render Backend (`careerpath-api-xf3m.onrender.com`):* Reflects committed `HEAD` (`8cc88fd`) — does **not** yet have the uncommitted deduplication fixes in `database.py` or `render.yaml`.
- **Backup Status & Recommended Procedure:** No automated cloud DB backup exists inside the repo (only legacy `users_db_pre_stage3.json.bak` locally). **Recommended:** Before making edits, create a clean branch (`git checkout -b chore/sync-nov19-fixes`), commit validated changes (excluding `.coverage` and `diagrams/` if unwanted), restore/dump Supabase via `pg_dump` or Supabase dashboard backups, and keep `.env` backed up securely outside Git.

---

## 20. Project Evaluation (Evidence-Based Scorecard)

| Criterion | Score (/10) | Evidence-Based Justification |
| :--- | :---: | :--- |
| **Functionality** | **7.5 / 10** | Complete end-to-end auth, verification, 3-step onboarding, dashboard, role explorer, target career, PDF skill extraction, and chatbot architecture exist, though Resume Manager UI is missing and live Supabase is down today. |
| **UI/UX** | **8.0 / 10** | Clean Material 3 theme, circular readiness indicators, cold-start progress feedback, responsive centered auth cards; docked for fixed-height `TabBarView` on Registration and missing resume management UI. |
| **Backend Quality** | **7.5 / 10** | Clean separation (`security.py`, `database.py`, `storage_service.py`, `recommendation_engine.py`), strict JWT verification, PDF/image hardening + rollback; docked for monolithic `main.py`, sync I/O inside `async def`, and unused fallback branches. |
| **Database Design** | **7.5 / 10** | Well-normalized 13-table PostgreSQL schema with cascade FKs, indexes, RLS policies, and private buckets; docked for unseeded resource tables and runtime disconnection between `ROLES_DB` and `job_roles`. |
| **Recommendation Engine** | **5.5 / 10** | Deterministic, bounded `[0, 100]`, fast, and cleanly tested on edge cases, **but** critically flawed by 0-role returns on `Cloud & DevOps`/`Cybersecurity`, 7/25 starter skills matching 0 roles, and simple weighted recall (not ML/Jaccard). |
| **Personalization** | **6.0 / 10** | Adapts skills, year (roadmap text), and target career persistence per UID; lacks proficiency weighting, progress state, or learning-style feedback. |
| **Security** | **8.0 / 10** | Mandatory Firebase email verification, JWT `iss`/`aud`/`exp` validation, UID data isolation, EXIF stripping, decompression-bomb protection, zero server secrets in client; needs rate limiting and `/parse-resume` size validation. |
| **Performance** | **6.5 / 10** | Option A TTL + UID caching, early Render warmup, and ~800ms warm API roundtrips are strong; penalized by Render Free 24–28s cold starts and sequential Supabase queries (`set_student_skills` loops 2 queries per skill!). |
| **Reliability** | **6.5 / 10** | Strong client-side retry-on-read / no-retry-on-write architecture and storage rollback; penalized by current Supabase DNS failure (`NXDOMAIN`) and `flutter build web` manifest workaround needed on Nov 19. |
| **Code Quality** | **7.0 / 10** | `flutter analyze` has 0 issues; Python modules are readable with docstrings; docked for dead files (`firestore_profile_service.dart`, `firebase_options_live.dart`), uncommitted drift, and stale comments/versions. |
| **Testing** | **7.0 / 10** | 54 backend tests (in isolated mode) + 17 Flutter tests cover critical security/isolation/engine paths; docked for `.env` breaking offline `pytest` (14 failures today) and silently skipped Step 3 assertion in `widget_test.dart`. |
| **Deployment** | **6.5 / 10** | Firebase Hosting + Render + Docker + SQL migrations are properly configured and live URLs load, but live DB is currently down (`NXDOMAIN`) and Git `HEAD` lags the live Firebase deployment. |
| **Innovation** | **6.5 / 10** | Good integration of O*NET labor data, PyMuPDF resume extraction, EXIF-sanitized storage, and cold-start UX, though "AI" chatbot and recommendations are deterministic rule templates rather than ML/LLM. |
| **Real-World Usefulness** | **7.5 / 10** | Immediately helpful to engineering students for discovering O*NET skill gaps and prioritizing in-demand tools once domain filtering and Supabase are healthy. |
| **Documentation** | **7.0 / 10** | Extensive `README.md` and `CareerPath_Final_Submission/` docs (10 docs), **but** multiple inaccuracies exist vs actual code (claims "4-step wizard", "Jaccard", "ML", "12 tables"). |
| **Scalability** | **6.0 / 10** | Stateless O*NET matching scales well in RAM for 901 roles; `_profile_cache` is single-worker, and `set_student_skills` executes $O(2N)$ sequential REST calls to Supabase. |
| **Project Review Readiness** | **5.5 / 10** *(today)* / **8.5 / 10** *(once DB restored)* | **Critical blocker right now:** live Supabase DNS is unreachable (`NXDOMAIN`). Once Supabase is restored and domain mapping for `Cloud & DevOps`/`Cybersecurity` is fixed, it is strongly review-ready. |

**Strongest Aspects:** Security/UID isolation & mandatory email verification architecture, PDF/EXIF upload hardening with rollback, deterministic bounded scoring engine design, and thoughtful Render cold-start UX.  
**Weakest Aspects:** Current live Supabase DNS outage, O*NET domain/skill vocabulary mismatch (0 matches for Cybersecurity/Cloud & DevOps), rule-based templates marketed as "AI/ML", and uncommitted local-vs-deployed drift.

---

## 21. Recommended Future Improvements
Full categorized roadmap with complexity, affected files, DB changes, effort, and risk is documented in [`CAREERPATH_IMPROVEMENT_PLAN.md`](CAREERPATH_IMPROVEMENT_PLAN.md).

---

## 22. Knowledge Transfer for Another AI Assistant
Self-contained assistant onboarding context is documented in [`CAREERPATH_AI_CONTEXT.md`](CAREERPATH_AI_CONTEXT.md). Information still needing owner clarification:
1. Status of Supabase project `mtudkdnmrmeonpdzhxwz.supabase.co` (whether paused for inactivity, deleted, or moved to a new project ref).
2. Whether `Cloud & DevOps` / `Cybersecurity` should map to curated O*NET SOC role lists or stay keyword-filtered.
3. Whether `FirestoreProfileService` should be deleted or completed in a future milestone.
4. Whether live Render service was deployed manually with local `database.py` changes or reflects Git `HEAD` (`8cc88fd`).
