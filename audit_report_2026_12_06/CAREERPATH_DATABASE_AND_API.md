# CareerPath — Complete Database Schema & API Contract Reference

**Audit Date:** 2026-12-06  
**Git Branch:** `main`  
**Latest Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb`  
**Primary SQL Migration:** `backend/careerpath/supabase/deploy_all_migrations.sql`

---

## 1. Database Architecture & Current Live Status

CareerPath uses **Supabase PostgreSQL** (via the official Python `supabase` SDK in `backend/careerpath/database.py`) and **Supabase Storage** (`backend/careerpath/storage_service.py`). All database access in production goes strictly through the FastAPI backend using `SUPABASE_SECRET_KEY` (service role); the Flutter client has **zero** direct Supabase credentials.

> **Critical Live Runtime Observation (Verified 2026-12-06):**
> Both local DNS lookup (`nslookup mtudkdnmrmeonpdzhxwz.supabase.co 8.8.8.8`) and the live Render health endpoint (`https://careerpath-api-xf3m.onrender.com/api/v1/database/health`) currently fail to resolve the Supabase host:
> `{"status": "error", "provider": "Supabase PostgreSQL", "live": false, "error": "[Errno -2] Name or service not known"}`
> Direct row counts of reference tables in live Supabase could **not** be queried during this audit due to this DNS/project unavailability (`NXDOMAIN`). Schema details below are verified directly from `supabase/deploy_all_migrations.sql`, `database.py`, `storage_service.py`, and `seed_database.py`.

---

## 2. Entity-Relationship Diagram

```mermaid
erDiagram
    student_profiles ||--o{ student_skills : "owns"
    student_profiles ||--o{ student_interests : "has"
    student_profiles ||--o{ student_career_selections : "selects"
    student_profiles ||--o{ student_files : "uploads"
    student_profiles }o--o| student_files : "profile_image_file_id"

    skills ||--o{ student_skills : "referenced by"
    skills ||--o{ job_role_skills : "required by"
    skills ||--o{ learning_resources : "linked to"
    skills ||--o{ certifications : "linked to"
    skills ||--o{ interview_questions : "tested by"

    career_domains ||--o{ student_interests : "chosen by"
    career_domains ||--o{ internships : "categorizes"

    job_roles ||--o{ job_role_skills : "requires"
    job_roles ||--o{ student_career_selections : "targeted by"
    job_roles ||--o{ interview_questions : "prepares for"

    student_profiles {
        text firebase_uid PK
        text full_name
        text email
        text college_name
        text branch
        text academic_year
        integer graduation_year
        boolean onboarding_completed
        uuid profile_image_file_id FK
        timestamptz created_at
        timestamptz updated_at
    }

    skills {
        serial skill_id PK
        text skill_name UK
        text skill_category
        text description
    }

    student_skills {
        text firebase_uid PK,FK
        integer skill_id PK,FK
        text confirmation_source
        timestamptz created_at
    }

    career_domains {
        serial domain_id PK
        text domain_name UK
        text description
    }

    student_interests {
        text firebase_uid PK,FK
        integer domain_id PK,FK
        timestamptz created_at
    }

    job_roles {
        serial role_id PK
        text onet_code UK
        text job_title
        text description
        text career_domain
        text education_requirements
        timestamptz created_at
    }

    job_role_skills {
        integer role_id PK,FK
        integer skill_id PK,FK
        numeric importance_weight
        text skill_type
    }

    student_career_selections {
        serial selection_id PK
        text firebase_uid FK
        integer selected_role_id FK
        timestamptz selected_at
    }

    student_files {
        uuid id PK
        text firebase_uid FK
        text bucket_name
        text storage_path UK
        text original_filename
        text content_type
        bigint file_size_bytes
        text file_category
        text upload_status
        timestamptz created_at
        timestamptz updated_at
    }

    learning_resources {
        serial resource_id PK
        text title
        text resource_type
        text platform
        text external_url
        integer skill_id FK
        text description
        timestamptz created_at
    }

    certifications {
        serial certification_id PK
        text certification_name
        text issuing_organization
        integer skill_id FK
        text external_url
        text description
        timestamptz created_at
    }

    internships {
        serial internship_id PK
        integer domain_id FK
        text role_title
        text source_platform
        text description
        boolean is_active
        timestamptz created_at
    }

    interview_questions {
        serial question_id PK
        integer role_id FK
        integer skill_id FK
        text question_text
        text topic
        text difficulty_level
        timestamptz created_at
    }
```

---

## 3. Complete PostgreSQL Table Specifications (13 Tables)

### 3.1 `student_profiles`
- **Purpose:** Core student entity mapped 1:1 to verified Firebase Auth `uid`.
- **Columns:**
  - `firebase_uid` (`TEXT`, **PK**)
  - `full_name` (`TEXT`, `NOT NULL`)
  - `email` (`TEXT`, `NOT NULL`)
  - `college_name` (`TEXT`, `DEFAULT ''`)
  - `branch` (`TEXT`, `DEFAULT ''`)
  - `academic_year` (`TEXT`, `DEFAULT '1'`)
  - `graduation_year` (`INTEGER`, nullable)
  - `onboarding_completed` (`BOOLEAN`, `NOT NULL DEFAULT FALSE`)
  - `profile_image_file_id` (`UUID`, nullable, **FK** -> `student_files(id) ON DELETE SET NULL`, added in Stage 4 migration)
  - `created_at` (`TIMESTAMPTZ`, `NOT NULL DEFAULT NOW()`)
  - `updated_at` (`TIMESTAMPTZ`, `NOT NULL DEFAULT NOW()`)
- **Indexes:** `idx_student_profiles_email` on `(email)`.
- **RLS & Grants:** `ENABLE ROW LEVEL SECURITY`; `REVOKE ALL FROM anon, authenticated`.

### 3.2 `skills`
- **Purpose:** Normalized catalog of technical/workplace skills.
- **Columns:** `skill_id` (`SERIAL` **PK**), `skill_name` (`TEXT UNIQUE NOT NULL`), `skill_category` (`TEXT DEFAULT 'Technical'`), `description` (`TEXT`).
- **Indexes:** `idx_skills_name` on `(skill_name)`.
- **RLS & Grants:** RLS enabled; `GRANT SELECT TO anon, authenticated`; public read policy.

### 3.3 `student_skills`
- **Purpose:** Many-to-many junction linking students to confirmed skills.
- **Columns:** `firebase_uid` (`TEXT NOT NULL` **FK** -> `student_profiles(firebase_uid) ON DELETE CASCADE`), `skill_id` (`INTEGER NOT NULL` **FK** -> `skills(skill_id) ON DELETE CASCADE`), `confirmation_source` (`TEXT NOT NULL DEFAULT 'manual'`), `created_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`).
- **PK:** `(firebase_uid, skill_id)`.
- **Indexes:** `idx_student_skills_uid`, `idx_student_skills_skill`.
- **RLS:** Enabled; `REVOKE ALL FROM anon, authenticated`.

### 3.4 `career_domains`
- **Purpose:** Master catalog of career domains/tracks.
- **Columns:** `domain_id` (`SERIAL` **PK**), `domain_name` (`TEXT UNIQUE NOT NULL`), `description` (`TEXT`).
- **Indexes:** `idx_career_domains_name`.
- **RLS:** Public `SELECT` policy for `anon, authenticated`.

### 3.5 `student_interests`
- **Purpose:** Many-to-many junction linking students to career domain interests.
- **Columns:** `firebase_uid` (`TEXT NOT NULL` **FK** -> `student_profiles(firebase_uid) ON DELETE CASCADE`), `domain_id` (`INTEGER NOT NULL` **FK** -> `career_domains(domain_id) ON DELETE CASCADE`), `created_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`).
- **PK:** `(firebase_uid, domain_id)`.
- **Indexes:** `idx_student_interests_uid`.
- **RLS:** Enabled; `REVOKE ALL FROM anon, authenticated`.

### 3.6 `job_roles`
- **Purpose:** Relational copy of O*NET career roles catalog (901 roles in `master_roles.json`).
- **Columns:** `role_id` (`SERIAL` **PK**), `onet_code` (`TEXT UNIQUE NOT NULL`), `job_title` (`TEXT NOT NULL`), `description` (`TEXT`), `career_domain` (`TEXT`), `education_requirements` (`TEXT`), `created_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`).
- **Indexes:** `idx_job_roles_onet`, `idx_job_roles_title`, `idx_job_roles_domain`.
- **RLS:** Public `SELECT` policy for `anon, authenticated`.
- **Data Integrity Note:** Backend runtime endpoints (`/api/v1/recommendations`, `/api/v1/job-roles`) read from in-memory `ROLES_DB` loaded from `master_roles.json` (assigning `role_id = idx + 1`), NOT from the PostgreSQL `job_roles` table! However, `student_career_selections.selected_role_id` has a **foreign key constraint** referencing `job_roles(role_id)`, and `database.get_student_selected_career()` executes `.select("*, job_roles(*)")`. If `seed_database.py` assigns different `role_id` values or if `job_roles` is unseeded, `PUT /api/v1/profile/selected-career` will fail with a foreign key violation!

### 3.7 `job_role_skills`
- **Purpose:** Role-to-skill requirements & weights.
- **Columns:** `role_id` (`INTEGER NOT NULL` **FK** -> `job_roles(role_id) ON DELETE CASCADE`), `skill_id` (`INTEGER NOT NULL` **FK** -> `skills(skill_id) ON DELETE CASCADE`), `importance_weight` (`NUMERIC(4,2) DEFAULT 1.00`), `skill_type` (`TEXT DEFAULT 'technical'`).
- **PK:** `(role_id, skill_id)`.
- **Indexes:** `idx_job_role_skills_role`, `idx_job_role_skills_skill`.
- **Note:** `seed_database.py` seeds `1.25` for `in_demand` skills, whereas `recommendation_engine.py` uses `1.5` in memory.

### 3.8 `student_career_selections`
- **Purpose:** Persists target careers selected by students.
- **Columns:** `selection_id` (`SERIAL` **PK**), `firebase_uid` (`TEXT NOT NULL` **FK** -> `student_profiles(firebase_uid) ON DELETE CASCADE`), `selected_role_id` (`INTEGER NOT NULL` **FK** -> `job_roles(role_id) ON DELETE CASCADE`), `selected_at` (`TIMESTAMPTZ NOT NULL DEFAULT NOW()`).
- **Indexes:** `idx_student_selections_uid`.
- **Integrity Note:** `database.set_student_selected_career()` does `INSERT` rather than `UPSERT`, creating append-only rows; `get_student_selected_career()` reads the latest row ordered by `selected_at DESC LIMIT 1`.

### 3.9 `student_files`
- **Purpose:** Metadata for private resumes and profile images stored in Supabase Storage.
- **Columns:** `id` (`UUID` **PK**, `DEFAULT gen_random_uuid()`), `firebase_uid` (`TEXT NOT NULL` **FK** -> `student_profiles(firebase_uid) ON DELETE CASCADE`), `bucket_name` (`TEXT NOT NULL`), `storage_path` (`TEXT NOT NULL UNIQUE`), `original_filename` (`TEXT NOT NULL`), `content_type` (`TEXT NOT NULL`), `file_size_bytes` (`BIGINT NOT NULL`), `file_category` (`TEXT NOT NULL CHECK IN ('resume', 'profile_image')`), `upload_status` (`TEXT NOT NULL DEFAULT 'completed' CHECK IN ('pending', 'completed', 'failed')`), `created_at` (`TIMESTAMPTZ`), `updated_at` (`TIMESTAMPTZ`).
- **Indexes:** `idx_student_files_uid`, `idx_student_files_category`, `idx_student_files_storage_path`.
- **RLS:** Enabled; `REVOKE ALL FROM anon, authenticated`.

### 3.10 `learning_resources`
- **Purpose:** Curated external learning courses.
- **Columns:** `resource_id` (`SERIAL` **PK**), `title` (`TEXT NOT NULL`), `resource_type` (`TEXT DEFAULT 'course'`), `platform` (`TEXT`), `external_url` (`TEXT`), `skill_id` (`INTEGER` **FK** -> `skills(skill_id) ON DELETE SET NULL`), `description` (`TEXT`), `created_at` (`TIMESTAMPTZ`).
- **Seeding Note:** Not populated by `seed_database.py`. When empty/unreachable, `database.get_learning_resources_for_role()` ignores `role_id` and `domain` and returns 3 hardcoded courses (DSA, Python for Everybody, Full Stack Open).

### 3.11 `certifications`
- **Purpose:** Professional certification catalog.
- **Columns:** `certification_id` (`SERIAL` **PK**), `certification_name` (`TEXT NOT NULL`), `issuing_organization` (`TEXT`), `skill_id` (`INTEGER` **FK** -> `skills(skill_id) ON DELETE SET NULL`), `external_url` (`TEXT`), `description` (`TEXT`), `created_at` (`TIMESTAMPTZ`).
- **Seeding Note:** Not populated by `seed_database.py`. Falls back to 3 hardcoded entries (AWS Cloud Practitioner, CompTIA Security+, Autodesk AutoCAD).

### 3.12 `internships`
- **Purpose:** Internship streams/openings.
- **Columns:** `internship_id` (`SERIAL` **PK**), `domain_id` (`INTEGER` **FK** -> `career_domains(domain_id) ON DELETE SET NULL`), `role_title` (`TEXT NOT NULL`), `source_platform` (`TEXT`), `description` (`TEXT`), `is_active` (`BOOLEAN DEFAULT TRUE`), `created_at` (`TIMESTAMPTZ`).
- **Seeding Note:** Not populated by `seed_database.py`. Notice `application_url` column does **not** exist in SQL table, though fallback dictionaries in `database.py` include `"application_url"` pointing to LinkedIn Jobs and Wellfound search queries.

### 3.13 `interview_questions`
- **Purpose:** Role-specific interview preparation questions.
- **Columns:** `question_id` (`SERIAL` **PK**), `role_id` (`INTEGER` **FK** -> `job_roles(role_id) ON DELETE CASCADE`), `skill_id` (`INTEGER` **FK** -> `skills(skill_id) ON DELETE SET NULL`), `question_text` (`TEXT NOT NULL`), `topic` (`TEXT`), `difficulty_level` (`TEXT DEFAULT 'Medium'`), `created_at` (`TIMESTAMPTZ`).
- **Seeding Note:** Not populated by `seed_database.py`. Falls back to 3 generic questions.

---

## 4. Supabase Storage Buckets

Defined in `supabase/migrations/20261029000001_stage4_storage_schema.sql`:
1. **`resumes`**: `public = false`, `file_size_limit = 5242880` (5 MB), `allowed_mime_types = ['application/pdf']`. Path pattern: `{firebase_uid}/{uuid4}.pdf`.
2. **`profile-images`**: `public = false`, `file_size_limit = 2097152` (2 MB), `allowed_mime_types = ['image/png', 'image/jpeg']`. Path pattern: `{firebase_uid}/{uuid4}.{jpg|png}`.
3. **Storage RLS:** `Deny anon access to resumes` and `Deny anon access to profile images` (`FOR ALL TO anon USING (false)`). Backend issues 60-second signed URLs.

---

## 5. Complete FastAPI Endpoint Reference (23 Endpoints)

All endpoints are defined in `backend/careerpath/main.py`. Protected routes use `Depends(get_current_verified_user)` from `security.py` (enforcing Firebase JWT validation + `email_verified` when `REQUIRE_EMAIL_VERIFICATION=true`).

| Method | Endpoint | Purpose | Auth | Params / Body | Response Structure | Test Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/` | API metadata, DB health summary, indexed counts | Public | None | `{app, version, status, auth_provider, database_provider, database_connected, storage_buckets, roles_indexed, skills_indexed}` | Verified (pytest + live Render) |
| `GET` | `/api/v1/database/health` | Non-destructive DB ping | Public | None | `{status, provider, endpoint?, live, error}` | Verified (pytest + live Render error on Dec 6) |
| `POST` | `/register` | Retired legacy password register | Public | Ignored | HTTP `410 Gone` `{detail}` | Verified (pytest) |
| `POST` | `/login` | Retired legacy password login | Public | Ignored | HTTP `410 Gone` `{detail}` | Verified (pytest) |
| `POST` | `/update-profile` | Legacy profile update (writes `users_db.json` + mirrors Supabase) | Verified Bearer | `ProfileUpdateRequest`: `{email, academic_year?, interest_domain?, skills?}` | `{status, message, user}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/profile` | Fetch authenticated student profile | Verified Bearer | None | Profile JSON or `404` | Verified in pytest (in-memory); fails offline/NXDOMAIN |
| `PUT` | `/api/v1/profile` | Upsert student profile, skills & interests | Verified Bearer | `ProfileUpdateV1Request`: `{full_name?, college_name?, branch?, academic_year?, graduation_year?, onboarding_completed?, student_skills?, interests?}` | `{status, message, profile}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/profile/skills` | Fetch student's confirmed skills | Verified Bearer | None | `{firebase_uid, skills: [...]}` | Verified in pytest (in-memory) |
| `PUT` | `/api/v1/profile/skills` | Replace student's skills | Verified Bearer | `SkillsUpdateV1Request`: `{skills, confirmation_source?}` | `{status, skills}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/profile/interests` | Fetch student's career interests | Verified Bearer | None | `{firebase_uid, interests: [...]}` | Verified in pytest (in-memory) |
| `PUT` | `/api/v1/profile/interests` | Replace student's career interests | Verified Bearer | `InterestsUpdateV1Request`: `{interests}` | `{status, interests}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/profile/onboarding-status` | Check profile existence & onboarding flag | Verified Bearer | None | `{exists, onboarding_completed, profile}` | Only 401 tested in pytest |
| `POST` | `/parse-resume` | Stateless PDF skill extraction | Verified Bearer | Multipart `file` (PDF) | `{extracted_skills: [...<=25]}` | Verified (pytest) |
| `POST` | `/api/v1/resumes` | Upload PDF to private storage + save metadata + extract skills | Verified Bearer | Multipart `file` (PDF <=5MB, <=15 pages) | `{status, message, resume_id, filename, file_size_bytes, extracted_skills, suggested_skills}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/resumes` | List student's uploaded resumes | Verified Bearer | None | `{firebase_uid, resumes: [{id, filename, file_size_bytes, content_type, created_at}]}` | Implemented, no UI & no direct pytest assertion |
| `GET` | `/api/v1/resumes/{resume_id}/download` | Generate 60s signed URL after UID ownership check | Verified Bearer | Path `resume_id` | `{resume_id, download_url, filename, expires_in}` | Verified in pytest (in-memory) |
| `DELETE` | `/api/v1/resumes/{resume_id}` | Delete resume from Storage + metadata | Verified Bearer | Path `resume_id` | `{status, message}` | Verified in pytest (in-memory) |
| `POST` | `/api/v1/profile-image` | Validate, strip EXIF, re-encode & upload PNG/JPG (<=2MB) | Verified Bearer | Multipart `file` | `{status, message, file_id, filename, file_size_bytes}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/profile-image` | Get 60s signed URL for active profile photo | Verified Bearer | None | `{file_id, image_url, expires_in}` or `404` | Verified in pytest (in-memory) |
| `DELETE` | `/api/v1/profile-image` | Delete active profile photo & clear pointer | Verified Bearer | None | `{status, message}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/recommendations` | Rank O*NET roles using stored profile + return target selection | Verified Bearer | Query: `domain?`, `search?`, `limit=30`, `offset=0` | `{firebase_uid, total_roles, total_matching, limit, offset, selected_career, student_skills_count, roles}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/job-roles` | Browse master O*NET role catalog | **Public** | Query: `domain?`, `search?`, `limit=50`, `offset=0` | `{total_roles, total_matching, limit, offset, roles}` | Verified (pytest + live Render) |
| `GET` | `/api/v1/job-roles/{role_id}` | Retrieve full role catalog metadata | **Public** | Path `role_id` (int ID or O*NET code) | `{role_id, onet_code, title, description, domain, typical_education, technical_skills, in_demand_skills, essential_skills}` | Verified (pytest) |
| `GET` | `/api/v1/job-roles/{role_id}/skills` | Student vs role skill-gap breakdown | Verified Bearer | Path `role_id` | `{firebase_uid, role_id, onet_code, title, match_score, matched_skills, missing_skills, foundational_skills, recommended_next_skills, in_demand_skills, explanation}` | Implemented, not directly tested in `test_backend.py`, unused by Flutter UI |
| `GET` | `/api/v1/job-roles/{role_id}/resources` | Courses & certifications (DB or fallback) | **Public** | Path `role_id` | `{role_id, onet_code, title, learning_resources, certifications}` | Verified (pytest + live Render) |
| `GET` | `/api/v1/job-roles/{role_id}/internships` | Internship search streams (DB or fallback) | **Public** | Path `role_id` | `{role_id, onet_code, title, internships}` | Verified (pytest + live Render) |
| `GET` | `/api/v1/job-roles/{role_id}/interview-questions` | Interview preparation questions (DB or fallback) | **Public** | Path `role_id` | `{role_id, onet_code, title, interview_questions}` | Verified (pytest + live Render) |
| `PUT` | `/api/v1/profile/selected-career` | Save student's Target Career selection | Verified Bearer | `CareerSelectionRequest`: `{role_id?, onet_code?}` | `{status, message, selected_career}` | Verified in pytest (in-memory) |
| `GET` | `/api/v1/profile/selected-career` | Retrieve student's saved Target Career | Verified Bearer | None | `{firebase_uid, selected_career}` | Verified in pytest (in-memory) |
| `POST` | `/recommend-roles` | Stateless role ranking from payload (legacy/fallback) | Verified Bearer | `StudentProfileRequest`: `{name, academic_year, interest_domain, student_skills}` | `{roles: [...]}` | Verified (pytest) |
| `POST` | `/career-chat` | Rule-based career advisor chat | Verified Bearer | `CareerChatRequest`: `{message, academic_year, interest_domain, student_skills, conversation_history?}` | `{reply, suggested_roles, quick_replies, student_profile}` | Verified (pytest) |

*(Exact count: **31 HTTP route handlers** across 25 distinct URL paths in `main.py`, of which 21 routes are protected by `get_current_verified_user`, 2 are retired `410 Gone`, and 8 are public GET endpoints.)*
