# TrustCue

TrustCue is an offline-first, privacy-conscious Android application engineered to help people understand and identify potential scam indicators in suspicious digital communication—without surrendering private conversations or screenshots to automatic cloud uploads.

---

## Project Status (Modules 01–69 Verified; Phase 7 Signed Off)

TrustCue follows a bounded 100-module engineering roadmap across three modular development branches (`frontend`, `backend`, `database`):

- **Core Mobile Client & Local Analysis (Modules 01–46, 51–58 — Phase 6 Complete):**
  - First-run onboarding with versioned safe-use acknowledgment (`SharedPreferencesAsync`).
  - Message text validation (10,000 Unicode code points / 40,000 UTF-8 bytes), modern Android Photo Picker screenshot preview (20MP / 10MB limits), and offline Google ML Kit Latin OCR.
  - On-device URL/IP inspection and offline QR decoding, plus Android `ACTION_SEND` single-item Sharesheet intake.
  - Privacy review and redaction pipeline (`LocalSensitiveDataDetector` for Luhn cards, OTPs, phone numbers, and emails) executed strictly before any optional upload.
  - Deterministic 10-rule pure-Dart heuristics engine with uncertainty-preserving synthesis and interactive evidence-span trail.
  - Pure-local SQLite persistence (`trustcue_local.db`), search/filtering, Privacy Center retention policies, bilingual English/Urdu localization, sanitized TXT/PDF export, and WCAG 2.1 AA accessibility polish.
- **Release Engineering & Play Store Readiness (Modules 47–50):**
  - R8 code/resource shrinking, 4096-bit RSA APK/AAB release signing, Play Store listing copy, 512x512 icon, 1024x500 feature graphic, device screenshots, and standalone HTML Privacy Policy & Account Deletion resources.
- **Live Cloud Auth, Protected AI & Metadata Sync (Modules 59–69 — Phase 7 Complete):**
  - Production FastAPI service deployed on Render (`https://trustcue-backend.onrender.com`) with hardened `/health` and `/ready` probes, structured privacy-safe observability, and persistent Supabase PostgreSQL quota enforcement.
  - Live Supabase GoTrue registration, deep-link auth callback repair, password recovery, profile editing, and avatar lifecycle (hosted migrations `00009_00010` ready for Supabase Studio SQL execution).
  - Opt-in metadata-only cloud sync (`sync_push_reports`, 6-key JSONB allowlist, deterministic conflict resolution, tombstone precedence, post-purge resurrection fencing, cross-account cursor isolation, and fail-closed DB error handling).

---

## Repository & Four-Branch Architecture

Development strictly follows a four-branch model on `muhammadtaimoorajmal/trustcue-mobile`:

| Branch | Directory / Scope | Automated CI |
| :--- | :--- | :--- |
| **`frontend`** *(this branch)* | `frontend/`: Flutter client, native Android bridge, local SQLite, widget/unit suites, shared `docs/` | `.github/workflows/frontend-ci.yml` (`dart format`, `flutter analyze`, 1,130+ tests, debug APK build) |
| **`backend`** | `backend/`: FastAPI service, Groq AI grounding, persistent quota store, sync APIs, Render deploy | `.github/workflows/backend-ci.yml` (`ruff check`, OpenAPI 3.1 validation, 190+ pytest tests) |
| **`database`** | `database/`: PostgreSQL 16 migrations (`00001`–`00010`), RLS policies, SQL regression tests `01`–`10` | `.github/workflows/database-ci.yml` (15 static schema checks + live `postgres:16-alpine` RLS suite) |
| **`main`** | Reserved clean baseline (`a785db8`) | Held until final multi-branch integration gate (Module 100) |

---

## Project Documentation
- [Completion Register (Modules 01–100)](docs/COMPLETION_REGISTER.md)
- [Whole-Project Status Review](docs/reports/PROJECT_STATUS_AFTER_MODULE_65.md)
- [Final Audit & Acceptance Register (Module 50)](docs/FINAL_AUDIT_AND_ACCEPTANCE_REGISTER_MODULE_50.md)
- [Fixture Acceptance Matrix (Module 50)](docs/FIXTURE_ACCEPTANCE_MATRIX_MODULE_50.md)
- [Project State](docs/PROJECT_STATE.md)
- [Module Log](docs/MODULE_LOG.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Data Contracts](docs/DATA_CONTRACTS.md)
- [Design Specification](docs/DESIGN_SPEC.md)
- [Design Brand Board](docs/design/brand_board.svg)

## Development & Phone Verification
To verify the development baseline, navigate to the `frontend/` directory and run the following checks:

```bash
cd frontend
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub -t lib/main.dart
```

These commands assume dependencies are already resolved. On a fresh checkout, run `flutter pub get` with the installed compatible SDK and review any manifest/lockfile changes; GetX is pinned exactly to `4.7.3`.

Module 13 adds `shared_preferences: 2.5.6` and uses `SharedPreferencesAsync`. On Windows, new Pub downloads can stay project-local by setting `$env:PUB_CACHE = Join-Path (Get-Location) '.pub-cache'` in the current terminal before `flutter pub get`; `.pub-cache/` is ignored. This is a process-scoped setting, not a global environment change. Flutter's SDK lock/cache and the existing Gradle cache still require their normal external-directory access.

Startup reads only `trustcue.onboarding.completed_version` (integer `1`), with a labeled loading state and Retry on read failure. Missing, invalid, or old values show onboarding. Successful acknowledgment waits for saving before replacing onboarding with Home; failures stay retryable. About's “Review safe-use guidance” action reuses the content without saving or asking again. Local report history, full-text search, and filtering are implemented on `/history`, and the temporary counter demonstration is retired.

On Windows, run the focused navigation suite first with a bounded runner, then the unfiltered suite (both execute `flutter test --no-pub --reporter expanded`):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tool/test.ps1 -Suite navigation -TimeoutSeconds 180
powershell -NoProfile -ExecutionPolicy Bypass -File tool/test.ps1 -Suite all -TimeoutSeconds 180
```

Navigation widget tests also have explicit 20-second per-test limits. The runner stores logs in ignored `build/test-runner/`, propagates failures, and stops only its own process tree if the wall-clock limit expires. From the repository root, run `git diff --check` before checkpointing. Tests cover selected accessibility properties, not comprehensive accessibility certification.

### Verified Toolchain
- **Flutter:** 3.47.4 (stable channel)
- **Dart SDK:** 3.13.3
- **NDK:** 30.0.16138531 (installed metadata: r30-beta3; pinned in `frontend/android/app/build.gradle.kts`)
- **Gradle Wrapper:** 9.3.1
- **Java:** Eclipse Adoptium OpenJDK 21.0.12.1 (Temurin-21.0.12.1+1 LTS, hotspot) runtime, Java/Kotlin 17 compilation targets
- **Android SDK:** Compile SDK 36, Target SDK 36, Minimum SDK 24 (verified via `aapt dump badging`, aligned with Google ML Kit requirements)
- **Local SQLite Database:** `trustcue_local.db` (`database_constants.dart`)
- **Platform limits:** iOS identity/build verification remains future work (scaffold bundle ID `com.trustcue.trustcueMobile` differs from Android). Internal route tests do not establish platform deep-link support.

### Physical Phone Testing via VS Code
1. Enable **Developer Options** and **USB Debugging** on your Android device.
2. Connect your device via USB (select "File Transfer" or "PTP" mode if prompted).
3. Open a terminal and run `flutter devices` to ensure your device is listed and authorized. If it says "unauthorized", check your phone screen to accept the USB debugging prompt.
4. Open `trustcue-mobile` as the VS Code workspace root so `.vscode/launch.json` resolves `frontend/` correctly. Go to **Run and Debug** (`Ctrl+Shift+D`).
5. Select **"TrustCue Mobile"** from the dropdown configuration and click the green Play button to launch.
6. Verify the Home dashboard renders the headline ("Understand the signals."), development status notice, and three input option cards. Tap any input method card to inspect its preparation screen, return to Home via back arrow or system back gesture, and check safe-use guidance review. Background/resume should stay responsive while the process remains alive.

### Running Integration Tests
To run automated device integration tests, first get your device identifier by running:
```bash
flutter devices
```
Then run the integration test suite, replacing `<ACTUAL_DEVICE_ID>` with your specific device ID:
```bash
flutter test --no-pub integration_test/app_smoke_test.dart -d "<ACTUAL_DEVICE_ID>"
```

Stop an existing VS Code debug session through its Stop button before installing the integration-test build. For a bounded Windows run, use `powershell -NoProfile -ExecutionPolicy Bypass -File tool/test.ps1 -Suite device -DeviceId "<ACTUAL_DEVICE_ID>" -TimeoutSeconds 600`. The device test body has a two-minute timeout. Afterward, restore the normal application using the command below.

Human confirmation is still needed for Home dashboard visual layout, input option navigation, return-to-home behavior, ordinary background/resume, native back animations, theme readability, enlarged text, rotation, and real keyboard/component-preview behavior. Report each observation explicitly; on failure provide the action, expected/actual result, terminal error, and screenshot or recording. Automated framework back tests do not verify native predictive-back visuals. Integration into `main` remains gated on outstanding verification.

The device test preserves the previous onboarding value, changes only that key, and restores it in teardown. It verifies real-adapter save/read and startup reconstruction; that reconstruction is not a process restart. Widget tests use injected fake storage and never access developer preferences. For human onboarding checks, read/scroll the introduction, acknowledge and continue, normally stop/relaunch without clearing data, confirm onboarding is skipped, then review from About and return. Also check readability and background/resume. No clearing app data or uninstalling is needed.

### Component Preview
To launch the standalone component development preview on your connected phone:
```bash
flutter run -d "ACTUAL_DEVICE_ID" -t lib/dev/component_preview.dart
```

To restore the normal application after checking the preview:
```bash
flutter run -d "ACTUAL_DEVICE_ID" -t lib/main.dart
```
