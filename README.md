<p align="center"><img src="docs/assets/banner.svg" alt="TrustCue" width="100%"></p>

# TrustCue Android App

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main">Overview</a> ·
  <b>Android app</b> ·
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/backend">Backend API</a> ·
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/database">Database</a>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/muhammadtaimoorajmal/trustcue-mobile?style=flat-square&label=release&color=0A2540"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml"><img alt="App CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/frontend-ci.yml?branch=frontend&style=flat-square&label=ci"></a>
  <img alt="Flutter 3.47" src="https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Android 7.0+" src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=flat-square&logo=android&logoColor=white">
  <img alt="Tests" src="https://img.shields.io/badge/tests-1%2C191%20passing-2ea44f?style=flat-square">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest/download/TrustCue-v1.0.2.apk"><img alt="Download the Android APK" src="https://img.shields.io/badge/Download%20APK-v1.0.2-00695C?style=for-the-badge&logo=android&logoColor=white"></a>
</p>

This branch holds the Flutter client for TrustCue. The app checks messages, screenshots, links and QR codes for common scam indicators, entirely on the phone. It works without an account or a network connection, and adds optional cloud features only with the user's consent.

<p align="center">
  <img src="docs/assets/screenshots/home_en.png" width="190" alt="Home">
  <img src="docs/store_assets/screenshots/screen2_privacy_review.png" width="190" alt="Privacy review">
  <img src="docs/store_assets/screenshots/screen3_analysis_results.png" width="190" alt="Evidence">
  <img src="docs/assets/screenshots/home_ur.png" width="190" alt="Urdu interface">
</p>

## Capabilities

| Area | Details |
| :--- | :--- |
| Input | Pasted text up to 10,000 characters; text and images shared from other apps; screenshots through the Android Photo Picker; web links; QR code images |
| On-device processing | ML Kit text recognition and barcode decoding; detection and redaction of card numbers, one-time codes, phone numbers and email addresses |
| Analysis | Ten deterministic rules, evidence stored as exact character ranges, results grouped by category, limits and safe next steps on every result |
| Storage | SQLite history with search, filters, pagination and batch delete; retention periods of 30, 60 or 90 days |
| Export | Privacy-reviewed reports as `.txt` or `.pdf`, shared through the Android share sheet |
| Optional cloud | Account sign-up and recovery, profile photo, Cloud AI second opinion, summary-only sync, permanent account deletion |
| Accessibility | TalkBack semantics, 200% text without overflow, WCAG AAA high-contrast themes, 48 dp touch targets, reduced motion |
| Languages | English and Urdu, with right-to-left layout and left-to-right isolation for emails, IDs and links |

## Project structure

```text
frontend/
├── lib/
│   ├── app/            Routes, bindings, startup and splash
│   ├── core/           Theme, networking, errors, shared widgets
│   └── features/       One folder per feature, each split into domain, data and presentation
│       ├── analysis/       Rule engine, assessment, results and evidence
│       ├── input/          Text, screenshot (OCR), link and QR intake
│       ├── privacy/        Review gate, redaction, Privacy Center
│       ├── reports/        History and report detail
│       ├── export/         TXT and PDF export
│       ├── auth/           Optional account, profile and sync
│       ├── localization/   English and Urdu translations
│       └── …               Home, onboarding, education, guide, about, feedback
├── test/               Unit and widget tests
├── integration_test/   Device journeys
├── android/            Android host project
└── scripts/            Signed release build
```

State and navigation use GetX. The domain layer is pure Dart with no Flutter imports, so the rules and models can be tested on their own.

## Build and run

Requirements: Flutter 3.47 (Dart 3.13), Android SDK 36 and a device or emulator running Android 7.0 or newer.

```bash
git clone -b frontend https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
cd trustcue-mobile/frontend
flutter pub get
flutter run
```

The app runs fully offline. To use the optional cloud features, supply the public API and Supabase settings at build time, as described in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## Tests

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test   # requires a connected device
```

Continuous integration runs formatting, analysis, the full test suite and a debug APK build on every push.

## Release build

```powershell
powershell -ExecutionPolicy Bypass -File frontend/scripts/build_release.ps1 -Install
```

The script does the following:

1. Validates the cloud configuration.
2. Builds an R8-shrunk APK or App Bundle.
3. Signs it with an upload key that is kept outside Git.
4. Verifies the signature with `apksigner`.
5. Optionally installs the build on a connected phone.

Published builds are on the [Releases](https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases) page.

## Documentation

- [Architecture](docs/ARCHITECTURE.md) · [Data contracts](docs/DATA_CONTRACTS.md) · [Design specification](docs/DESIGN_SPEC.md)
- [Development guide](docs/DEVELOPMENT.md) · [Changelog](CHANGELOG.md)
- [Privacy policy](docs/privacy/PRIVACY_POLICY.md) · [Accessibility review](docs/reviews/ACCESSIBILITY_REVIEW_MODULE_45.md) · [Security review](docs/reviews/SECURITY_REVIEW_MODULE_44.md)

## License

Released under the [MIT License](LICENSE).
