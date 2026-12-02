# TrustCue

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Backend Health](https://img.shields.io/badge/Cloud%20API-Live%20on%20Render-brightgreen)](https://trustcue-backend.onrender.com/health)

**TrustCue** is an open-source, offline-first, privacy-conscious Android application engineered to help anyone inspect suspicious messages, screenshots, links, and QR codes for scam indicators—without surrendering private conversations or images to automatic cloud uploads.

---

## Core Architecture & Live Cloud Services

- **100% Offline-First Core Engine (Flutter / Dart / SQLite):** Runs deterministic local scam heuristics, on-device ML Kit Latin OCR, offline QR/URL inspection, interactive evidence-span highlighting, PII redaction (`LocalSensitiveDataDetector`), bilingual English/Urdu RTL/BiDi UI, and privacy-reviewed `.txt` / `.pdf` report exports with zero required account or network access.
- **Live Cloud Backend (FastAPI on Render):** [`https://trustcue-backend.onrender.com`](https://trustcue-backend.onrender.com) — serves optional Groq Cloud AI analysis with strict XML untrusted-input framing, UTF-16 exact evidence grounding, `/health` and `/ready` readiness probes, and structured privacy-safe telemetry.
- **Live Cloud Database & Auth (Supabase PostgreSQL 17.11):** Handles verified GoTrue accounts, password recovery, private `avatars` storage RLS, durable daily AI quota reservations (`ai_quota_reservations`), and opt-in metadata-only cross-device sync (strictly bounded to a 6-key summary allowlist—never raw SMS text or screenshots).

---

## Project Progress (Modules 01–78 Verified; Phase 9 Active)

TrustCue follows a bounded 100-module engineering roadmap across three active development branches (`frontend`, `backend`, `database`):

- **Phase 1–6 — Core Client, Local Analysis & PII Redaction (Modules 01–58):**
  - First-run onboarding (`SharedPreferencesAsync`), 10,000-rune / 40,000-byte text validation, Android Photo Picker preview (20MP / 10MB bounds), offline ML Kit OCR, URL/IP & QR inspection, and `ACTION_SEND` single-item Sharesheet intake.
  - Strict client-side PII redaction (`LocalSensitiveDataDetector` for Luhn card numbers, OTPs, phone numbers, and emails) enforced prior to any optional upload.
  - Deterministic 10-rule pure-Dart heuristics engine with uncertainty-preserving synthesis and interactive evidence-span highlighting.
  - Local SQLite persistence (`trustcue_local.db`), full-text search/filtering, batch ACID deletion, Privacy Center retention automation, bilingual English/Urdu localization, `.txt` / `.pdf` exports, and WCAG 2.1 AA contrast & touch targets.
- **Release Engineering & Distribution Setup (Modules 47–50):**
  - R8 code/resource shrinking, 4096-bit RSA APK/AAB release signing (`frontend/scripts/build_release.ps1`), icons, feature graphics, and standalone Privacy Policy & Account Deletion assets.
- **Phase 7 — Live Cloud Auth, Protected AI & Metadata Sync (Modules 59–69):**
  - Deployed FastAPI backend on Render (`/health`, `/ready`), privacy-safe telemetry, and durable Supabase quota lifecycle (`00009` & `00010` schema/policies/RPCs live).
  - Live Supabase Auth signup, deep-link callback verification, password recovery, profile editing, and avatar storage.
  - Opt-in metadata-only cloud sync (`sync_push_reports`, 6-key JSONB allowlist, deterministic conflict resolution, tombstone precedence, post-purge resurrection fencing, cross-account cursor isolation, and fail-closed DB error handling).
- **Phase 8 — History Stress, Rule Precision & Data Controls (Modules 70–75, Complete):**
  - **Module 70:** 1,000+ report SQLite indexing stress tests, History multi-select batch deletion (`isDeleting` mutex), and local XAMPP MariaDB/phpMyAdmin mirror (`trustcue_local`).
  - **Module 71:** Hardened lexical/structural rule precision (`RewardClaimRule`, `InvestmentReturnRule`, `UrgencyRule` closing `IMG-03`, `IMG-07`, `IMG-10`, and `IMG-15` gaps) and verified privacy-preserving `.txt` / `.pdf` export leasing & sharing.
  - **Module 72:** Hardened PDF layout wrapping, monospace excerpt typography, and BiDi/extended-Latin normalization across multi-page A4 exports (`PdfExportBuilder`).
  - **Module 73:** Verified Privacy Center retention automation (`days30`/`days60`/`days90`), guest-scoped startup pruning (`account_id IS NULL`), cache cleanup, and isolated guest wipes.
  - **Module 74:** Verified permanent account deletion end-to-end across PostgreSQL 16 cascade tests (`profiles`, `ai_usage_quotas`, `ai_quota_reservations`, `synced_reports`), strict post-Admin-delete backend `AppState` cleanup, local SQLite guest preservation & fail-closed abort on upstream `401`/`500`, live `Vivo V2207` modal flow, and `docs/privacy/account_deletion.html` fallback.
  - **Module 75 (Phase 8 Sign-Off):** Locked down `AndroidManifest.xml` (`allowBackup="false"`, `usesCleartextTraffic="false"`, `backup_rules.xml`, `data_extraction_rules.xml`), wired startup stale-export pruning, and verified non-debuggable `/data/data/` & backup exclusion on `Vivo V2207`.
- **Phase 9 — Accessibility, Usability, Localization & Design Polish (Modules 76–82, Active):**
  - **Module 76:** Completed Google TalkBack & widget semantics audit across Home, Input, Analysis, History, Account, and Privacy Center (`Semantics(header: true)`, `Semantics(liveRegion: true)`, labeled selection checkboxes, `Profile avatar` exclusion, non-wrapping Account email layout).
- **Module 77:** Upgraded `StartupScreen` with a `520 ms` Fade+Scale reveal + reduce-motion-aware `Cupertino` route transitions (`220 ms`) and eliminated all `200%` (`2.0x`) font-scale layout overflows across Education, History, Account, and Privacy screens (`1,170/1,170` tests green; verified on `Vivo V2207`).
- **Module 78:** Added WCAG AAA (`>= 7.0:1`) light/dark high-contrast themes on `TrustCueApp`, enforced global `48x48dp` minimum button touch targets, and built a Visual Redaction Span Tool (`Redact selection` + highlighted `SelectableText.rich` tokens & span badges; `1,174/1,174` tests green; verified on `Vivo V2207`).

---

## Repository & Four-Branch Structure

Development cleanly isolates concerns across four branches on [`muhammadtaimoorajmal/trustcue-mobile`](https://github.com/muhammadtaimoorajmal/trustcue-mobile):

| Branch | Directory / Scope | Automated CI |
| :--- | :--- | :--- |
| **`frontend`** *(active)* | `frontend/`: Flutter client, native Android bridge, local SQLite, widget/unit suites, shared `docs/` | `.github/workflows/frontend-ci.yml` (`dart format`, `flutter analyze`, 1,140+ tests, debug APK) |
| **`backend`** | `backend/`: FastAPI service, Groq AI grounding, persistent quota store, sync APIs, Render deploy | `.github/workflows/backend-ci.yml` (`ruff check`, OpenAPI 3.1 validation, 192 pytest tests) |
| **`database`** | `database/`: PostgreSQL migrations (`00001`–`00010`), RLS policies, SQL tests `01`–`10`, MariaDB mirror | `.github/workflows/database-ci.yml` (16 static schema checks + live `postgres:16-alpine` RLS suite) |
| **`main`** | Reserved pre-integration baseline (`a785db8`) | Unified merge target upon Module 100 completion |

---

## Quick Start: Build, Run & Contribute

Anyone can clone, run offline checks, or connect to the cloud backend:
- **Cloud API Health:** [`https://trustcue-backend.onrender.com/health`](https://trustcue-backend.onrender.com/health) &middot; [`/ready`](https://trustcue-backend.onrender.com/ready)
- **Android Build (Offline Mode or Cloud Mode):**
  ```bash
  git clone -b frontend https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
  cd trustcue-mobile/frontend
  flutter pub get
  flutter run          # Runs 100% locally offline (or pass --dart-define-from-file for Cloud AI/Sync)
  ```
- **Build Signed Release APK (Windows PowerShell):**
  ```powershell
  cd frontend
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_release.ps1 -Install
  ```

---

## Project Documentation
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
