# TrustCue

<p align="center">
  <img src="docs/assets/banner.svg" alt="TrustCue · Offline-First Scam Awareness" width="100%">
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml"><img alt="Frontend CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/frontend-ci.yml/badge.svg?branch=main"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml"><img alt="Backend CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml/badge.svg?branch=main"></a>
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml"><img alt="Database CI" src="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml/badge.svg?branch=main"></a>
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

## Repository Structure

```text
trustcue-mobile/  (main)
├── .github/workflows/
│   ├── frontend-ci.yml        # dart format · flutter analyze · flutter test · debug APK
│   ├── backend-ci.yml         # ruff · OpenAPI 3.1 validation · pytest
│   └── database-ci.yml        # static schema checks · postgres:16-alpine RLS suites
├── frontend/                  # Flutter Android client (lib/, test/, integration_test/, android/, scripts/)
├── backend/                   # FastAPI service (src/, tests/, contracts/openapi.yaml, docs/)
├── database/                  # PostgreSQL migrations 00001–00010, RLS policies, SQL suites, MariaDB mirror
├── docs/                      # Architecture, data contracts, design, privacy, evidence, assets
├── Dockerfile · render.yaml · Procfile · .python-version · .dockerignore   # Render deployment
├── CHANGELOG.md · AGENTS.md · LICENSE
└── README.md
```

---

## Quick Start

### 1. Android app (offline-first)

```bash
git clone https://github.com/muhammadtaimoorajmal/trustcue-mobile.git
cd trustcue-mobile/frontend
flutter pub get
flutter test             # unit + widget suites
flutter run              # runs fully offline; no account or backend needed
```

Signed release build and install on a connected phone (Windows PowerShell):

```powershell
cd frontend
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_release.ps1 -Install
```

### 2. FastAPI backend (optional Cloud AI and sync)

```bash
python -m venv .venv && . .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r backend/requirements-dev.txt
pytest backend/tests
uvicorn backend.src.trustcue_backend.main:app --host 127.0.0.1 --port 8000
```

Configuration and secrets are described in [backend/docs/SETUP_GUIDE.md](backend/docs/SETUP_GUIDE.md). The hosted instance answers at [`/health`](https://trustcue-backend.onrender.com/health) and [`/ready`](https://trustcue-backend.onrender.com/ready).

### 3. Database (Supabase PostgreSQL or local XAMPP mirror)

- **Supabase / PostgreSQL:** apply `database/migrations/00001`–`00010` in order — see [database/docs/SETUP_AND_MIGRATION_GUIDE.md](database/docs/SETUP_AND_MIGRATION_GUIDE.md).
- **Local XAMPP MariaDB / phpMyAdmin:** import [`database/mysql_phpmyadmin/trustcue_phpmyadmin.sql`](database/mysql_phpmyadmin/trustcue_phpmyadmin.sql) — see [database/docs/PHPMYADMIN_AND_DBEAVER_GUIDE.md](database/docs/PHPMYADMIN_AND_DBEAVER_GUIDE.md).
- **Static checks:** `python -m unittest discover database/tests`

---

## Privacy Principles

- Core analysis runs entirely on the device; nothing is uploaded unless you explicitly request Cloud AI or turn on sync.
- A PII redaction gate reviews card numbers, one-time codes, phone numbers, and emails before any optional upload.
- Cloud sync stores only a 6-key metadata summary — never message text, excerpts, or screenshots.
- Results are indicators, not verdicts: TrustCue never claims a message is guaranteed safe or fraudulent.

See the [Privacy Policy](docs/privacy/PRIVACY_POLICY.md) and [Account Deletion](docs/privacy/ACCOUNT_DELETION.md) pages.

---

## Documentation

- [Contributing](CONTRIBUTING.md) · [Security Policy](SECURITY.md) · [Code of Conduct](CODE_OF_CONDUCT.md)
- [Changelog](CHANGELOG.md) · [Completion Register](docs/COMPLETION_REGISTER.md) · [Roadmap](docs/ROADMAP.md)
- [Architecture](docs/ARCHITECTURE.md) · [Data Contracts](docs/DATA_CONTRACTS.md) · [Design Specification](docs/DESIGN_SPEC.md)
- [Backend Guide](backend/README.md) · [OpenAPI Contract](backend/contracts/openapi.yaml) · [Database Architecture](database/docs/ARCHITECTURE.md)

---

## License

TrustCue is open-source software released under the [MIT License](LICENSE).
