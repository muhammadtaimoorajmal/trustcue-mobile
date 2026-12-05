# Module 75 Verification Evidence: Local Data & Privacy Closeout Verification (Phase 8 Sign-Off)

**Date:** 2026-12-01  
**Verified Branches & Commits:**
- `frontend`: `35e9fb5` (Frontend CI run [`46630677157`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46630677157) — `completed / success`)
- `backend`: `34405ed` (Backend CI run [`46620593135`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46620593135) — `completed / success`)
- `database`: `bc03f19` (Database CI run [`46620499718`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46620499718) — `completed / success`)
- `main`: untouched baseline `a785db8`

---

## 1. Local Data Protection & Android Manifest Hardening

### Explicit Backup, Cloud Transfer, D2D & Cleartext Lockdown
- Updated `frontend/android/app/src/main/AndroidManifest.xml`:
  - `android:allowBackup="false"`
  - `android:fullBackupContent="@xml/backup_rules"`
  - `android:dataExtractionRules="@xml/data_extraction_rules"`
  - `android:usesCleartextTraffic="false"`
  - Least-privilege permission surface preserved (`android.permission.INTERNET` only; zero storage, SMS, camera, contacts, or location permissions requested).
- Added `frontend/android/app/src/main/res/xml/backup_rules.xml` and `frontend/android/app/src/main/res/xml/data_extraction_rules.xml` excluding all five Android data domains (`root`, `file`, `database`, `sharedpref`, `external`) across pre-API-31 Auto Backup, Android 12+ Cloud Backup, and Android 12+ Device-to-Device (D2D) transfers.
- Verified inside compiled `app-release.apk` (`SHA-256: A0BE71D6ED32517FC31D7C97588DCA8A90DEAD7694690C931853CCEFD23C564B`) via `aapt2 dump xmltree` & `aapt2 dump resources`:
  - `android:allowBackup(0x01010280)=false`
  - `android:usesCleartextTraffic(0x010104ec)=false`
  - `android:fullBackupContent=@0x7f100000` (`xml/backup_rules` -> `res/Qq.xml`)
  - `android:dataExtractionRules=@0x7f100001` (`xml/data_extraction_rules` -> `res/4j.xml`)

### Startup Stale Export Cache Cleanup & Build Reliability
- Updated `frontend/lib/app/startup_screen.dart` (`_pruneExpiredReportsOnStartup()`) to invoke `ExportStorageService.pruneOldExports()` asynchronously alongside `RetentionService.pruneExpiredReports()`, cleaning unleased temporary export artifacts older than 2 hours without disturbing active Sharesheet leases.
- Tuned `frontend/android/gradle.properties` (`-Xmx2G -XX:MaxMetaspaceSize=512m` + `org.gradle.workers.max=2`) preventing parallel 12-worker native JVM commit OOM crashes on Windows desktop builds while keeping GitHub Actions CI green.

---

## 2. Automated Verification Gates

- **Flutter Tests & Static Checks:**
  - `dart format --output=none --set-exit-if-changed lib test integration_test` (`347` files clean)
  - `flutter analyze --no-pub` (`No issues found!`)
  - `flutter test --no-pub -j 1 -r compact`: **`1,161/1,161` tests passed** (including 4 new Module 75 closeout tests in `test/features/privacy/domain/local_data_privacy_closeout_test.dart` covering manifest lockdown, backup XML rules, `SecureLocalStorage` error resilience, and `StartupScreen` export pruning).
  - GitHub Actions `Frontend CI` (`46630677157` on SHA `35e9fb5`): `completed / success`.
- **Android Native Unit Suite:**
  - `.\gradlew.bat :app:testDebugUnitTest`: `BUILD SUCCESSFUL` (`ShareIntentClassifierTest`).

---

## 3. Physical Hardware Audit (`Vivo V2207` — `10AC9R1ABF0013A`, Android 14)

- **Signed Release APK:** `112,650,625` bytes (`107.43 MB`), APK Signature Scheme v2 verified (`apksigner`), cold launch `TotalTime: 1351 ms`.
- **Filesystem & Process UID Sandbox:**
  - `adb shell run-as io.github.muhammadtaimoorajmal.trustcue id` -> rejected (`run-as: package not debuggable: io.github.muhammadtaimoorajmal.trustcue`).
  - `adb shell ls -la /data/data/io.github.muhammadtaimoorajmal.trustcue` -> rejected (`ls: /data/data/io.github.muhammadtaimoorajmal.trustcue: Permission denied`).
- **OS Package & Backup Manager Audit:**
  - `dumpsys package` confirms `flags=[ HAS_CODE ALLOW_CLEAR_USER_DATA ]` (`ALLOW_BACKUP` and `DEBUGGABLE` absent; `targetSdk=36`).
  - `dumpsys backup` confirms `NO_BACKUP_PARTICIPATION_FOUND` for `io.github.muhammadtaimoorajmal.trustcue`.
- **Privacy Center UI Verification on Device:**
  - [privacy_boundaries.png](file:///d:/ALL%20DATA/PROJECTS/TrustCue/trustcue-mobile/docs/evidence/module_75/privacy_boundaries.png) (Android process UID sandbox, `allowBackup="false"`, AI/cloud boundaries)
  - [privacy_controls.png](file:///d:/ALL%20DATA/PROJECTS/TrustCue/trustcue-mobile/docs/evidence/module_75/privacy_controls.png) (Retention policy selector, `Clear Temporary Image Cache`, scoped `Clear Account Reports (1)` / `Clear Remaining Guest Reports (1)`)

---

## 4. Phase 8 Acceptance Closeout (Modules 70–75)

All six modules of **Phase 8: History, Export, Privacy Center & Data Management** (Modules 70–75) have passed unit/widget/SQL/backend CI gates and hardware verification on `Vivo V2207`. Next phase: **Phase 9 — Accessibility, Usability, Localization & Design Polish** starting with **Module 76**.
