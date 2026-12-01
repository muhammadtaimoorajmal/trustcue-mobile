# Module 69 Evidence: Client-Initiated Cloud Backup Purge, Account Sync Offboarding & Phase 7 Sign-Off

**Module:** Module 69 — Client-Initiated Cloud Backup Purge, Account Sync Offboarding & Phase 7 Sign-Off  
**Date:** December 1, 2026  
**Status:** COMPLETE & PHASE 7 SIGNED OFF (Code, CI & Hardware Verified; Hosted DDL Blocker Explicitly Retained)

---

## 1. Whole-Project Reconciliation & Verified Branch State

A full audit of all 3 development branches (`frontend`, `backend`, `database`) and `main` verified clean build health across the repository and identified concrete offboarding, profile-fetch, and roadmap-consistency defects resolved in this module:

| Worktree / Branch | Pre-Module 69 SHA | Module 69 SHA | Worktree Clean | GitHub Actions CI Run |
| :--- | :--- | :--- | :--- | :--- |
| **`trustcue-backend`** (`backend`) | `9c33899` | `304bdf1` | Clean | [Run 46570190555](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46570190555) **SUCCESS** |
| **`trustcue-database`** (`database`) | `3a92244` | `147b5a4` | Clean | [Run 46570198493](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46570198493) **SUCCESS** |
| **`trustcue-mobile`** (`frontend`) | `5104584` | Code `cf0f4bb` | Clean | [Run 46572183694](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46572183694) **SUCCESS** |
| **`main`** | `a785db8` | `a785db8` | Untouched, pristine | Reserved for final multi-branch integration at Module 100 |

---

## 2. Live Hosted Service & Database Schema Probes

Executed live read-only probes on **December 1, 2026**:
1. **Render Backend (`https://trustcue-backend.onrender.com`):**
   - `GET /health` -> **HTTP 200 OK** (`{"status":"ok","version":"0.1.0",...}`)
   - `GET /ready` -> **HTTP 200 OK** (`{"status":"ready","dependencies":{"foundation":"ok","authProvider":"ok","database":"ok","aiProvider":"ok"}}`)
2. **Supabase Cloud (`https://yzqkmoqqvnhfmmrayfko.supabase.co`):**
   - `public.profiles` base columns (`id`, `display_name`, `terms_version`, `sync_enabled`, `sync_generation`, `sync_purged_at`, `created_at`, `updated_at`) -> **HTTP 200 OK** (present).
   - `profiles.avatar_path` -> **HTTP 400 (`42703`)**: column does NOT exist yet on hosted Supabase.
   - `public.ai_quota_reservations` -> **HTTP 404 (`PGRST205`)**: table does NOT exist yet on hosted Supabase.
   - `public.reserve_ai_quota_v2` -> **HTTP 404**: RPC does NOT exist yet on hosted Supabase.
   - Storage buckets (`GET /storage/v1/bucket`) -> `['avatars']` present.
   - **Action Required:** Owner must execute `database/migrations/HOSTED_MIGRATIONS_00009_00010.sql` once in Supabase Studio SQL Editor to unblock hosted avatar storage and durable v2 reservations.

---

## 3. Defects Found & Remediated Across Subsystems

### Backend (`trustcue-backend`, commit `304bdf1`)
1. **`AppState.set_sync_generation` Missing Method:**
   - `AccountService.get_profile()` called `self.app_state.set_sync_generation(user_id, sync_generation)`, which raised `AttributeError` on every PostgREST `200` response (caught as a warning), silently discarding profile metadata (`created_at`, `sync_generation`, `avatar_path`).
   - Fixed by implementing `AppState.set_sync_generation()` in `backend/src/trustcue_backend/core/state.py` and clearing `sync_generations` / `sync_purged_at` in `mark_user_deleted()`.
2. **Hosted Pending-Migration 400 Resilience (`AccountService.get_profile`):**
   - Because hosted Supabase currently lacks `profiles.avatar_path` (migration `00009` pending), PostgREST returned `400` on `select=...,avatar_path,...`, causing `get_profile()` to fall back to defaults instead of reading live `display_name`, `sync_enabled`, and `sync_generation`.
   - Fixed by catching HTTP `400` mentioning `avatar_path`, logging an explicit pending-migration warning, and retrying without `avatar_path` (with `avatar_path = None`).
3. **Purge Offboarding & Fail-Closed State Integrity (`SyncService.purge_reports`):**
   - Deferred in-memory `app_state.purge_synced_reports(user_id)` until after PostgREST purge succeeds so HTTP 503 `database_error` never mutates local state prematurely.
   - Synchronized in-memory state with `get_sync_profile_state(user_id)` after `rpc/purge_synced_reports` succeeds so `sync_generation` and `sync_purged_at` reflect PostgreSQL state even on cold containers.
   - Hardened the direct-REST `404` fallback to send `Prefer: return=representation` on `DELETE`, advance `sync_generation`, record `sync_purged_at`, and fail closed (`503 database_error`) if profile offboarding fails.

### Frontend (`trustcue-mobile`)
1. **`ReportSyncService.setCloudSyncEnabled` Purge-Failure & Generation Propagation:**
   - Previously ignored failures from `purgeCloudBackups()` when disabling sync with `purgeCloud: true`, risking silent orphaned cloud data while toggling sync off. Now aborts immediately and propagates `Result.failure(...)`.
   - Previously omitted `syncGeneration` when re-enabling sync (`setCloudSyncEnabled(enabled: true)`), defaulting to `1` instead of the server's post-purge `syncGeneration` (`2+`). Now passes `updateRes.valueOrNull!.syncGeneration` to initial `synchronize()`.
2. **Cross-Account Sync Cursor Isolation (`resetSessionState`):**
   - Added `ReportSyncService.resetSessionState()` and automatic `_activeAccountId` switch detection so switching accounts or signing out resets `_lastSyncTime = null` (preventing Account B from inheriting Account A's `since` timestamp).
   - Updated `AuthController._initAuth()` and `AuthController.signOut()` to clear `lastSyncTime`, `syncError`, and `syncService?.resetSessionState()`.
   - Guarded `AuthController.toggleCloudSync(..., purgeCloud: true)` to fail cleanly if `syncService` is unavailable.
3. **Truthful User Feedback (`AccountScreen` & `PrivacyController`):**
   - Wired failure and success snackbars for cloud sync enabling, disabling (`Keep Cloud Copies` / `Delete Cloud Copies`), standalone `Delete Cloud Backups`, and `PrivacyController.purgeCloudSummaries()`.

### GitHub Repository & Roadmap Presentation
- Updated root `README.md` across all three active branches (`frontend`, `backend`, `database`) to accurately reflect Modules 01–69 architecture, live probes, migrations `00001`–`00010`, tests, and strict four-branch governance.
- Reconciled `docs/COMPLETION_REGISTER.md` Section 3 vs Section 7/8 numbering alignment (Phase 7 = Modules 59–69; Phase 8 begins at Module 70).

---

## 4. Verification Results

- **Backend (`trustcue-backend`):**
  - `ruff check backend`: All checks passed.
  - `openapi_spec_validator backend/contracts/openapi.yaml`: OK.
  - `pytest backend/tests`: **192 passed, 0 failed** (including 3 new Module 69 tests for pending `avatar_path` fallback, fail-closed purge non-mutation, and RPC cold-container sync state).
  - GitHub Actions CI: [Run 46570190555](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46570190555) **SUCCESS**.
- **Database (`trustcue-database`):**
  - `python -m unittest discover -s database/tests`: **15 passed, 0 failed**.
  - GitHub Actions CI (PostgreSQL 16 + SQL RLS suites `01`–`10`): [Run 46570198493](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46570198493) **SUCCESS**.
- **Frontend (`trustcue-mobile`):**
  - `dart format --output=none --set-exit-if-changed lib test integration_test`: Formatted 346 files (0 changed).
  - `flutter analyze --no-pub`: **No issues found**.
  - `flutter test --no-pub`: **1,138 passed, 0 failed** (including new tests for abort-on-purge-failure, bumped `syncGeneration` propagation, cross-account cursor isolation, `signOut` sync reset, missing-service purge guard, and UI `Delete Cloud Copies` flow).
  - GitHub Actions CI (`cf0f4bb`): [Run 46572183694](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46572183694) **SUCCESS** (all 15 job steps passed).
- **Physical Hardware (`Vivo V2207`, `10AC9R1ABF0013A`, Android 14 API 34):**
  - Signed Release APK built via `frontend/scripts/build_release.ps1 -Install`:
    - Size: `112,485,629` bytes (`107.27 MB`)
    - SHA-256: `6CD379F49517E70E400D60DE4E81F83A87AF24E0E0CCBBC2C7F954815B4FC72E`
    - Signature: `apksigner` APK Signature Scheme v2 verified (`1` signer, 4096-bit RSA).
  - Stream installed via `adb install -r`, launched cleanly (`MainActivity`, PID `1871`, zero error logcat entries), and captured in `docs/evidence/module_69/01_device_launch_after_module_69.png`.

---

## 5. Phase 7 Sign-Off & Carried-Forward Blockers

- **Phase 7 Status:** **COMPLETE & SIGNED OFF (Modules 59–69)**.
- **Retained Hosted Blocker:** **BLOCKED ON HOSTED DDL** — Hosted Supabase still requires owner execution of `trustcue-database/database/migrations/HOSTED_MIGRATIONS_00009_00010.sql` via Supabase Studio SQL Editor to enable `profiles.avatar_path`, `avatars` storage RLS, and durable `ai_quota_reservations` v2 RPCs.
- **Retained Legal Decision:** Repository `LICENSE` file remains absent across branches pending explicit owner selection (e.g., MIT or Apache 2.0).
- **Next Assigned Milestone:** **Module 70** — Local SQLite Persistence, Stress Testing, History Search & Multi-Select Operations (Phase 8 start).
