<p align="center">
  <img src="docs/assets/banner.svg" alt="TrustCue" width="100%">
</p>

<p align="center">
  <b>Check suspicious messages, screenshots, links and QR codes for scam indicators, privately, on your own phone.</b>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/muhammadtaimoorajmal/trustcue-mobile?style=flat-square&label=release&color=0A2540"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml"><img alt="App CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/frontend-ci.yml?branch=main&style=flat-square&label=app"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml"><img alt="Database CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/database-ci.yml?branch=main&style=flat-square&label=database"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-backend/actions/workflows/backend-ci.yml"><img alt="Backend CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-backend/backend-ci.yml?branch=main&style=flat-square&label=backend"></a>
  <img alt="Android 7.0+" src="https://img.shields.io/badge/android-7.0%2B-3DDC84?style=flat-square">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest/download/TrustCue-v1.0.3.apk"><img alt="Download the Android APK" src="https://img.shields.io/badge/Download%20APK-v1.0.3-00695C?style=for-the-badge&logo=android&logoColor=white"></a>
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#repository">Repository</a> ·
  <a href="#development">Development</a> ·
  <a href="#documentation">Documentation</a> ·
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-backend">Backend Repo</a>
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
    <td align="center"><img src="docs/assets/screenshots/privacy_review.png" width="185" alt="Privacy review"><br><sub>Privacy review</sub></td>
    <td align="center"><img src="docs/assets/screenshots/analysis_result_en.png" width="185" alt="Result summary"><br><sub>Result summary</sub></td>
    <td align="center"><img src="docs/assets/screenshots/evidence_trail.png" width="185" alt="Evidence"><br><sub>Evidence</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/assets/screenshots/home_ur.png" width="185" alt="Home in Urdu"><br><sub>Urdu, right to left</sub></td>
    <td align="center"><img src="docs/assets/screenshots/language_selector_ur.png" width="185" alt="Language selector"><br><sub>Language selector</sub></td>
    <td align="center"><img src="docs/assets/screenshots/input_options.png" width="185" alt="Input options"><br><sub>Input options</sub></td>
    <td align="center"><img src="docs/assets/screenshots/link_inspection.png" width="185" alt="Link inspection"><br><sub>Link inspection</sub></td>
  </tr>
</table>

## Installation

1. On an Android 7.0 or newer phone, open the [latest release](https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest).
2. Download **`TrustCue-v1.0.3.apk`** and open it. If Android asks, allow installs from your browser or file manager.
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
        API["FastAPI<br/>trustcue-backend (Render)"] --> DB[("PostgreSQL 17<br/>Supabase · RLS")]
        API --> LLM["LLM provider<br/>grounded output"]
    end
    UI -- "HTTPS, with consent" --> API
```

| Component | Repository | Technology | Responsibility |
| :--- | :--- | :--- | :--- |
| **Mobile app** | `trustcue-mobile` (`frontend/`) | Flutter, Dart, GetX, SQLite, ML Kit | Input, OCR, redaction, rule engine, evidence, history, export, localisation |
| **Database** | `trustcue-mobile` (`database/`) | Supabase PostgreSQL 17, Auth, Storage | Accounts and data isolated by row-level security; private avatar storage |
| **Local mirror** | `trustcue-mobile` (`database/`) | MariaDB with phpMyAdmin | Offline inspection copy of the schema with synthetic data |
| **Backend API** | [`trustcue-backend`](https://github.com/muhammadtaimoorajmal/trustcue-backend) | FastAPI, Python 3.13, Docker on Render | Consent-gated AI analysis, daily quotas, profiles, sync, account deletion |

## Repository

This repository tracks the Android client, database schema/RLS suite, and project documentation on a single `main` branch. The backend API is maintained in its own dedicated repository: **[`muhammadtaimoorajmal/trustcue-backend`](https://github.com/muhammadtaimoorajmal/trustcue-backend)**.

```text
trustcue-mobile/
├── frontend/     Flutter Android app (lib, test, integration_test, android)
├── database/     PostgreSQL migrations, RLS policies, SQL suites, MariaDB mirror
├── docs/         Architecture, data contracts, design, privacy, release notes
└── .github/      CI workflows (frontend-ci, database-ci), issue and PR templates
```

| Repository | Branch | Scope | Continuous integration |
| :--- | :--- | :--- | :--- |
| **`trustcue-mobile`** | `main` | Flutter Android app, database migrations & RLS suites, docs | App CI (`frontend-ci.yml`), Database CI (`database-ci.yml`) |
| [**`trustcue-backend`**](https://github.com/muhammadtaimoorajmal/trustcue-backend) | `main` | Standalone FastAPI service, OpenAPI contract, Docker & Render config | Backend CI (`backend-ci.yml`), container image (`backend-image.yml`) |

## Development

```bash
git clone https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
cd trustcue-mobile/frontend
flutter pub get
flutter test
flutter run
```

The app builds and runs without any backend. To enable the optional cloud features or inspect the database, see:

- [Backend API repository & setup guide](https://github.com/muhammadtaimoorajmal/trustcue-backend/blob/main/backend/docs/SETUP_GUIDE.md)
- [Database setup](database/docs/SETUP_AND_MIGRATION_GUIDE.md)
- [Development guide](docs/DEVELOPMENT.md), which also covers signed release builds

### Quality

| Area | Status |
| :--- | :--- |
| Mobile app | 1,191 tests passing; `flutter analyze` reports no issues |
| Database | 16 static checks; 10 PostgreSQL row-level-security suites |
| Backend API ([`trustcue-backend`](https://github.com/muhammadtaimoorajmal/trustcue-backend)) | 193 tests passing; Ruff clean; OpenAPI 3.1 contract valid |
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
