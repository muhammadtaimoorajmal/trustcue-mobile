# Module 74 Verification Evidence: Permanent Account Deletion End-to-End Cascade Verification

**Date:** 2026-12-01  
**Verified Branches & Commits:**
- `frontend`: `0a5621f` (Frontend CI run [`46622239961`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46622239961) — `completed / success`)
- `backend`: `34405ed` (Backend CI run [`46620593135`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46620593135) — `completed / success`)
- `database`: `bc03f19` (Database CI run [`46620499718`](https://github.com/muhammadtaimoorajmal/trustcue-mobile/actions/runs/46620499718) — `completed / success`)
- `main`: untouched baseline `a785db8`

---

## 1. Cross-Layer Engineering Changes Verified

### Database (`bc03f19` — `trustcue-database/database/tests/sql/04_test_cascade_deletion.sql`)
- Expanded `04_test_cascade_deletion.sql` to seed and verify `public.ai_quota_reservations` alongside `public.profiles`, `public.ai_usage_quotas`, and `public.synced_reports`.
- Asserts pre-delete row presence (`= 1` reservation row for test user) and zero orphan rows (`= 0`) across all four user-scoped tables immediately after deleting the parent `auth.users` row via `ON DELETE CASCADE`.
- Executed on real PostgreSQL 16 inside GitHub Actions `Database CI` (`PostgreSQL 16 Migration & RLS Enforcement` job `completed / success`) plus all `16/16` `database/tests` Python/static/mirror checks passing locally.

### Backend (`34405ed` — `trustcue-backend`)
- Fixed split-brain risk in `AccountService.delete_account()` (`backend/src/trustcue_backend/services/account_service.py`): `app_state.mark_user_deleted(user_id)` and `app_state.set_avatar_path(user_id, None)` now execute **strictly after** Supabase Auth Admin `DELETE /auth/v1/admin/users/{user_id}` succeeds (`200`/`204`/`404`).
- Added `test_delete_account_failure_preserves_app_state()` in `backend/tests/test_account.py` confirming upstream HTTP `500` preserves active `AppState` user status while raising `TrustCueError(500)`.
- Verified full backend suite (`193/193` pytest passed), `ruff check`, and `openapi_spec_validator` passing locally and in `Backend CI` (`46620593135`).
- Verified live Render cloud probes (`https://trustcue-backend.onrender.com`):
  - `GET /health` -> `200 OK`
  - `GET /ready` -> `200 OK` (`foundation`, `authProvider`, `database`, `aiProvider` all `"ok"`)
  - Unauthenticated `DELETE /api/v1/account` -> `401 Unauthorized` (`Missing Authorization header.`)

### Frontend (`0a5621f` — `trustcue-mobile/frontend`)
- Strengthened `test/features/auth/presentation/screens/account_profile_deletion_test.dart`:
  - Verifies successful password-verified deletion purges account-linked local SQLite reports (`rep-user-del`) while preserving guest-mode local reports (`rep-guest-keep`), cleans avatar storage, and signs out to guest state.
  - Verifies backend HTTP `500` deletion failure aborts local SQLite purge, sets `deletionError`, preserves `AuthStatus.authenticated`, and leaves both user and guest reports intact.
- Added HTTP `401` fail-closed mapping check (`deleteAccount maps HTTP 401 to unauthorized failure`) in `test/features/auth/data/services/account_api_client_test.dart`.
- Verified full Flutter suite (`1,157/1,157` tests passed cleanly), `flutter analyze --no-pub` (`No issues found!`), and `dart format --output=none --set-exit-if-changed` (`346` files clean).

---

## 2. Physical Device (`Vivo V2207`) & Web Fallback Pathway Audit

- **Signed Release APK:** Built & installed via `scripts/build_release.ps1 -Install`
  - Size: `112,649,597` bytes (`107.43 MB`)
  - SHA-256: `4BA35F00C5C57423FAAF01C4E37975169BBA43C1D30362215E95987E48C7C868`
  - Signature Scheme: APK Signature Scheme v2 verified (`apksigner`)
- **Hardware UI Flow Verified on `Vivo V2207` (`10AC9R1ABF0013A`):**
  - Cold launch `COLD` (`1464 ms` `TotalTime`): [home_launch.png](file:///d:/ALL%20DATA/PROJECTS/TrustCue/trustcue-mobile/docs/evidence/module_74/home_launch.png)
  - Authenticated Account view (profile, quota, sync opt-in): [account_screen.png](file:///d:/ALL%20DATA/PROJECTS/TrustCue/trustcue-mobile/docs/evidence/module_74/account_screen.png)
  - Account Privacy & Danger Zone controls (`Sign out` + `Delete Account`): [account_danger_zone.png](file:///d:/ALL%20DATA/PROJECTS/TrustCue/trustcue-mobile/docs/evidence/module_74/account_danger_zone.png)
  - Password-gated irreversible deletion modal disclosing Hosted Cloud Data, This Device Storage (with Guest Report preservation), and 30-day Third-Party AI Diagnostics notice: [delete_dialog.png](file:///d:/ALL%20DATA/PROJECTS/TrustCue/trustcue-mobile/docs/evidence/module_74/delete_dialog.png) (dismissed safely without erasing active device test account)
- **Web Deletion Fallback (`docs/privacy/account_deletion.html`):**
  - Verified discoverable **Pathway 1** (in-app automated deletion) and **Pathway 2** (web form JS `mailto:muhammadtaimoorajmal@gmail.com` trigger, `navigator.clipboard.writeText` fallback, direct `mailto:` anchor for non-JS browsers, `ON DELETE CASCADE` scope disclosure, 7-business-day SLA, and Guest Mode SQLite preservation note).
