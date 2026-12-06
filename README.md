<p align="center"><img src="https://raw.githubusercontent.com/muhammadtaimoorajmal/trustcue-mobile/main/docs/assets/banner.svg" alt="TrustCue" width="100%"></p>

# TrustCue Database

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/main">Overview</a> ·
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/frontend">Android app</a> ·
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/tree/backend">Backend API</a> ·
  <b>Database</b>
</p>

<p align="center">
  <a href="https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/workflows/database-ci.yml"><img alt="Database CI" src="https://img.shields.io/github/actions/workflow/status/muhammadtaimoorajmal/trustcue-mobile/database-ci.yml?branch=database&style=flat-square&label=ci"></a>
  <img alt="PostgreSQL 17" src="https://img.shields.io/badge/PostgreSQL-17-336791?style=flat-square&logo=postgresql&logoColor=white">
  <img alt="Supabase" src="https://img.shields.io/badge/Supabase-3FCF8E?style=flat-square&logo=supabase&logoColor=white">
  <img alt="Row-level security" src="https://img.shields.io/badge/RLS-forced%20on%20every%20table-0A2540?style=flat-square">
  <img alt="MariaDB mirror" src="https://img.shields.io/badge/MariaDB-phpMyAdmin%20mirror-003545?style=flat-square&logo=mariadb&logoColor=white">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue?style=flat-square"></a>
</p>

This branch holds the database layer behind TrustCue's optional cloud features:

- versioned PostgreSQL migrations
- row-level security policies
- SQL regression suites
- a MariaDB mirror that can be inspected offline in phpMyAdmin

The hosted database runs on Supabase (PostgreSQL 17). By design, it never stores message text, excerpts or screenshots.

## Schema

| Table | Purpose | Access |
| :--- | :--- | :--- |
| `profiles` | Display name, avatar path, sync setting and sync generation, one row per user | Owner only; created by a sign-up trigger |
| `ai_usage_quotas` | Daily AI usage counter per user | Clients can read only; the backend service role writes |
| `ai_quota_reservations` | Lifecycle of each AI request: reserved, dispatched, settled or released | Service role only |
| `synced_reports` | Six-field report summaries and deletion tombstones | Owner only; requires sync to be turned on; 500 KB limit |
| `storage.avatars` | Private bucket for profile photos | Object paths must start with the owner's user ID |

## Migrations

| # | Change |
| :--- | :--- |
| 00001–00003 | Create `profiles`, `ai_usage_quotas` and `synced_reports` |
| 00004 | Enable and force row-level security; grants and policies |
| 00005 | Trigger that creates a profile when a user signs up |
| 00006 | Atomic quota reservation and profile recovery |
| 00007–00008 | Sync opt-in checks, purge function, sync generation and payload allowlist |
| 00009 | Avatar path and the private avatars bucket |
| 00010 | Durable quota reservations and a safe cleanup job |

Migrations are in [`database/migrations`](database/migrations). The consolidated script `HOSTED_MIGRATIONS_00009_00010.sql` applies the latest changes from the Supabase SQL editor.

## Guarantees

1. Row-level security is enabled and forced on every table, so users can never read each other's rows.
2. Authenticated clients cannot write quota tables. Only the backend's service role reserves or releases quota.
3. Synced reports accept a fixed allowlist of summary fields, and only after the user turns sync on.
4. Deleting a user cascades to every related row and leaves no orphaned data.

## Administration

| Tool | Use |
| :--- | :--- |
| Supabase dashboard | Project health, authentication, storage and the SQL editor |
| DBeaver | Schema browsing, ER diagrams and SQL over an SSL connection to the hosted database |
| XAMPP and phpMyAdmin | Local MariaDB mirror (`trustcue_local`), imported from [`database/mysql_phpmyadmin/trustcue_phpmyadmin.sql`](database/mysql_phpmyadmin/trustcue_phpmyadmin.sql) with synthetic data |

Connection steps for each tool are in the [phpMyAdmin and DBeaver guide](database/docs/PHPMYADMIN_AND_DBEAVER_GUIDE.md).

## Layout

```text
database/
├── migrations/          00001–00010 and the consolidated hosted script
├── seeds/               Synthetic seed data
├── tests/
│   ├── sql/             10 PostgreSQL regression suites
│   ├── fixtures/        Auth schema simulator for plain PostgreSQL
│   └── test_static_schema.py
├── mysql_phpmyadmin/    MariaDB mirror for phpMyAdmin
└── docs/                Architecture, setup, admin tools, production evidence
```

## Tests

```bash
python -m unittest discover database/tests      # 16 static schema and policy checks
```

On every push, CI starts a real `postgres:16-alpine` service. It applies every migration, loads the synthetic seeds and runs all ten SQL suites. To run the suites yourself, see the [setup and migration guide](database/docs/SETUP_AND_MIGRATION_GUIDE.md).

## Documentation

- [Architecture and permission matrix](database/docs/ARCHITECTURE.md)
- [Setup and migration guide](database/docs/SETUP_AND_MIGRATION_GUIDE.md)
- [phpMyAdmin and DBeaver guide](database/docs/PHPMYADMIN_AND_DBEAVER_GUIDE.md)
- [Production schema and security evidence](database/docs/SUPABASE_PRODUCTION_SCHEMA_AND_SECURITY_EVIDENCE.md)

## License

Released under the [MIT License](LICENSE).
