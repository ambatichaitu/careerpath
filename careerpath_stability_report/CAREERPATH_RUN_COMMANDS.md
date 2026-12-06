# CareerPath — Verified Run & Test Commands

> All commands below were executed on Windows PowerShell using system Python `3.12.10` (`C:\Users\ambat\AppData\Local\Programs\Python\Python312\python.exe`) and the workspace Flutter SDK.

---

## 1. Backend Commands

```powershell
# Navigate to application directory
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath

# Run full isolated backend test suite (59 tests, forces TESTING=true via conftest.py)
python -m pytest test_backend.py -v

# Start local FastAPI server on port 8000
python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload

# Rebuild O*NET master_roles.json and skills_dictionary.json from CSVs (only if modifying build_master_db.py)
cd backend
python build_master_db.py
```

### Checking Database Connectivity
```powershell
# Expect live: true once Supabase project is active; currently returns error_type: "dns_failure"
Invoke-RestMethod http://127.0.0.1:8000/api/v1/database/health
```

---

## 2. Frontend Flutter Commands

```powershell
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath

# Static analysis (verified: 0 issues)
flutter analyze

# Automated Flutter unit & widget tests (verified: 22 tests passed)
flutter test

# Run Flutter Web locally targeting local FastAPI backend
flutter run -d chrome --web-port 3000 --dart-define=BACKEND_URL=http://127.0.0.1:8000 --dart-define=REQUIRE_EMAIL_VERIFICATION=true

# Build Flutter Web in release mode for production hosting
flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true
```

---

## 3. Production Deployment Commands (Run Only After Explicit Approval & Supabase Restoration)

```powershell
# Deploy frontend web bundle to Firebase Hosting
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath
firebase.cmd deploy --only hosting --project careerpath-26fa0
```
*(Backend deploys from GitHub `main` to Render Web Service `careerpath-api-xf3m.onrender.com` via `render.yaml`.)*
