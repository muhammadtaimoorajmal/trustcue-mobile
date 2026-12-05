# TrustCue Backend (`backend` Branch)

[![Backend CI](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml/badge.svg?branch=backend)](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/backend-ci.yml)
[![Live API](https://img.shields.io/badge/Live%20API-Render%20%2Fhealth-2ea44f?logo=render&logoColor=white)](https://trustcue-backend.onrender.com/health)
[![Python 3.13 · FastAPI](https://img.shields.io/badge/Python%203.13-FastAPI-009688?logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com/)
[![OpenAPI 3.1](https://img.shields.io/badge/OpenAPI-3.1-6BA539?logo=openapiinitiative&logoColor=white)](backend/contracts/openapi.yaml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

> Part of **TrustCue** — see the [project overview on `main`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main#readme) for screenshots, architecture, and the full four-branch guide.

Privacy-first FastAPI backend powering optional cloud scam-indicator analysis, persistent daily AI quotas, user profile/avatar management, and metadata-only cloud report synchronization for **TrustCue**.

---

## Architecture & Guarantees

- **Zero Unconsented Egress:** Requests reach this service only when an authenticated user triggers an explicit cloud action (AI analysis or opt-in cloud sync).
- **Protected AI Proxy & Evidence Grounding:** Invokes Groq Cloud LLM with untrusted XML framing, disabled tool calling, strict output schema validation, and exact UTF-16 substring grounding verification.
- **Persistent Quota Lifecycle:** Enforces per-user daily AI limits (`ai_usage_quotas` / `ai_quota_reservations`) with fail-closed PostgreSQL persistence and retryable HTTP 503 reporting on DB errors.
- **Privacy-Bounded Cloud Sync:** Stores only an explicit 6-key summary allowlist (`formatVersion`, `outcomeState`, `hasAiAnalysis`, `indicatorCount`, `categories`, `source`). Rejects raw text, excerpts, screenshots, and hashes; enforces deterministic conflict resolution, tombstone precedence, and post-purge resurrection prevention.
- **Account Offboarding & Cascade Erasure:** Supports client-initiated cloud purge (`DELETE /api/v1/sync/reports`) and full cascading account deletion (`DELETE /api/v1/account`) including private avatar object cleanup.
- **Production Target:** Deployed via Docker on Render (`https://trustcue-backend.onrender.com`) with `/health` and `/ready` probes.

---

## Documentation & Specifications

- [Detailed Backend Guide](backend/README.md)
- [OpenAPI 3.1.0 Contract](backend/contracts/openapi.yaml)
- [Backend Architecture](backend/docs/ARCHITECTURE.md)
- [Privacy & AI Safety](backend/docs/PRIVACY_AND_AI_SAFETY.md)
- [Database & Auth Design](backend/docs/DATABASE_AND_AUTH_DESIGN.md)
- [Cloud Services Setup Guide](backend/docs/SETUP_GUIDE.md)

---

## Verification

```bash
ruff check backend/src backend/tests
python -m openapi_spec_validator backend/contracts/openapi.yaml
pytest backend/tests -v
```

Automated verification runs in GitHub Actions (`.github/workflows/backend-ci.yml`) on every push to `backend`.  
Project-wide roadmap, changelog, and completion registers are maintained on the `frontend` branch and integrated on `main`.

---

## License

Released under the [MIT License](LICENSE).
