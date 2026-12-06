# CareerPath — Exact Windows PowerShell Run, Test, Build & Deploy Commands

**Audit Date:** 2026-12-06  
**Git Branch:** `main`  
**Latest Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb` (`perf(profile): implement Option A profile-loading optimizations and in-memory session caching`)  
**Target OS:** Windows (PowerShell)

> **Important Directory Note:** Both the Python FastAPI backend (`main.py`, `requirements.txt`, `test_backend.py`) AND the Flutter frontend (`pubspec.yaml`, `lib/`, `test/`, `firebase.json`) live together in the same directory:
> `C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath`
> The repository root (`C:\Users\ambat\OneDrive\Desktop\careerpath`) does **not** contain `pubspec.yaml` or `main.py`.

---

## Terminal Layout Overview

Running the full stack locally requires **two separate PowerShell terminals**:
- **Terminal 1 (Backend):** Runs the Uvicorn / FastAPI server on `http://127.0.0.1:8000` (blocking foreground process).
- **Terminal 2 (Frontend):** Runs `flutter run -d chrome` or Android build/run commands (interactive Flutter CLI process).
- Optional **Terminal 3:** Used for ad-hoc `curl`/`Invoke-RestMethod` health checks, `pytest`, or `adb` commands while Terminals 1 & 2 remain running.

---

## 1. Navigate to Project Root

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath"
```

---

## 2. Navigate to the Backend Folder

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
```

---

## 3. Activate the Existing Python Virtual Environment

A virtual environment directory exists at `backend\careerpath\venv` (`Python 3.12.10`).

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
.\venv\Scripts\Activate.ps1
```

> **Note observed during Dec 6, 2026 Audit:** Currently, `.\venv\Scripts\python.exe` only has `pip 25.0.1` installed; the project dependencies (`fastapi`, `pytest`, `supabase`, `firebase_admin`, `pymupdf`) are currently installed in the system Python 3.12 (`C:\Users\ambat\AppData\Local\Programs\Python\Python312\python.exe`). If you activate `venv`, run Step 4 (`pip install -r requirements.txt`) inside `venv` before running Uvicorn or `pytest` from `venv`, **or** omit activating `venv` to use the already-populated system Python 3.12.

---

## 4. Install Required Dependencies (When Needed)

**Backend Python dependencies (inside activated `venv`):**
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
.\venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

**Frontend Flutter dependencies:**
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
flutter pub get
```

---

## 5. Start the FastAPI Backend (**Terminal 1**)

Keep this terminal open while using the app locally.

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload
```

If binding for physical Android devices over Wi-Fi LAN (`192.168.1.5:8000`) or Android Emulator (`10.0.2.2:8000`), bind to all interfaces:
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Expected startup log:
```text
[INFO] Loaded 901 roles from ...\master_roles.json
[INFO] Loaded 408 skills from ...\skills_dictionary.json
INFO:     Uvicorn running on http://127.0.0.1:8000 (Press CTRL+C to quit)
```

---

## 6. Navigate to the Flutter Frontend Folder Containing `pubspec.yaml` (**Terminal 2**)

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
Test-Path .\pubspec.yaml
```
*(Should print `True`.)*

---

## 7. Run Flutter in Google Chrome (**Terminal 2**)

Run against your local FastAPI backend (`http://127.0.0.1:8000`):
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
flutter run -d chrome --web-port 3000 --dart-define=BACKEND_URL=http://127.0.0.1:8000
```

Or run with automatic probing (`AppConfig.resolveBackendBaseUrl()` checks `127.0.0.1:8000`, falling back to Render `https://careerpath-api-xf3m.onrender.com` if local port 8000 is inactive):
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
flutter run -d chrome --web-port 3000
```

> **CORS Note:** Local web dev uses port `3000` because `http://localhost:3000` is included in `ALLOWED_ORIGINS` (`main.py` default & `.env`). Running without `--web-port 3000` picks a random ephemeral port that CORS will block!

---

## 8. Run Flutter on Android (**Terminal 2**)

Android builds are supported (`android/` configured with `com.example.careerpath`, `minSdk >= 21`, `google-services.json` present).

**Option A — Physical Device via USB Debugging + ADB Reverse:**
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
adb devices
adb reverse tcp:8000 tcp:8000
flutter run -d android
```

**Option B — Android Emulator:**
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
flutter emulators
flutter emulators --launch <EMULATOR_ID>
# Wait for emulator to boot, then:
flutter run -d emulator-5554
```
*(Inside emulator, `AppConfig.resolveBackendBaseUrl()` probes `http://10.0.2.2:8000` automatically when Terminal 1 runs `--host 0.0.0.0`.)*

---

## 9. Run Frontend Tests & Static Analysis

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
flutter analyze
flutter test
```

---

## 10. Run Backend Tests

**Option A — Isolated In-Memory Mode (Safe, No Cloud DB Mutation, Works Offline):**
Because `database.py` calls `load_dotenv()`, setting placeholder env vars in the PowerShell session forces `is_valid_supabase_config()` to return `False`, activating the isolated in-memory test double (`_mock_*`):
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
$env:SUPABASE_URL = "https://your-project-id.supabase.co"
$env:SUPABASE_SECRET_KEY = "your-supabase-service-role-key"
$env:TESTING = "true"
python -m pytest test_backend.py -v
```

**Option B — Default Execution (Uses `.env` Supabase Credentials if Configured):**
```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
python -m pytest test_backend.py -v
```
> **Warning:** If `.env` contains live Supabase credentials and DNS/network is reachable, Option B writes synthetic test records (`student_a_uid_111`, `student_b_uid_222`) into the live Supabase database! Use Option A for safe offline regression testing.

---

## 11. Build the Flutter Production Web Application

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true
```

> **Critical Flutter 3.47.8 Asset Workaround Note (Observed Nov 19, 2026):** During the Nov 19 production deployment, `flutter build web --release` output `build/web/assets/` without root `FontManifest.json`/`AssetManifest.bin` (or `build/flutter_assets` manifests needed copying into `build/web/assets/`). Before deploying `build/web`, verify that `build\web\assets\FontManifest.json`, `build\web\favicon.png`, and `build\web\icons\` all exist:
> ```powershell
> Test-Path .\build\web\assets\FontManifest.json
> Test-Path .\build\web\favicon.png
> Test-Path .\build\web\icons\Icon-192.png
> ```

---

## 12. Deploy Only the Frontend to Firebase Hosting

*(Do NOT run this command during read-only audits; use only when intentionally deploying.)*

```powershell
Set-Location "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"
firebase.cmd deploy --only hosting --project careerpath-26fa0
```
> **PowerShell Execution Policy Note:** Use `firebase.cmd` instead of `firebase` because Windows PowerShell blocks unsigned `firebase.ps1` scripts under default `Restricted` execution policy.

---

## 13. Check Backend Health

**Local Backend Health:**
```powershell
Invoke-RestMethod -Uri "http://127.0.0.1:8000/" -Method Get
Invoke-RestMethod -Uri "http://127.0.0.1:8000/api/v1/database/health" -Method Get
```

**Production Render Backend Health (allow 35–40s on first call for Free Tier spin-up):**
```powershell
Invoke-RestMethod -Uri "https://careerpath-api-xf3m.onrender.com/" -Method Get -TimeoutSec 40
Invoke-RestMethod -Uri "https://careerpath-api-xf3m.onrender.com/api/v1/database/health" -Method Get -TimeoutSec 40
```

---

## 14. Stop Local Servers

- **Graceful stop in Terminal 1 / Terminal 2:** Press `Ctrl + C` (in Flutter run terminal, press `q` to quit cleanly).
- **Force-stop lingering Uvicorn/Python or Chrome processes if needed:**
```powershell
Get-Process -Name "uvicorn","python" -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "*Python312*" }
# To stop a specific PID:
# Stop-Process -Id <PID>
```

---

## Common Errors & Solutions (Windows)

| Error / Symptom | Root Cause | Solution |
| :--- | :--- | :--- |
| `CommandNotFoundException` when typing a folder path | PowerShell does not auto-`cd` when pasting a bare path without `cd` or `Set-Location`. | Always prefix with `cd "..."` or `Set-Location "..."`. |
| `Error: No pubspec.yaml file found` | Running `flutter` commands in root `careerpath\` instead of `careerpath\backend\careerpath\`. | Run `cd "C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath"`. |
| `ModuleNotFoundError: No module named 'fastapi'` / `'pytest'` | Running `.\venv\Scripts\python.exe` which has no packages installed, or running from wrong folder (`No module named 'main'`). | Either run `pip install -r requirements.txt` inside `venv` or use system Python 3.12 from `backend\careerpath`. |
| `firebase.ps1 cannot be loaded because running scripts is disabled` | Windows PowerShell ExecutionPolicy blocks npm `.ps1` shims. | Invoke `firebase.cmd` instead of `firebase`. |
| CORS error in local Chrome (`Access-Control-Allow-Origin`) | `flutter run -d chrome` picked an ephemeral port not in `ALLOWED_ORIGINS`. | Pass `--web-port 3000` (`http://localhost:3000` is whitelisted). |
| `Cloud Server Connection Notice` or timeout on Render | Render Free Tier spins down after 15 min idle (~23–28s cold start); OR Supabase DB DNS failure (`[Errno -2] Name or service not known`). | Wait 30s and tap **Retry Connection**; check `/api/v1/database/health` to verify Supabase DNS/status. |
| Missing `.env` / `503 DatabaseUnavailableError` locally | `.env` not copied from `.env.example`, or `SUPABASE_URL`/`SUPABASE_SECRET_KEY` invalid/placeholder. | Copy `.env.example` to `.env` and configure valid Supabase credentials. |
| Firebase Auth `403` / `EmailVerificationScreen` block | `REQUIRE_EMAIL_VERIFICATION` defaults to `true` in both Flutter and FastAPI. | Click verification link in inbox and press **I've Verified My Email**, or sign in with Google. |
