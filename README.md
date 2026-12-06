# CareerPath — AI-Powered Student Career Roadmap & Intelligence Platform

[![Flutter](https://img.shields.io/badge/Flutter-3.47.8-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.110+-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Firebase](https://img.shields.io/badge/Firebase-Authentication-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%26%20Storage-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![O*NET Data](https://img.shields.io/badge/Dataset-O*NET%2028.0-blue)](https://www.onetcenter.org/)
[![Tests](https://img.shields.io/badge/Tests-81%20Passed-brightgreen)](https://github.com)

**CareerPath** is an end-to-end intelligent career guidance platform designed for undergraduate students. It bridges the critical transition between academic studies and industry employment by providing objective, data-driven career recommendations, automated skill-gap analysis, interactive career roadmaps, AI advisory chat, and private resume management.

---

## 1. Overview & Objectives

Many university students struggle to identify suitable career paths, assess how their current coursework matches real-world industry demands, or bridge actionable skill gaps. CareerPath solves this problem by integrating standardized labor-market intelligence from the U.S. Department of Labor's **O\*NET 28.0 database** with modern machine-learning recommendation techniques.

### Core Objectives:
- **Objective Matching:** Replace guesswork with algorithmic similarity matching between student profiles and 900+ standardized career occupations.
- **Actionable Gap Analysis:** Automatically determine which essential and technical skills a student possesses versus what their target occupation requires.
- **Dynamic Guidance:** Generate structured 4-year academic roadmaps, relevant online courses, and internship recommendations tailored to the student's academic year.
- **Secure & Private:** Enforce enterprise-grade authentication, row-level student data isolation, and private cloud storage for resumes and academic documents.

---

## 2. Key Features

- **Multi-Factor Authentication:** Seamless Google Sign-In with pre-verified email claims, alongside traditional Firebase email/password registration and mandatory email verification.
- **3-Step Onboarding Wizard:**
  - Step 1: Full name, optional college/branch details, and academic level (Years 1–4).
  - Step 2: Primary interest track selection (`Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, `Electronics`, `Enterprising`).
  - Step 3: Interactive skill inventory tagged from O*NET competencies, custom skill entry, boundary-safe resume text scan, and private PDF resume manager.
- **Personalized Recommendation Engine:** Real-time ranked career matches with deterministic, bounded weighted skill recall scores and curated O*NET domain filtering (with labeled general catalog fallback when needed).
- **Skill Gap & Readiness Analysis:**
  - Visual circular progress indicator of student readiness.
  - Breakdown of matched skills (green) and missing required competencies (orange/red).
- **Target Career Persistence:** Select and save a target career to synchronize personalized learning roadmaps, recommended certifications, and internship targets across sessions.
- **Interactive AI Career Chatbot:** Real-time bottom-sheet career counseling drawer powered by the FastAPI intelligence backend.
- **Private Resume Management:** PDF resume upload, parsing via PyMuPDF, metadata extraction, and time-limited signed download URLs via Supabase Private Storage.

---

## 3. System Architecture

```mermaid
flowchart TD
    subgraph Client["Client Layer (Cross-Platform)"]
        FlutterWeb["Flutter Web<br/>(Firebase Hosting)"]
        FlutterAndroid["Flutter Android<br/>(Mobile Devices)"]
    end

    subgraph Gateway["Security & Ingress"]
        Firebase["Firebase Auth<br/>(Google Sign-In & ID Tokens)"]
        CORS["FastAPI Security & CORS<br/>(Token Validation)"]
    end

    subgraph Backend["FastAPI Backend (Python 3.12)"]
        API["Core API Routes<br/>(29 Active Endpoints, 21 Protected)"]
        RecEngine["O*NET Recommendation Engine<br/>(901 Occupations, 437 Skills)"]
        StorageSvc["Storage Service<br/>(PyMuPDF Resume Parser)"]
    end

    subgraph Data["Cloud Data Layer (Supabase)"]
        Postgres[("Supabase PostgreSQL<br/>Row-Level UID Isolation")]
        PrivateStorage[("Private Storage Buckets<br/>Resumes & Profile Photos")]
    end

    Client -->|"Bearer ID Token"| Firebase
    Client -->|"HTTPS REST API"| CORS
    CORS --> API
    API --> RecEngine
    API --> StorageSvc
    API -->|"Authenticated Queries"| Postgres
    StorageSvc -->|"Signed URLs / Uploads"| PrivateStorage
```

---

## 4. Technology Stack

| Layer | Technology | Details |
| :--- | :--- | :--- |
| **Frontend** | Flutter 3.47.8 / Dart 3.13.7 | Material 3 Design, Responsive Layouts, CanvasKit Web & Android |
| **Backend API** | Python 3.12 / FastAPI 0.110+ | Asynchronous REST endpoints, Pydantic v2 data contracts, Uvicorn |
| **Authentication** | Firebase Authentication | Google OAuth 2.0 federated sign-in, Firebase Bearer ID tokens |
| **Database** | Supabase (PostgreSQL 15) | Relational student profiles, skill mappings, career selections |
| **Cloud Storage** | Supabase Storage | Private object storage, time-limited presigned URLs |
| **Resume Processing**| PyMuPDF (`fitz`) 1.23+ | Server-side PDF text extraction and security validation |
| **Dataset Engine** | O\*NET 28.0 Database | 901 occupations, 437 standardized technical skills, RIASEC interest models |
| **Deployment** | Firebase Hosting & Render / Cloud Run | Scalable cloud delivery, HTTPS enforcement, CORS isolation |

---

## 5. Security & Student Data Isolation

- **Zero-Bypass Release Mode:** In production builds (`kReleaseMode == true`), email verification is strictly mandatory. Development testing bypasses are eliminated at compile time via Dart tree-shaking.
- **Route-Level Token Verification:** Protected student endpoints enforce `get_current_verified_user` (21 routes) and Firebase ID token verification. Unverified accounts are rejected with `HTTP 403 Forbidden` when enforcement is active.
- **Foreign Key Isolation:** Supabase PostgreSQL records are bound to the student's unique Firebase UID (`firebase_uid`). It is architecturally impossible for a student to view or modify another student's profile.
- **Private Storage Isolation:** Uploaded resumes are segregated by UID paths (`resumes/{firebase_uid}/{file_id}.pdf`). Access is strictly mediated via backend-generated, time-limited presigned URLs.

---

## 6. Local Setup & Installation

### Prerequisites
- **Flutter SDK:** 3.24.0 or newer ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Python:** 3.11 or 3.12 ([Install Python](https://www.python.org/downloads/))
- **Firebase Account:** Free Spark plan ([Firebase Console](https://console.firebase.google.com/))
- **Supabase Account:** Free tier ([Supabase Console](https://supabase.com/))

### 1. Clone Repository
```bash
git clone https://github.com/ambatichaitu/careerpath.git
cd careerpath/backend/careerpath
```

### 2. Backend Setup
1. Create and activate a Python virtual environment:
   ```bash
   python -m venv venv
   # Windows:
   .\venv\Scripts\activate
   # macOS/Linux:
   source venv/bin/activate
   ```
2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
3. Configure environment variables:
   Copy `.env.example` to `.env` and fill in your keys:
   ```bash
   cp .env.example .env
   ```
   ```ini
   ENVIRONMENT=development
   PORT=8000
   FIREBASE_PROJECT_ID=your-firebase-project-id
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_SECRET_KEY=your-supabase-service-role-key
   ALLOWED_ORIGINS=http://localhost:8000,http://127.0.0.1:8000,https://your-firebase-app.web.app
   ```
4. Initialize the database schema:
   Execute the migration SQL file in your Supabase SQL Editor:
   [`supabase/deploy_all_migrations.sql`](supabase/deploy_all_migrations.sql)
5. Start the FastAPI server:
   ```bash
   python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload
   ```
   Verify at `http://127.0.0.1:8000/`.

### 3. Frontend Setup (Flutter)
1. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```
2. Configure Firebase:
   Run the FlutterFire CLI to generate your `firebase_options.dart`:
   ```bash
   flutterfire configure
   ```
3. Run on Chrome (Web):
   ```bash
   flutter run -d chrome
   ```
4. Run on Android:
   ```bash
   flutter run -d <device-id>
   ```

---

## 7. Recommendation Engine Details

The recommendation engine maps student skills and academic interests against 901 occupations indexed from O\*NET:

1. **Curated Domain & RIASEC Filtering:** Maps student tracks (`Software`, `Data`, `Cloud & DevOps`, `Cybersecurity`, `Mechanical`, `Civil`, `Electronics`) to verified O*NET SOC codes (plus RIASEC category matching and labeled general catalog fallback).
2. **Weighted Technical Skill Recall:** Assigns `1.5x` weight to in-demand skills and `1.0x` to remaining required technical skills, computing bounded percentage overlap after alias normalization and compound token splitting (`HTML/CSS` -> `HTML`, `CSS`).
3. **Academic-Year & Gap Guidance:** Combines prioritized skill gaps with year-specific milestone templates and transparently marks Coursera/LinkedIn external search links.
4. **Skill-Gap Identification:** Classifies competencies into:
   - **Matched Skills:** Present in student profile.
   - **Missing Core Skills:** Required technical competencies needed for mastery (ordered with in-demand skills first).

---

## 8. Testing & Quality Assurance

The codebase includes an automated verification suite of **81 passing tests** (`59` backend + `22` Flutter):

```bash
# Run Flutter Widget & Unit Tests (22 tests)
flutter test

# Run Flutter Static Analysis
flutter analyze

# Run Backend Pytest Suite (59 tests, isolated mock store via conftest.py)
python -m pytest test_backend.py -v
```

### Test Coverage Highlights:
- Firebase Bearer token validation and 401 rejection on unauthenticated endpoints.
- Email verification enforcement (403 Forbidden on unverified accounts in production mode).
- Supabase student profile CRUD and foreign-key isolation.
- O\*NET recommendation scoring accuracy and edge case handling.
- Resume upload, magic-number PDF validation, and MIME-type safety checks.

---

## 9. Known Limitations & Future Improvements

- **Cold Starts on Free Tiers:** Free serverless hosting tiers (e.g. Render Free) sleep after 15 minutes of inactivity, resulting in a ~30s wake-up delay on the first request.
- **Future Enhancements:**
  - AI-driven automated resume bullet-point suggestions using Google Gemini Live API.
  - Real-time job board integration (LinkedIn / Indeed API) matching live openings to the student's target roadmap.
  - Multi-tenant university administration dashboard for academic advisors.

---

## 10. Dataset Attribution & Licensing

- **O\*NET Database:** This project incorporates occupational and skill data from the **O\*NET 28.0 Database** by the U.S. Department of Labor, Employment and Training Administration (USDOL/ETA). Used under the [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/) license.
- **Source Code License:** Open source under the terms of the MIT License (see `LICENSE` file).
