# CareerPath — Production Rollback & Recovery Guide

## Release Identifiers
- **Current Stable Release Tag:** `v2.4.0-stable`
- **Current Stable `main` Commit:** `3c59a42b2c632b2439b6415183af961a310d402d` (branch fix commit `8b51ad7`)
- **Prior Baseline `main` Commit:** `8cc88fdce996cfaefeecb3a331121444f25e1fbb`
- **Pre-Stability Backup Snapshot:** `C:\Users\ambat\OneDrive\Desktop\careerpath\scratch\backup_pre_stability_2026_12_06` (`225` files)
- **Post-Deploy Stable `v2.4.0` Backup Snapshot:** `C:\Users\ambat\OneDrive\Desktop\careerpath\scratch\backup_stable_v2.4.0_2026_12_06` (`237` files)

---

## Option A: Revert Production Back to Previous Working Commit (`8cc88fd`)
```powershell
cd C:\Users\ambat\OneDrive\Desktop\careerpath

# 1. Create a non-destructive revert of the v2.4.0 merge commit on main
git checkout main
git revert -m 1 --no-edit 3c59a42b2c632b2439b6415183af961a310d402d
git push origin main

# Render automatically redeploys the reverted backend commit to careerpath-api-xf3m.onrender.com.

# 2. Rebuild and redeploy the previous frontend bundle to Firebase Hosting
cd C:\Users\ambat\OneDrive\Desktop\careerpath\backend\careerpath
flutter build web --release --dart-define=REQUIRE_EMAIL_VERIFICATION=true
firebase.cmd deploy --only hosting --project careerpath-26fa0
```

## Option B: Restore Stable `v2.4.0-stable` Locally
```powershell
cd C:\Users\ambat\OneDrive\Desktop\careerpath
git checkout v2.4.0-stable
```
*(Or copy source files from `scratch/backup_stable_v2.4.0_2026_12_06` and re-add local `.env` / `secrets/` which are intentionally excluded from git and backups.)*

## Option C: Firebase Hosting Instant Release Rollback (Console)
1. Open [Firebase Hosting Console for `careerpath-26fa0`](https://console.firebase.google.com/project/careerpath-26fa0/hosting/sites/careerpath-26fa0).
2. Select the previous `Nov 19, 2026` release entry in **Release history** and choose **Roll back** (`0` code rebuild required).
