# Changelog

All notable changes to TrustCue are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.3] - 2026-12-06

### Changed
- Refreshed visual design across the app: a cooler neutral palette, deeper dark mode, heavier headline typography, borderless 20 dp cards with hairline outlines, 52 dp rounded buttons, filled text fields, and consistent dialogs, sheets, menus, snackbars and tooltips.
- Redesigned Home with a gradient introduction panel and colour-coded input cards (message, screenshot, link or QR), with the primary action emphasised.
- Splash screen now uses a full-bleed brand gradient. High-contrast mode keeps solid surfaces.

## [1.0.2] - 2026-12-06

### Fixed
- Urdu now covers every screen: 347 previously hard-coded labels on the results, link and QR, screenshot, privacy, history, export, sharing and account screens are translated.
- Removed the duplicate Language entry from the Home overflow menu; the app bar Language button remains.
- The link inspector no longer shows a green check for openable links. It now says the link was inspected, not opened, and should only be opened if the sender is trusted.

### Changed
- Project documentation reorganised: review documents moved to `docs/reviews/`, release documents to `docs/release/`, and developer checks to `docs/DEVELOPMENT.md`.
- README rewritten with animated demos, a feature overview and architecture diagrams.
- Roadmap, completion register and project state now record that development is complete at v1.0.1.

## [1.0.1] - 2026-12-05

### Fixed
- Version metadata now matches the published release: the Android app reports `1.0.1` (version code 2), and the backend `/health` probe and database tooling package report `1.0.1` instead of the pre-release `0.1.0`.

### Changed
- Neutral wording for an archived documentation entry in the completion register.

## [1.0.0] - 2026-12-05

First public release of TrustCue, an open-source, offline-first Android app that helps people inspect suspicious messages, screenshots, links, and QR codes for scam indicators. Results are presented as indicators, never as verdicts.

### Added

#### Core client and local analysis (Phases 1–6)
- Flutter/Dart Android client with first-run onboarding, safe-use guidance, and an in-app user guide.
- Message text intake with 10,000-character / 40,000-byte validation and single-item `ACTION_SEND` share intake.
- Screenshot intake through the Android Photo Picker with on-device Google ML Kit Latin OCR (98.96% character accuracy across a 19-image real-world corpus).
- Offline URL, IP, and QR code inspection that never visits the destination.
- Deterministic 10-rule local heuristics engine with uncertainty-preserving synthesis and interactive evidence-span highlighting.
- PII redaction gate (`LocalSensitiveDataDetector`) for Luhn-valid card numbers, one-time codes, phone numbers, and emails, plus a visual redaction span tool.
- Local SQLite report history with full-text search, filters, pagination, and batch ACID deletion.
- Privacy-reviewed `.txt` and `.pdf` report exports with short-lived export storage leases.

#### Cloud services (Phase 7)
- FastAPI backend deployed on Render with `/health` and `/ready` probes and an OpenAPI 3.1 contract.
- Optional Cloud AI analysis with untrusted-input framing, strict output schema validation, and exact evidence grounding.
- Supabase PostgreSQL 17.11 and Supabase Auth: verified accounts, password recovery, profile editing, and private avatar storage.
- Durable daily AI quota reservations with fail-closed error handling.
- Opt-in, metadata-only cross-device sync bounded to a 6-key summary allowlist, with deterministic conflict resolution and tombstone precedence.
- Client-initiated cloud purge and permanent account deletion with cascading erasure.

#### Data controls and hardening (Phase 8)
- Privacy Center retention automation (30/60/90 days), cache cleanup, and guest-scoped wipes.
- 1,000+ report SQLite stress coverage and History multi-select deletion.
- Local XAMPP MariaDB / phpMyAdmin mirror of the cloud schema for offline inspection.
- Android manifest lockdown: backups and device-to-device transfer excluded, cleartext traffic disabled.

#### Accessibility, localization and polish (Phase 9)
- TalkBack semantics audit: headings, live regions, and labeled controls.
- 200% font-scale layouts without overflow, and reduce-motion-aware transitions.
- WCAG AAA high-contrast light and dark themes and 48×48 dp minimum touch targets.
- Two-language interface (English and Urdu) with right-to-left layout and left-to-right isolation for emails, IDs, URLs, and redaction tags.
- Reliable profile photo editing: bounded picker decoding, aspect-ratio-preserving sanitization, loading states, and cache eviction.
- Branded animated splash screen with a silent, opt-out-safe backend warm-up ping.

#### Release engineering
- R8 code and resource shrinking and a reproducible signed release pipeline (`frontend/scripts/build_release.ps1`) producing APK and AAB artifacts.
- Store assets, Privacy Policy, and Account Deletion pages.
- GitHub Actions CI for each component: `frontend-ci.yml`, `backend-ci.yml`, and `database-ci.yml`.

### Verified
- 1,191 Flutter unit, widget, and integration tests; `flutter analyze` and `dart format` clean.
- 193 backend Pytest tests, Ruff lint, and OpenAPI validation.
- 16 static database schema/policy tests, plus 10 PostgreSQL RLS SQL suites against a live `postgres:16-alpine` service.
- Signed release APK cold-launched on a physical Android device in 1,414 ms.

[Unreleased]: https://github.com/muhammadtaimoorajmal/trustcue-mobile/compare/v1.0.3...HEAD
[1.0.3]: https://github.com/muhammadtaimoorajmal/trustcue-mobile/compare/v1.0.2...v1.0.3
[1.0.2]: https://github.com/muhammadtaimoorajmal/trustcue-mobile/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/muhammadtaimoorajmal/trustcue-mobile/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/muhammadtaimoorajmal/trustcue-mobile/releases/tag/v1.0.0
