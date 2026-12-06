<p align="center"><img src="https://raw.githubusercontent.com/muhammadtaimoorajmal/trustcue-mobile/main/docs/assets/banner.svg" alt="TrustCue · Offline-First Scam Awareness" width="100%"></p>

# TrustCue Database

<p align="center"><b>PostgreSQL migrations, row-level security policies and SQL test suites for TrustCue.</b><br><a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main">Overview</a> · <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/frontend">Android app</a> · <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/backend">Backend API</a> · <b>Database</b></p>

[![Database CI](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml/badge.svg?branch=database)](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml)
[![PostgreSQL 16/17 RLS](https://img.shields.io/badge/PostgreSQL%2016%2F17-RLS%20enforced-336791?logo=postgresql&logoColor=white)](database/docs/ARCHITECTURE.md)
[![Migrations](https://img.shields.io/badge/Migrations-10-informational)](database/migrations)
[![MariaDB Mirror](https://img.shields.io/badge/MariaDB-phpMyAdmin%20mirror-003545?logo=mariadb&logoColor=white)](database/mysql_phpmyadmin/trustcue_phpmyadmin.sql)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

> Part of **TrustCue** — see the [project overview on `main`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main#readme) for screenshots, architecture, and the full four-branch guide.

This repository worktree contains the versioned PostgreSQL migrations, Row Level Security (RLS) policies, test fixtures, and regression test suites for the **TrustCue** platform.

---

## Repository Structure

```text
trustcue-database/
├── .github/
│   └── workflows/
│       └── database-ci.yml                       # PostgreSQL 16 CI workflow for automated migration & RLS testing
├── database/
│   ├── docs/
│   │   ├── ARCHITECTURE.md                       # ER diagram, permission matrix, and privacy invariants
│   │   ├── PHPMYADMIN_AND_DBEAVER_GUIDE.md       # Local XAMPP phpMyAdmin, DBeaver SSL (.crt/.pem) & Supabase guide
│   │   ├── SETUP_AND_MIGRATION_GUIDE.md          # Step-by-step migration application guide
│   │   └── SUPABASE_PRODUCTION_SCHEMA_AND_SECURITY_EVIDENCE.md
│   ├── mysql_phpmyadmin/
│   │   └── trustcue_phpmyadmin.sql               # Local XAMPP MariaDB / phpMyAdmin mirror schema & synthetic seeds
│   ├── migrations/
│   │   ├── 00001_create_profiles.sql             # public.profiles table & boundaries
│   │   ├── 00002_create_ai_usage_quotas.sql      # public.ai_usage_quotas rate limiting datastore
│   │   ├── 00003_create_synced_reports.sql       # public.synced_reports opt-in cloud backups
│   │   ├── 00004_create_rls_and_policies.sql     # RLS enablement, role grants & policies
│   │   ├── 00005_create_auth_trigger.sql         # Trigger provisioning profiles on auth.users signup
│   │   ├── 00006_create_quota_reservation.sql    # Server-side atomic quota reservation & profile recovery
│   │   ├── 00007_enforce_sync_opt_in.sql         # Sync opt-in write checks & purge RPC
│   │   ├── 00008_harden_sync_purge_and_allowlist.sql # Monotonic sync generation, dual auth purge & allowlist
│   │   ├── 00009_create_avatar_storage_and_profile_field.sql # profiles.avatar_path & private avatars bucket RLS
│   │   ├── 00010_create_durable_quota_reservations.sql # ai_quota_reservations table, v2 RPCs & safe reaper
│   │   └── HOSTED_MIGRATIONS_00009_00010.sql     # Consolidated idempotent script for Supabase Studio SQL Editor
│   ├── seeds/
│   │   └── 001_synthetic_test_seeds.sql          # Synthetic test seed data for test environments
│   ├── tests/
│   │   ├── fixtures/
│   │   │   └── test_auth_compat.sql              # PostgreSQL auth schema compatibility simulator
│   │   ├── sql/
│   │   │   ├── 01_test_profiles_rls.sql          # Profiles RLS and boundary regression tests
│   │   │   ├── 02_test_quotas_isolation.sql      # Quota read-only isolation regression tests
│   │   │   ├── 03_test_reports_sync_rls.sql      # Synced reports RLS & tombstone regression tests
│   │   │   ├── 04_test_cascade_deletion.sql      # ON DELETE CASCADE integrity regression tests
│   │   │   ├── 05_test_quota_reservation.sql     # Atomic reservation & release regression tests
│   │   │   ├── 06_test_sync_opt_in_rls.sql       # Sync opt-in RLS and purge tests
│   │   │   ├── 07_test_sync_purge_and_allowlist.sql # Sync purge hardening, generation increment & allowlist
│   │   │   ├── 08_test_concurrent_upload_purge.sql  # Concurrent upload/purge serialization regression test
│   │   │   ├── 09_test_avatar_storage_rls.sql    # Private avatars storage bucket RLS regression test
│   │   │   └── 10_test_durable_quota_reservations.sql # v2 reservation lifecycle & safe reaper regression test
│   │   └── test_static_schema.py                 # Offline Python static schema and policy test suite (16 tests)
│   └── pyproject.toml
├── .gitignore
├── LICENSE
└── README.md
```

---

## Security & Privacy Invariants

1. **Local-First Privacy**: No raw conversation text, user messages, evidence excerpts, or message hashes are stored in the database.
2. **Quota Tamper Protection**: Authenticated clients are strictly denied write privileges (`INSERT`, `UPDATE`, `DELETE`) on `ai_usage_quotas`. Only the trusted backend service role can execute atomic reservation (`reserve_ai_quota`) and release functions.
3. **Payload Boundaries**: Synced reports are strictly bounded to 500 KB per report and require explicit opt-in (`profiles.sync_enabled = true`).
4. **Row Level Security**: RLS is enabled and forced on all tables. Role isolation prevents cross-tenant data leaks.
5. **Clean Account Erasure**: Deleting a user in `auth.users` cleanly cascades to all child tables, leaving 0 orphan records.

---

## Verification

### Local Static Validation
Run the static verification suite using Python:
```bash
python -m unittest discover database/tests
```

### PostgreSQL 16 CI Execution
Continuous integration runs on GitHub Actions using a real `postgres:16-alpine` service container. It applies all migrations sequentially, injects synthetic seeds, and executes all SQL test suites to verify genuine PostgreSQL RLS enforcement.

For local execution with Docker or PostgreSQL, refer to [database/docs/SETUP_AND_MIGRATION_GUIDE.md](database/docs/SETUP_AND_MIGRATION_GUIDE.md).

---

## License

Released under the [MIT License](LICENSE).