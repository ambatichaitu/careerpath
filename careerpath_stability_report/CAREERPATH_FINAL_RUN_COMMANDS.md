# CareerPath — Final Verified Run & Deployment Commands

## 1. Local Development & Testing

```powershell
# Backend directory
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath

# Run 59 isolated backend pytest tests (uses system Python 3.12; conftest.py sets TESTING=true)
python -m pytest test_backend.py -v

# Start local FastAPI backend connected to live Supabase (.env must be present)
python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload

# Run Flutter static analyzer (expected: 0 issues)
flutter analyze

# Run 22 Flutter unit & widget tests
flutter test

# Run Flutter Web locally against local backend
flutter run -d chrome --web-port 3000 --dart-define=BACKEND_URL=http://127.0.0.1:8000 --dart-define=REQUIRE_EMAIL_VERIFICATION=true
```

---

## 2. Production Build & Future Deployment Commands

```powershell
# 1. Verify tests & push main to GitHub (auto-deploys FastAPI backend to Render via render.yaml)
cd C:\Users\ambat\OneDrive\Desktop\careerpath
git push origin main

# 2. Verify live Render backend & Supabase health
Invoke-RestMethod https://careerpath-api-xf3m.onrender.com/
Invoke-RestMethod https://careerpath-api-xf3m.onrender.com/api/v1/database/health

# 3. Build Flutter Web in release mode (targets https://careerpath-api-xf3m.onrender.com, email verification mandatory)
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath
flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true

# 4. Deploy ONLY Firebase Hosting
firebase.cmd deploy --only hosting --project careerpath-26fa0
```
