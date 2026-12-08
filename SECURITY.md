# Security Policy

## Supported versions

| Version | Supported |
| :--- | :--- |
| 1.0.x | Yes |
| < 1.0 | No |

## Reporting a vulnerability

Please **do not** open a public issue for security problems. Report them privately through GitHub's
[private vulnerability reporting](https://github.com/muhammadtaimoorajmal/trustcue-mobile/security/advisories/new)
(for backend API vulnerabilities, report in [`trustcue-backend`](https://github.com/muhammadtaimoorajmal/trustcue-backend/security/advisories/new)).

Include the affected component (`frontend` or `database`), the version or commit, steps to reproduce, and the impact you observed. You can expect an acknowledgement within 7 days.

## Scope

In scope: the Android app (`frontend/`), the database migrations and RLS policies (`database/`), and the release build pipeline.

Out of scope: the standalone FastAPI backend service ([`trustcue-backend`](https://github.com/muhammadtaimoorajmal/trustcue-backend)) and third-party services (Render, Supabase, Groq, Google ML Kit) except where TrustCue configures them incorrectly.

## Design safeguards

- Core analysis runs on the device; cloud requests require an explicit user action and an authenticated account.
- A PII redaction gate reviews sensitive details before any optional upload.
- Row Level Security isolates every user's cloud rows; clients never ship service-role credentials.
- Android backups and device-to-device transfer of app data are disabled, and cleartext traffic is blocked.
