<p align="center">
  <img src="docs/assets/banner.svg" alt="TrustCue · Offline-First Scam Awareness" width="100%">
</p>

<h1 align="center">TrustCue</h1>

<p align="center">
  <b>Spot the signs of a scam before you reply, pay, or click.</b><br>
  An open-source, offline-first Android app that checks suspicious messages, screenshots, links and QR codes on your phone.
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/muhammadtaimoorajmal/trustcue-mobile?label=Release&color=00695C&logo=android&logoColor=white"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml"><img alt="Frontend CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml/badge.svg?branch=frontend"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml"><img alt="Backend CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml/badge.svg?branch=backend"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml"><img alt="Database CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml/badge.svg?branch=database"></a>
  <a href="https://trustcue-backend.onrender.com/health"><img alt="Live API" src="https://img.shields.io/badge/Live%20API-online-2ea44f?logo=render&logoColor=white"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-blue.svg"></a>
  <br>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white">
  <img alt="FastAPI" src="https://img.shields.io/badge/FastAPI-Python%203.13-009688?logo=fastapi&logoColor=white">
  <img alt="Supabase" src="https://img.shields.io/badge/Supabase-PostgreSQL%2017-3FCF8E?logo=supabase&logoColor=white">
  <img alt="Android 7.0+" src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white">
  <img alt="English and Urdu" src="https://img.shields.io/badge/UI-English%20%C2%B7%20%D8%A7%D8%B1%D8%AF%D9%88-00695C">
</p>

<p align="center">
  <a href="#-demo">Demo</a> ·
  <a href="#-features">Features</a> ·
  <a href="#-how-it-works">How it works</a> ·
  <a href="#-install">Install</a> ·
  <a href="#-architecture">Architecture</a> ·
  <a href="#-branches">Branches</a> ·
  <a href="#-quality">Quality</a> ·
  <a href="#-documentation">Docs</a>
</p>

---

TrustCue helps anyone look at a suspicious message calmly. Paste the text, share a screenshot, or scan a QR code, and TrustCue highlights the exact words that look like common scam tactics: urgency, requests for codes or passwords, prize claims, fake job offers, guaranteed returns and risky links.

- **Private by default.** Every core check runs on the phone. Nothing is uploaded, and no account is needed.
- **Indicators, not verdicts.** TrustCue never says a message is "safe" or "a scam". It shows the evidence and the safe next steps, so you decide.
- **For everyone.** English and Urdu with full right-to-left layout, TalkBack support, 200% text size and high-contrast themes.

## 🎬 Demo

<p align="center">
  <img src="docs/assets/demo/splash.gif" width="240" alt="Animated splash screen opening into the home screen">
  &nbsp;&nbsp;
  <img src="docs/assets/demo/analysis.gif" width="240" alt="Checking a message and reading the highlighted evidence">
  &nbsp;&nbsp;
  <img src="docs/assets/demo/urdu.gif" width="240" alt="Switching the interface to Urdu, right to left">
</p>
<p align="center"><sub>Animated splash · checking a message · English and Urdu (right to left). Recorded on a physical Android phone.</sub></p>

## ✨ Features

<table>
  <tr>
    <td width="33%" valign="top"><h4>🔍 Four ways to check</h4>Paste text, share from any app, pick a screenshot (on-device OCR), or scan a QR code. Links are inspected offline and never opened.</td>
    <td width="33%" valign="top"><h4>🧠 10-rule local engine</h4>Deterministic rules for urgency, credential and one-time-code requests, impersonation, payments, prizes, jobs, investments, account threats and risky links.</td>
    <td width="33%" valign="top"><h4>🖍️ Evidence trail</h4>Each indicator highlights the exact words behind it, with plain-language guidance on what to do next.</td>
  </tr>
  <tr>
    <td valign="top"><h4>🛡️ Privacy review gate</h4>Card numbers, one-time codes, phone numbers and emails are detected and redacted before any optional upload.</td>
    <td valign="top"><h4>☁️ Optional Cloud AI</h4>With your consent, a second opinion from an AI model whose every claim must quote the original message exactly.</td>
    <td valign="top"><h4>🗂️ History and exports</h4>Searchable local history, filters, bulk delete, and privacy-reviewed <code>.txt</code> / <code>.pdf</code> reports.</td>
  </tr>
  <tr>
    <td valign="top"><h4>🔄 Metadata-only sync</h4>Optional account sync stores only a 6-field summary, never message text or images. Purge or delete your account at any time.</td>
    <td valign="top"><h4>🌐 English · اردو</h4>A full Urdu interface with right-to-left layout, and safe left-to-right display of emails, IDs and links.</td>
    <td valign="top"><h4>♿ Accessible</h4>TalkBack labels, 200% font scale without overflow, WCAG AAA high-contrast themes, 48 dp touch targets and reduced motion.</td>
  </tr>
</table>

## 📱 Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/assets/screenshots/home_en.png" width="190" alt="Home screen in English"><br><sub>Home · English</sub></td>
    <td align="center"><img src="docs/assets/screenshots/home_ur.png" width="190" alt="Home screen in Urdu, right to left"><br><sub>Home · اردو</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen2_privacy_review.png" width="190" alt="Privacy review before analysis"><br><sub>Privacy review</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen3_analysis_results.png" width="190" alt="Analysis results with highlighted evidence"><br><sub>Evidence trail</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/store_assets/screenshots/screen1_home_dashboard.png" width="190" alt="Home dashboard"><br><sub>Home dashboard</sub></td>
    <td align="center"><img src="docs/assets/screenshots/language_selector_ur.png" width="190" alt="Language selector in Urdu"><br><sub>Language selector</sub></td>
    <td align="center"><img src="docs/assets/screenshots/analysis_result_en.png" width="190" alt="On-device analysis result"><br><sub>On-device result</sub></td>
    <td align="center"><img src="docs/store_assets/screenshots/screen4_evidence_export.png" width="190" alt="Privacy-reviewed report export"><br><sub>Report export</sub></td>
  </tr>
</table>

## ⚙️ How it works

```mermaid
flowchart LR
    A["📥 Input<br/>text · share · screenshot · QR"] --> B["🔤 On-device OCR<br/>and QR decoding"]
    B --> C["🛡️ Privacy review<br/>redact PII"]
    C --> D["🧠 10-rule engine<br/>on the phone"]
    D --> E["🖍️ Evidence trail<br/>and safe next steps"]
    E --> F["🗂️ Local history<br/>and exports"]
    C -. "optional, with consent" .-> G["☁️ Cloud AI<br/>grounded in the original text"]
    G -.-> E
```

## 📦 Install

1. Open the [latest release](https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/latest) on an Android 7.0 (API 24) or newer phone.
2. Download `TrustCue-v1.0.2.apk` and open it. Allow installs from your browser or file manager if Android asks.
3. Optionally, check the file against the SHA-256 hash published with the release.

The app works fully offline. Signing in is only needed for the optional Cloud AI and sync features.

### Build from source

```bash
git clone https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
cd trustcue-mobile/frontend
flutter pub get
flutter test        # unit, widget and integration suites
flutter run         # runs fully offline; no account or backend needed
```

Optional cloud features need a Supabase project and the FastAPI backend. See the [backend setup guide](https://github.com/muhammadtaimoorajmal/trustcue-mobile/blob/main/backend/docs/SETUP_GUIDE.md), the [database guide](https://github.com/muhammadtaimoorajmal/trustcue-mobile/blob/main/database/docs/SETUP_AND_MIGRATION_GUIDE.md) and [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for signed release builds and device testing.

## 🏗️ Architecture

```mermaid
flowchart LR
    subgraph Phone["📱 Android phone (offline-first)"]
        UI["Flutter UI<br/>GetX · English/Urdu"] --> Engine["Local engine<br/>OCR · QR · 10 rules"]
        Engine --> SQLite[("SQLite<br/>history")]
    end
    subgraph Cloud["☁️ Optional, consent-gated cloud"]
        API["FastAPI on Render<br/>/health · /ready"] --> DB[("Supabase PostgreSQL 17<br/>RLS · Auth · Storage")]
        API --> LLM["Groq LLM<br/>grounded output"]
    end
    UI -- "HTTPS, opt-in" --> API
```

| Layer | Technology | Responsibility |
| :--- | :--- | :--- |
| **Mobile client** | Flutter · Dart · GetX · SQLite · ML Kit | Text, screenshot, link and QR intake; PII redaction; 10-rule engine; evidence highlighting; history and exports; English and Urdu |
| **Cloud API** *(optional)* | FastAPI · Python 3.13 · Docker on Render | Consent-gated Cloud AI with exact evidence grounding, daily quotas, profile and avatar, metadata-only sync, account deletion |
| **Data and auth** *(optional)* | Supabase PostgreSQL 17 · Auth · Storage | Accounts, row-level-security tables, private avatars bucket, durable quota reservations |
| **Local mirror** | XAMPP MariaDB · phpMyAdmin | Offline inspection copy of the cloud schema with synthetic seed data |

## 🌿 Branches

| Branch | Contents | CI |
| :--- | :--- | :--- |
| [`main`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main) | Integrated release: `frontend/`, `backend/`, `database/` and `docs/` | All three workflows |
| [`frontend`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/frontend) | Flutter Android client, project documentation and verification evidence | `frontend-ci.yml`: format, analyze, tests, debug APK |
| [`backend`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/backend) | FastAPI service, OpenAPI contract, Dockerfile and `render.yaml` | `backend-ci.yml`: Ruff, OpenAPI, Pytest |
| [`database`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/database) | PostgreSQL migrations `00001`–`00010`, RLS policies, SQL suites, MariaDB mirror | `database-ci.yml`: static checks and a PostgreSQL 16 RLS suite |

Work happens on `frontend`, `backend` and `database`; each is merged into `main` for a release.

### Repository structure (`main`)

```text
trustcue-mobile/
├── .github/            # CI workflows (frontend, backend, database), issue and PR templates
├── frontend/           # Flutter Android client: lib/, test/, integration_test/, android/, scripts/
├── backend/            # FastAPI service: src/, tests/, contracts/openapi.yaml, docs/
├── database/           # PostgreSQL migrations 00001–00010, RLS policies, SQL suites, MariaDB mirror
├── docs/               # Architecture, contracts, design, privacy, reviews, release, evidence
├── Dockerfile · render.yaml · Procfile · .python-version   # Render deployment of the backend
└── README.md · CHANGELOG.md · LICENSE · CONTRIBUTING.md · SECURITY.md · CODE_OF_CONDUCT.md
```

## ✅ Quality

| Check | Result |
| :--- | :--- |
| Flutter tests (unit, widget, integration) | **1,191** passing · `flutter analyze` 0 issues · `dart format` clean |
| Backend tests | **193** Pytest passing · Ruff clean · OpenAPI 3.1 valid |
| Database tests | **16** static schema and policy checks · **10** PostgreSQL RLS suites |
| On-device OCR accuracy | **98.96%** character accuracy on 19 real-world screenshots |
| Release cold launch | **1,414 ms** on a physical Android phone |
| Release build | R8-shrunk, v2-signed APK and AAB |

## 🔒 Privacy principles

- Core analysis runs entirely on the device. Nothing leaves the phone unless you ask for Cloud AI or turn on sync.
- A review gate catches card numbers, one-time codes, phone numbers and emails before any optional upload.
- Sync stores a 6-field summary only: never message text, excerpts or screenshots.
- Backups and device-to-device transfer of app data are disabled, and cleartext network traffic is blocked.

Read the [Privacy Policy](docs/privacy/PRIVACY_POLICY.md) and [Account Deletion](docs/privacy/ACCOUNT_DELETION.md) pages.

## 📚 Documentation

| Topic | Documents |
| :--- | :--- |
| Design | [Architecture](docs/ARCHITECTURE.md) · [Data contracts](docs/DATA_CONTRACTS.md) · [Design specification](docs/DESIGN_SPEC.md) · [Brand board](docs/design/brand_board.svg) |
| Development | [Development and device testing](docs/DEVELOPMENT.md) · [Roadmap](docs/ROADMAP.md) · [Project state](docs/PROJECT_STATE.md) · [Module log](docs/MODULE_LOG.md) |
| Reviews | [Security](docs/reviews/SECURITY_REVIEW_MODULE_44.md) · [Accessibility](docs/reviews/ACCESSIBILITY_REVIEW_MODULE_45.md) · [Performance](docs/reviews/E2E_AND_PERFORMANCE_MODULE_46.md) · [Completion register](docs/COMPLETION_REGISTER.md) |
| Release | [Changelog](CHANGELOG.md) · [Release configuration](docs/release/RELEASE_CONFIGURATION_MODULE_48.md) · [Store listing](docs/release/PLAY_STORE_LISTING_MODULE_49.md) · [Data safety](docs/release/DATA_SAFETY_AND_DISCLOSURES_MODULE_49.md) |
| Community | [Contributing](CONTRIBUTING.md) · [Security policy](SECURITY.md) · [Code of conduct](CODE_OF_CONDUCT.md) |

## 🤝 Contributing

Bug reports and ideas are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first, and report security problems privately as described in [SECURITY.md](SECURITY.md).

## 📄 License

TrustCue is open-source software released under the [MIT License](LICENSE).

<p align="center"><sub>Built with Flutter, FastAPI and Supabase · Made to help people pause before they reply.</sub></p>
