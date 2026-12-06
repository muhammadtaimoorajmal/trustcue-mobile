<p align="center">
  <img src="docs/assets/banner.svg" alt="TrustCue" width="100%">
</p>

<p align="center">
  <b>Check suspicious messages, screenshots, links and QR codes for scam indicators, privately, on your own phone.</b>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/muhammadtaimoorajmal/trustcue-mobile?style=flat-square&label=release&color=0A2540"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml"><img alt="App CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/frontend-ci.yml?branch=frontend&style=flat-square&label=app"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml"><img alt="Backend CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/backend-ci.yml?branch=backend&style=flat-square&label=backend"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml"><img alt="Database CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/database-ci.yml?branch=database&style=flat-square&label=database"></a>
  <img alt="Android 7.0+" src="https://img.shields.io/badge/android-7.0%2B-3DDC84?style=flat-square">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest/download/TrustCue-v1.0.2.apk"><img alt="Download the Android APK" src="https://img.shields.io/badge/Download%20APK-v1.0.2-00695C?style=for-the-badge&logo=android&logoColor=white"></a>
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#repository">Repository</a> ·
  <a href="#development">Development</a> ·
  <a href="#documentation">Documentation</a>
</p>

---

## Overview

Scam messages imitate banks, couriers, employers and government offices. They create false urgency and ask for one-time codes, passwords or payments. TrustCue gives people a calm, private way to check such a message before they reply, pay or click.

You paste the text, share a screenshot or pick a QR code. TrustCue then shows the exact words that match common scam tactics, explains why each one matters, and suggests a safe way to verify the sender.

| Principle | What it means |
| :--- | :--- |
| **Private by default** | Every core check runs on the device. No account and no network connection are required. |
| **Evidence, not verdicts** | TrustCue never labels a message "safe" or "a scam". It shows indicators and the words behind them, so you decide. |
| **Accessible to everyone** | English and Urdu with right-to-left layout, TalkBack support, 200% text size and high-contrast themes. |

<p align="center">
  <img src="docs/assets/demo/analysis.gif" width="250" alt="Checking a message and reviewing the highlighted evidence">
  &nbsp;&nbsp;&nbsp;
  <img src="docs/assets/demo/urdu.gif" width="250" alt="Switching the interface to Urdu">
</p>
<p align="center"><sub>Checking a message on a physical Android phone, and switching the interface to Urdu.</sub></p>

## Features

**Input**
- Paste text, or share text and images directly from any app.
- Read text from screenshots with on-device OCR (Google ML Kit).
- Inspect web links and decode QR codes without opening them.

**Analysis**
- Ten deterministic on-device rules cover these indicators:
  - urgency
  - credential and one-time-code requests
  - impersonation
  - payment requests
  - prize claims
  - job offers that ask for a fee
  - guaranteed investment returns
  - account threats
  - risky link structure
- An evidence trail highlights the exact words behind every indicator and explains what the check cannot establish.
- Optional Cloud AI gives a second opinion, only with your consent. Every claim it makes must quote the original message word for word.

**Privacy and data**
- A review step detects card numbers, one-time codes, phone numbers and email addresses, and redacts them before any optional upload.
- Local history is searchable and filterable and supports bulk delete. Reports export as `.txt` or `.pdf`.
- The Privacy Center sets retention periods and wipes data by scope. With an optional account, only a short summary of each report syncs, never the message text, and you can delete the account permanently.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/assets/screenshots/home_en.png" width="185" alt="Home"><br><sub>Home</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen2_privacy_review.png" width="185" alt="Privacy review"><br><sub>Privacy review</sub></td>
    <td align="center"><img src="docs/assets/screenshots/analysis_result_en.png" width="185" alt="Result summary"><br><sub>Result summary</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen3_analysis_results.png" width="185" alt="Evidence"><br><sub>Evidence</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/assets/screenshots/home_ur.png" width="185" alt="Home in Urdu"><br><sub>Urdu, right to left</sub></td>
    <td align="center"><img src="docs/assets/screenshots/language_selector_ur.png" width="185" alt="Language selector"><br><sub>Language selector</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen1_home_dashboard.png" width="185" alt="Input options"><br><sub>Input options</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen4_evidence_export.png" width="185" alt="Report export"><br><sub>Report export</sub></td>
  </tr>
</table>

## Installation

1. On an Android 7.0 or newer phone, open the [latest release](https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest).
2. Download **`TrustCue-v1.0.2.apk`** and open it. If Android asks, allow installs from your browser or file manager.
3. Optional: compare the file's SHA-256 hash with the `.sha256` file published alongside it.

The app works fully offline. An account is needed only for the optional Cloud AI and sync features.

## Architecture

```mermaid
flowchart LR
    subgraph Device["Android device (offline-first)"]
        UI["Flutter UI<br/>English · Urdu"] --> Engine["Local engine<br/>OCR · QR · 10 rules"]
        Engine --> Store[("SQLite<br/>history")]
    end
    subgraph Cloud["Optional cloud services"]
        API["FastAPI<br/>Render"] --> DB[("PostgreSQL 17<br/>Supabase · RLS")]
        API --> LLM["LLM provider<br/>grounded output"]
    end
    UI -- "HTTPS, with consent" --> API
```

| Component | Technology | Responsibility |
| :--- | :--- | :--- |
| Mobile app | Flutter, Dart, GetX, SQLite, ML Kit | Input, OCR, redaction, rule engine, evidence, history, export, localisation |
| Backend API | FastAPI, Python 3.13, Docker on Render | Consent-gated AI analysis, daily quotas, profiles, sync, account deletion |
| Database | Supabase PostgreSQL 17, Auth, Storage | Accounts and data isolated by row-level security; private avatar storage |
| Local mirror | MariaDB with phpMyAdmin | Offline inspection copy of the schema with synthetic data |

## Repository

The app, the backend and the database each have their own branch and CI workflow. The `main` branch combines all three for each release.

| Branch | Contents | Continuous integration |
| :--- | :--- | :--- |
| [`main`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main) | Integrated release of all components | All workflows |
| [`frontend`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/frontend) | Flutter Android app and project documentation | Format, analyze, tests, APK build |
| [`backend`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/backend) | FastAPI service, OpenAPI contract, Docker and Render configuration | Ruff, OpenAPI validation, Pytest, container image |
| [`database`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/database) | PostgreSQL migrations, row-level security, SQL test suites, MariaDB mirror | Static checks, PostgreSQL RLS suites |

```text
trustcue-mobile/
├── frontend/     Flutter Android app (lib, test, integration_test, android)
├── backend/      FastAPI service (src, tests, contracts, docs)
├── database/     Migrations, policies, SQL suites, MariaDB mirror
├── docs/         Architecture, data contracts, design, privacy, release notes
└── .github/      CI workflows, issue and pull request templates
```

## Development

```bash
git clone https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
cd trustcue-mobile/frontend
flutter pub get
flutter test
flutter run
```

The app builds and runs without any backend. To enable the cloud features, see:

- [Backend setup](backend/docs/SETUP_GUIDE.md)
- [Database setup](database/docs/SETUP_AND_MIGRATION_GUIDE.md)
- [Development guide](docs/DEVELOPMENT.md), which also covers signed release builds

### Quality

| Area | Status |
| :--- | :--- |
| Mobile app | 1,191 tests passing; `flutter analyze` reports no issues |
| Backend | 193 tests passing; Ruff clean; OpenAPI 3.1 contract valid |
| Database | 16 static checks; 10 PostgreSQL row-level-security suites |
| OCR accuracy | 98.96% of characters read correctly across 19 real screenshots |
| Startup | 1,414 ms cold launch of the release build |

## Documentation

| Topic | Documents |
| :--- | :--- |
| Design | [Architecture](docs/ARCHITECTURE.md) · [Data contracts](docs/DATA_CONTRACTS.md) · [Design specification](docs/DESIGN_SPEC.md) |
| Privacy | [Privacy policy](docs/privacy/PRIVACY_POLICY.md) · [Account deletion](docs/privacy/ACCOUNT_DELETION.md) |
| Reviews | [Security](docs/reviews/SECURITY_REVIEW_MODULE_44.md) · [Accessibility](docs/reviews/ACCESSIBILITY_REVIEW_MODULE_45.md) · [Performance](docs/reviews/E2E_AND_PERFORMANCE_MODULE_46.md) |
| Releases | [Changelog](CHANGELOG.md) · [Release configuration](docs/release/RELEASE_CONFIGURATION_MODULE_48.md) |

## Contributing

Issues and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) first. Report security problems privately, as described in [SECURITY.md](SECURITY.md).

## License

Released under the [MIT License](LICENSE).
