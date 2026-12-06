# CareerPath — Key Source Code & Algorithm Reference

**Audit Date:** 2026-12-06  
**Git Branch:** `main`  
**Latest Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb`

All excerpts below are taken directly from inspected project source files. No secrets, keys, or personal student data are included.

---

## 1. Backend Entry & Dataset Loading (`backend/careerpath/main.py`)

```python
# Lines 36-48: FastAPI app & DB fail-safe handler
app = FastAPI(
    title="CareerPath Recommendation & Guidance API",
    description="Backend API providing Firebase-authenticated access to O*NET role matching, resume parsing, and interactive AI career advising.",
    version="2.4.0"
)

@app.exception_handler(DatabaseUnavailableError)
async def database_unavailable_handler(request, exc):
    return JSONResponse(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        content={"detail": str(exc)}
    )
```

```python
# Lines 90-109: In-memory O*NET catalog load & role lookup
if os.path.exists(ROLES_FILE):
    with open(ROLES_FILE, "r", encoding="utf-8") as f:
        ROLES_DB = json.load(f)
    for idx, r in enumerate(ROLES_DB):
        r["role_id"] = idx + 1
```

---

## 2. Recommendation & Skill-Gap Engine (`backend/careerpath/recommendation_engine.py`)

### 2.1 Skill Normalization & Boundary Matching (Lines 10–71)

```python
SKILL_ALIASES: Dict[str, str] = {
    "python3": "python", "py": "python", "js": "javascript", "ts": "typescript",
    "node": "node.js", "nodejs": "node.js", "reactjs": "react", "react.js": "react",
    "postgres": "postgresql", "pgsql": "postgresql", "cplusplus": "c++", "cpp": "c++",
    "c#": "c sharp", "csharp": "c sharp", "k8s": "kubernetes", "golang": "go",
    "autocad": "autocad", "auto cad": "autocad", "solidworks": "solidworks",
    "solid works": "solidworks", "aws": "amazon web services", "gcp": "google cloud platform",
}

def normalize_skill(name: str) -> str:
    if not name:
        return ""
    clean = name.strip().lower()
    clean = re.sub(r"\s+", " ", clean)
    return SKILL_ALIASES.get(clean, clean)

def is_skill_match(student_skill: str, role_skill: str) -> bool:
    s_norm = normalize_skill(student_skill)
    r_norm = normalize_skill(role_skill)
    if not s_norm or not r_norm:
        return False
    if s_norm == r_norm:
        return True
    if len(s_norm) <= 1:
        return False
    pattern = r"(?<![a-z0-9])" + re.escape(s_norm) + r"(?![a-z0-9])"
    return bool(re.search(pattern, r_norm))
```

### 2.2 Weighted Skill Scoring & Year-Aware Roadmap (Lines 72–174, 253–315)

```python
# Inside RecommendationEngine.match_role (lines 149-170):
in_demand_norms = {normalize_skill(s) for s in in_demand_skills if s}

for r_skill in req_skills:
    if not r_skill:
        continue
    r_norm = normalize_skill(r_skill)
    weight = 1.5 if r_norm in in_demand_norms else 1.0
    total_weight += weight

    is_matched = any(is_skill_match(st_skill, r_skill) for st_skill in unique_student_skills)
    if is_matched:
        matched_skills.append(r_skill)
        matched_weight += weight
    else:
        missing_skills.append(r_skill)

if total_weight > 0.0:
    raw_score = (matched_weight / total_weight) * 100.0
    readiness_score = int(round(min(100.0, max(0.0, raw_score))))
else:
    readiness_score = 0
```

```python
# Inside RecommendationEngine.rank_roles (lines 277-315):
if interest_clean and interest_clean != "all":
    domain_match = (
        interest_clean in role_interest.lower()
        or interest_clean in role_title.lower()
        or interest_clean in role_desc.lower()
    )
    if not domain_match:
        continue
# ...
evaluated.sort(
    key=lambda r: (-r["readiness_score"], -len(r["matched_skills"]), r["title"])
)
return evaluated[offset:offset + limit], len(evaluated)
```

---

## 3. Firebase JWT Verification & Email Enforcement (`backend/careerpath/security.py`)

```python
# Lines 17-29: Mandatory email verification policy (default True)
def is_email_verification_enforced() -> bool:
    override = os.getenv("REQUIRE_EMAIL_VERIFICATION", "").lower()
    if override in ("false", "0"):
        return False
    if override in ("true", "1"):
        return True
    return True
```

```python
# Lines 66-179: Dual-path token verification (Admin SDK + Google OAuth cert fallback)
async def get_current_user(authorization: Optional[str] = Header(None)) -> AuthenticatedUser:
    # Parses Bearer <token> -> auth.verify_id_token(token)
    # On DefaultCredentialsError fallback -> google_id_token.verify_firebase_token(..., audience=project_id)
    # Validates iss == f"https://securetoken.google.com/{project_id}", aud == project_id, sub/user_id present

async def get_current_verified_user(
    user: AuthenticatedUser = Depends(get_current_user)
) -> AuthenticatedUser:
    if is_email_verification_enforced() and not user.email_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Email address not verified. Please verify your email before accessing student endpoints.",
        )
    return user
```

---

## 4. Resume Parsing & Storage Validation (`main.py` & `storage_service.py`)

```python
# backend/careerpath/main.py lines 417-426 (Resume upload skill extraction):
doc = fitz.open(stream=pdf_bytes, filetype="pdf")
full_text = " ".join([page.get_text("text") for page in doc]).lower()
doc.close()
extracted = [skill for skill in SKILLS_DICT if skill.lower() in full_text]
```

```python
# backend/careerpath/storage_service.py lines 30-36:
RESUMES_BUCKET = "resumes"
PROFILE_IMAGES_BUCKET = "profile-images"
MAX_RESUME_SIZE = 5 * 1024 * 1024        # 5 MB
MAX_PROFILE_IMAGE_SIZE = 2 * 1024 * 1024 # 2 MB
MAX_PDF_PAGES = 15
MAX_IMAGE_DIMENSION = 4096
Image.MAX_IMAGE_PIXELS = 16_000_000      # Decompression bomb guard
```

- `validate_pdf_content()` checks: non-empty, <= 5 MB, `%PDF-` signature in first 1024 bytes, `.pdf` extension, non-encrypted, page count 1..15.
- `validate_and_sanitize_image()` checks: non-empty, <= 2 MB, `.png`/`.jpg`/`.jpeg` extension, PIL format `PNG`/`JPEG`, max `4096x4096`, and re-encodes to strip EXIF payloads.
- `StorageService.save_student_resume()` uploads to `{firebase_uid}/{uuid4}.pdf` and rolls back the storage object if PostgreSQL metadata insert fails.

---

## 5. Flutter Auth Gate, Cold-Start UX & API Resilience

### 5.1 AuthGate (`backend/careerpath/lib/core/auth_gate.dart`)
- Listens to `AuthService.authStateChanges`.
- Unauthenticated -> `LoginScreen`.
- `!activeUser.emailVerified && AuthConfig.isEmailVerificationRequired` -> `EmailVerificationScreen`.
- Authenticated & verified -> `_StudentSessionLoader(key: ValueKey(activeUser.uid))`:
  - Fetches `ApiService.getProfile()`.
  - If null or `!profile.onboardingCompleted` -> `OnboardingWizardScreen`.
  - Otherwise fetches `ApiService.recommendRoles(profile)` -> `DashboardScreen`.
  - Starts a 1-second periodic `_coldStartTimer`; after `_secondsElapsed >= 4`, updates loading copy to inform the student the Render server is waking up (`20-30s`).

### 5.2 Dynamic URL Resolution (`backend/careerpath/lib/core/app_config.dart`)
- Production Web (`kReleaseMode && kIsWeb`): immediately resolves `https://careerpath-api-xf3m.onrender.com`.
- Debug / Mobile: sequentially probes `http://127.0.0.1:8000/`, `http://192.168.1.5:8000/`, and `http://10.0.2.2:8000/` with a `650ms` timeout each; on Web debug fallback uses `defaultProductionUrl`.

### 5.3 Bounded Retries & Duplicate-Write Prevention (`backend/careerpath/lib/services/api_service.dart`)
- `warmupBackend()`: non-blocking `GET /api/v1/database/health` throttled via `_lastWarmupTime` (60s cooldown).
- `_getWithRetry()` & `_postWithRetry()` (40s/35s timeouts, max 2 retries with `1500ms * attempts` backoff on `502`/`503`/socket exceptions) are used **strictly** on idempotent reads (`getProfile`, `getOnboardingStatus`, `getRecommendations`, and read-only `POST /recommend-roles`).
- Mutations (`saveStudentProfile`, `saveStudentSkills`, `saveStudentInterests`, `setSelectedCareer`, `uploadResume`, `uploadProfileImage`) perform direct single HTTP requests with no automatic retry loop.
- In-memory UID-scoped session cache (`_cachedProfile`, `_cachedRoles`, `_cachedSelectedCareer`, `_cachedProfileImageUrl`) invalidated on mutations and cleared on `AuthService.logout()` via `ApiService.clearSessionCache()`.
