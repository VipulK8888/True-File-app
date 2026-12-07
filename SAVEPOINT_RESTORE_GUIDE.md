# TrueFile Save Point & Restore Guide (`savepoint-v1.0-2026-12-07`)

Created: **2026-12-07**  
Tag: `savepoint-v1.0-2026-12-07`  
Branch: `savepoint/2026-12-07`

## 1. What Is Verified at This Save Point

- **Flutter Mobile App (`lib/`):**
  - `flutter analyze` passed with `No issues found!`.
  - `flutter test` passed (`All tests passed!`).
  - Prebuilt Release APK preserved at root:
    - `TrueFile_Release.apk` (`75,762,355` bytes)
    - `TrueFile_latest_update.apk` (`75,762,355` bytes)
    - SHA-256: `ac1797e85b6e1239c2fdb599032b6685d3eb2cbdbbaeeb5807a5b5ac46fb4a7a`
- **Admin Web Dashboard (`admin_frontend/`):**
  - `npm run build` (`vite build`) succeeded (`dist/` built cleanly).
- **Python Flask Backend (`fir_backend/`):**
  - `python -m py_compile fir_backend/app.py` succeeded with no syntax errors.

---

## 2. How to Restore the Whole Code & Application Later

> **Note:** Commit or stash any experimental work before running `git reset --hard`, or check out a new branch from the save point if you want to keep experimental changes separate.

### A. Restore Without Deleting New Experiments (Safe Comparison / Branching)

```powershell
# In AndroidStudioProjects\True_file_app or Documents\vipul_github\True-File-app
git checkout -b restored-from-savepoint savepoint-v1.0-2026-12-07
```

### B. Full Hard Rollback to This Exact Save Point

```powershell
# 1. Restore active Flutter + full-stack workspace
cd "c:\Users\Vipul_kumawat\AndroidStudioProjects\True_file_app"
git checkout main
git reset --hard savepoint-v1.0-2026-12-07
flutter pub get

# 2. Restore GitHub repo copy (True-File-app)
cd "C:\Users\Vipul_kumawat\Documents\vipul_github\True-File-app"
git checkout main
git reset --hard savepoint-v1.0-2026-12-07

# 3. Restore standalone backend repo (smart-fir-backend)
cd "C:\Users\Vipul_kumawat\Documents\vipul_github\smart-fir-backend"
git checkout main
git reset --hard savepoint-v1.0-2026-12-07

# 4. Restore standalone admin dashboard repo (FIR_admin_dashboard)
cd "C:\Users\Vipul_kumawat\Documents\vipul_github\FIR_admin_dashboard"
git checkout main
git reset --hard savepoint-v1.0-2026-12-07
```

### C. Restore / Reinstall the Application Binary (Android APK)

Because `TrueFile_Release.apk` is committed inside `savepoint-v1.0-2026-12-07`, checking out or resetting to `savepoint-v1.0-2026-12-07` restores the exact working Android APK immediately:

```powershell
# Reinstall the exact saved APK onto a connected Android phone
adb install -r "c:\Users\Vipul_kumawat\AndroidStudioProjects\True_file_app\TrueFile_Release.apk"

# Or rebuild from the restored source code
flutter clean
flutter pub get
flutter build apk --release
```

### D. Restore Admin Frontend Dependencies (If Needed)

```powershell
cd "c:\Users\Vipul_kumawat\AndroidStudioProjects\True_file_app\admin_frontend"
npm install
npm run build
```
