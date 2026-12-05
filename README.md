# TrustCue

<p align="center">
  <img src="docs/assets/banner.svg" alt="TrustCue · Offline-First Scam Awareness" width="100%">
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml"><img alt="Frontend CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml/badge.svg?branch=frontend"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml"><img alt="Backend CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml/badge.svg?branch=backend"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml"><img alt="Database CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml/badge.svg?branch=database"></a>
  <a href="https://trustcue-backend.onrender.com/health"><img alt="Live API" src="https://img.shields.io/badge/Live%20API-Render%20%2Fhealth-2ea44f?logo=render&logoColor=white"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-blue.svg"></a>
  <img alt="English · اردو" src="https://img.shields.io/badge/UI-English%20%C2%B7%20%D8%A7%D8%B1%D8%AF%D9%88%20RTL-00695C">
  <img alt="Platform: Android" src="https://img.shields.io/badge/Platform-Android%2024%2B-3DDC84?logo=android&logoColor=white">
</p>

**TrustCue** is an open-source, offline-first Android app that helps anyone inspect suspicious messages, screenshots, links, and QR codes for scam indicators — without uploading private conversations or images. Every core check runs on the device, no account is required, and results are presented as *indicators, not verdicts*.

---

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/assets/screenshots/home_en.png" width="200" alt="Home screen in English"><br><sub>Home · English</sub></td>
    <td align="center"><img src="docs/assets/screenshots/home_ur.png" width="200" alt="Home screen in Urdu, right-to-left"><br><sub>Home · اردو RTL</sub></td>
    <td align="center"><img src="docs/assets/screenshots/language_selector_ur.png" width="200" alt="Language selector in Urdu"><br><sub>Language selector</sub></td>
    <td align="center"><img src="docs/assets/screenshots/analysis_result_en.png" width="200" alt="Local analysis results"><br><sub>On-device analysis</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/store_assets/screenshots/screen1_home_dashboard.png" width="200" alt="Home dashboard"><br><sub>Home dashboard</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen2_privacy_review.png" width="200" alt="Privacy review before analysis"><br><sub>PII review gate</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen3_analysis_results.png" width="200" alt="Analysis results with evidence"><br><sub>Evidence trail</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen4_evidence_export.png" width="200" alt="Privacy-reviewed export"><br><sub>Report export</sub></td>
  </tr>
</table>

---

## Quality at a Glance

| Metric | Result |
| :--- | :--- |
| Flutter tests (unit, widget, integration) | **1,191** passing · `flutter analyze` 0 issues · `dart format` clean |
| Backend tests (FastAPI) | **193** Pytest passing · Ruff clean · OpenAPI 3.1 valid |
| Database tests | **16** static schema/policy checks + **10** PostgreSQL RLS SQL suites |
| On-device OCR accuracy | **98.96%** character accuracy (19-image real-world corpus, ML Kit Latin) |
| Release cold launch | **1,414 ms** (signed release APK on a physical Android phone) |
| Release artifact | R8-shrunk, v2-signed APK / AAB via `frontend/scripts/build_release.ps1` |

---

## Architecture

| Layer | Technology | Responsibility |
| :--- | :--- | :--- |
| **Mobile client** | Flutter · Dart · GetX · SQLite | Text, screenshot (ML Kit OCR), link and QR intake; PII redaction gate; 10-rule local engine; evidence highlighting; history, search and exports; English · اردو RTL UI |
| **Cloud API** *(optional)* | FastAPI · Python 3.13 · Docker on Render | Consent-gated Cloud AI analysis with exact evidence grounding, daily quotas, profile/avatar, metadata-only sync, account deletion |
| **Cloud data & auth** *(optional)* | Supabase PostgreSQL 17.11 · GoTrue · Storage | Accounts, RLS-isolated tables, private `avatars` bucket, durable quota reservations, 6-key sync allowlist |
| **Local mirror** | XAMPP MariaDB · phpMyAdmin | Offline inspection mirror of the cloud schema with synthetic seeds |

```text
 Android phone (offline-first)                     Optional, consent-gated cloud
┌──────────────────────────────────┐   HTTPS   ┌───────────────────────┐   ┌────────────────────────────┐
│ Flutter UI ─► Redaction gate     │ ────────► │ FastAPI on Render     │──►│ Supabase PostgreSQL + Auth │
│   ─► 10-rule engine ─► Evidence  │  (opt-in) │ /health · /ready · AI │   │ RLS · Storage · Quotas     │
│   ─► SQLite history & exports    │           └───────────────────────┘   └────────────────────────────┘
└──────────────────────────────────┘
```

---

## Branches

| Branch | Contents | CI |
| :--- | :--- | :--- |
| [`main`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main) | Integrated release: `frontend/`, `backend/`, `database/`, `docs/` | All three workflows |
| [`frontend`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/frontend) | Flutter client, Android bridge, project docs and evidence | `frontend-ci.yml` — format, analyze, tests, debug APK |
| [`backend`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/backend) | FastAPI service, Dockerfile, `render.yaml` (Render auto-deploy) | `backend-ci.yml` — Ruff, OpenAPI, Pytest |
| [`database`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/database) | PostgreSQL migrations `00001`–`00010`, RLS policies, SQL suites, MariaDB mirror | `database-ci.yml` — static checks + `postgres:16-alpine` RLS suite |

---

## Quick Start

```bash
git clone -b frontend https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
cd trustcue-mobile/frontend
flutter pub get
flutter run        # fully offline; pass --dart-define-from-file to enable optional Cloud AI / sync
```

Signed release build and install (Windows PowerShell):

```powershell
cd frontend
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_release.ps1 -Install
```

Cloud API health: [`/health`](https://trustcue-backend.onrender.com/health) · [`/ready`](https://trustcue-backend.onrender.com/ready)

---

## Roadmap Progress (Modules 01–80 verified)

- **Phases 1–6 — Core client, local analysis & PII redaction (01–58):** onboarding, text/screenshot/link/QR intake, ML Kit OCR, 10-rule engine, evidence highlighting, redaction gate, SQLite history, exports.
- **Phase 7 — Live cloud services (59–69):** Render FastAPI, Supabase Auth/Storage, Cloud AI with grounding, durable quotas, metadata-only sync, purge and account deletion.
- **Phase 8 — Data controls (70–75):** stress-tested history, rule precision, PDF typography, retention automation, cascade deletion, manifest lockdown.
- **Phase 9 — Accessibility & polish (76–80, active):** TalkBack, 200% font scale, WCAG AAA high contrast, redaction span tool, English · اردو RTL, profile/avatar reliability and splash polish.

See [CHANGELOG.md](CHANGELOG.md) and the [Completion Register](docs/COMPLETION_REGISTER.md) for module-level evidence.

---

## Project Documentation
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security Policy](SECURITY.md) · [Code of Conduct](CODE_OF_CONDUCT.md)
- [Completion Register (Modules 01–100)](docs/COMPLETION_REGISTER.md)
- [Whole-Project Status Review](docs/reports/PROJECT_STATUS_AFTER_MODULE_65.md)
- [Module 70 Evidence & Review Gate](docs/evidence/module_70/MODULE_70_EVIDENCE.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Data Contracts](docs/DATA_CONTRACTS.md)
- [Design Specification](docs/DESIGN_SPEC.md)
- [Design Brand Board](docs/design/brand_board.svg)
- [Project State](docs/PROJECT_STATE.md) &middot; [Module Log](docs/MODULE_LOG.md)

---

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

---

## License

TrustCue is open-source software licensed under the [MIT License](LICENSE).
