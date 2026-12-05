"""Integration and unit tests for Module 39 and Module 40 Cloud Report Synchronization."""

import uuid
from datetime import UTC, datetime, timedelta

import httpx
import pytest
from starlette.testclient import TestClient

from trustcue_backend.api.schemas.sync import SyncedReportItem, SyncReportsPushRequest
from trustcue_backend.core.auth import create_test_jwt
from trustcue_backend.core.config import Settings
from trustcue_backend.core.errors import TrustCueError
from trustcue_backend.core.state import AppState
from trustcue_backend.core.telemetry import metrics
from trustcue_backend.main import create_app
from trustcue_backend.services.sync_service import SyncService

TEST_SECRET = "test-jwt-secret-key-32-chars-long!"


@pytest.fixture
def test_settings() -> Settings:
    """Settings configured with test JWT signing key."""
    return Settings(
        SUPABASE_JWT_SECRET=TEST_SECRET,
        SUPABASE_JWT_AUDIENCE="authenticated",
        DEFAULT_DAILY_AI_QUOTA=15,
        ENVIRONMENT="test",
    )


@pytest.fixture
def auth_client(test_settings: Settings) -> TestClient:
    """Test client for FastAPI instance with test settings."""
    app = create_app(settings=test_settings)
    return TestClient(app)


def get_auth_headers(user_id: str, email: str = "sync_user@example.com") -> dict[str, str]:
    """Generate valid Bearer authorization header for a test user."""
    token = create_test_jwt(
        secret=TEST_SECRET,
        user_id=user_id,
        email=email,
        audience="authenticated",
        issuer="https://supabase.local/auth/v1",
        expires_in_seconds=3600,
    )
    return {"Authorization": f"Bearer {token}"}


def make_summary_payload(
    format_version: int = 1,
    outcome_state: str = "indicatorsDetected",
    has_ai_analysis: bool = False,
    indicator_count: int = 1,
    categories: list[str] | None = None,
    source: str = "messageText",
) -> dict:
    """Create a strictly allowlisted report summary payload."""
    return {
        "formatVersion": format_version,
        "outcomeState": outcome_state,
        "hasAiAnalysis": has_ai_analysis,
        "indicatorCount": indicator_count,
        "categories": categories or ["urgency"],
        "source": source,
    }


def test_sync_routes_require_authorization(auth_client: TestClient) -> None:
    """Ensure GET, POST, and DELETE /api/v1/sync/reports require valid Bearer token."""
    res_get = auth_client.get("/api/v1/sync/reports")
    assert res_get.status_code == 401
    assert res_get.json()["error"]["code"] == "unauthorized"

    res_post = auth_client.post("/api/v1/sync/reports", json={"reports": []})
    assert res_post.status_code == 401
    assert res_post.json()["error"]["code"] == "unauthorized"

    res_del = auth_client.delete("/api/v1/sync/reports")
    assert res_del.status_code == 401
    assert res_del.json()["error"]["code"] == "unauthorized"


def test_sync_gated_on_sync_opt_in(auth_client: TestClient) -> None:
    """Ensure user with syncEnabled=False receives 403 sync_opt_in_required."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # 1. Profile initially has syncEnabled=False
    res_prof = auth_client.get("/api/v1/account/profile", headers=headers)
    assert res_prof.status_code == 200
    assert res_prof.json()["syncEnabled"] is False

    # 2. Attempt to pull reports -> 403 Forbidden
    res_pull = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert res_pull.status_code == 403
    assert res_pull.json()["error"]["code"] == "sync_opt_in_required"

    # 3. Attempt to push reports -> 403 Forbidden
    payload = {
        "reports": [
            {
                "clientReportId": "rep-001",
                "snapshotId": "snap-001",
                "clientUpdatedAt": datetime.now(UTC).isoformat(),
                "reportPayload": make_summary_payload(outcome_state="suspicious"),
            }
        ]
    }
    res_push = auth_client.post("/api/v1/sync/reports", headers=headers, json=payload)
    assert res_push.status_code == 403
    assert res_push.json()["error"]["code"] == "sync_opt_in_required"


def test_enabling_sync_in_profile_allows_sync_operations(auth_client: TestClient) -> None:
    """Verify enabling syncEnabled via PATCH /api/v1/account/profile un-gates sync."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # Enable sync
    patch_res = auth_client.patch(
        "/api/v1/account/profile",
        headers=headers,
        json={"syncEnabled": True},
    )
    assert patch_res.status_code == 200
    assert patch_res.json()["syncEnabled"] is True

    # Pull reports now succeeds
    pull_res = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_res.status_code == 200
    assert pull_res.json()["reports"] == []


def test_sync_privacy_validation_rejects_raw_text_and_excerpts(auth_client: TestClient) -> None:
    """Verify that any attempt to push forbidden keys like text, excerpt, screenshot is rejected with 422."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    forbidden_payloads = [
        {"formatVersion": 1, "text": "sensitive account number 1234", "outcomeState": "suspicious", "hasAiAnalysis": False, "indicatorCount": 1, "categories": ["payment"], "source": "messageText"},
        {"formatVersion": 1, "rawText": "hello world", "outcomeState": "cautious", "hasAiAnalysis": False, "indicatorCount": 1, "categories": ["urgency"], "source": "messageText"},
        {"formatVersion": 1, "excerpt": "click here immediately", "outcomeState": "cautious", "hasAiAnalysis": False, "indicatorCount": 1, "categories": ["urgency"], "source": "messageText"},
        {"formatVersion": 1, "screenshot": "base64bytes...", "outcomeState": "cautious", "hasAiAnalysis": False, "indicatorCount": 1, "categories": ["urgency"], "source": "messageText"},
        {"formatVersion": 1, "hash": "abc12345", "outcomeState": "cautious", "hasAiAnalysis": False, "indicatorCount": 1, "categories": ["urgency"], "source": "messageText"},
        {"formatVersion": 1, "unauthorized_extra_field": "leak", "outcomeState": "cautious", "hasAiAnalysis": False, "indicatorCount": 1, "categories": ["urgency"], "source": "messageText"},
    ]

    for bad_payload in forbidden_payloads:
        req = {
            "reports": [
                {
                    "clientReportId": "rep-privacy-test",
                    "snapshotId": "snap-privacy-test",
                    "clientUpdatedAt": datetime.now(UTC).isoformat(),
                    "reportPayload": bad_payload,
                }
            ]
        }
        res = auth_client.post("/api/v1/sync/reports", headers=headers, json=req)
        assert res.status_code == 422, f"Expected 422 for payload {bad_payload}, got {res.status_code}"


def test_sync_push_and_pull_lifecycle(auth_client: TestClient) -> None:
    """Test full cycle of pushing report summaries, pulling them, and pagination/filtering."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    t1 = datetime.now(UTC) - timedelta(hours=2)
    t2 = datetime.now(UTC) - timedelta(hours=1)

    push_payload = {
        "reports": [
            {
                "clientReportId": "rep-001",
                "snapshotId": "snap-001",
                "clientUpdatedAt": t1.isoformat(),
                "reportPayload": make_summary_payload(
                    outcome_state="suspicious",
                    has_ai_analysis=False,
                    indicator_count=2,
                    categories=["urgency", "credential_harvesting"],
                    source="messageText",
                ),
            },
            {
                "clientReportId": "rep-002",
                "snapshotId": "snap-002",
                "clientUpdatedAt": t2.isoformat(),
                "reportPayload": make_summary_payload(
                    outcome_state="cautious",
                    has_ai_analysis=True,
                    indicator_count=1,
                    categories=["job_offer"],
                    source="screenshot",
                ),
            },
        ]
    }

    push_res = auth_client.post("/api/v1/sync/reports", headers=headers, json=push_payload)
    assert push_res.status_code == 200
    push_data = push_res.json()
    assert push_data["acceptedCount"] == 2
    assert "rep-001" in push_data["syncedReportIds"]
    assert "rep-002" in push_data["syncedReportIds"]

    # Pull all
    pull_all = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_all.status_code == 200
    all_reports = pull_all.json()["reports"]
    assert len(all_reports) == 2
    assert all_reports[0]["clientReportId"] == "rep-001"
    assert all_reports[0]["revision"] == 1
    assert all_reports[0]["reportPayload"]["outcomeState"] == "suspicious"
    assert all_reports[1]["clientReportId"] == "rep-002"

    # Pull with `since` filter strictly after t1
    since_filter = (t1 + timedelta(minutes=10)).isoformat()
    pull_since = auth_client.get(f"/api/v1/sync/reports?since={since_filter}", headers=headers)
    assert pull_since.status_code == 200
    filtered_reports = pull_since.json()["reports"]
    assert len(filtered_reports) == 1
    assert filtered_reports[0]["clientReportId"] == "rep-002"


def test_sync_tombstone_and_revisions(auth_client: TestClient) -> None:
    """Verify that updating a report increments revision, and pushing a tombstone marks isDeleted."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    # Initial report upload
    now = datetime.now(UTC)
    auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-tombstone-test",
                    "snapshotId": "snap-tombstone",
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": make_summary_payload(outcome_state="suspicious"),
                }
            ]
        },
    )

    # Tombstone the report
    del_time = now + timedelta(minutes=5)
    tombstone_payload = {
        "reports": [
            {
                "clientReportId": "rep-tombstone-test",
                "snapshotId": "snap-tombstone",
                "clientUpdatedAt": del_time.isoformat(),
                "isDeleted": True,
                "deletedAt": del_time.isoformat(),
                "reportPayload": {},
            }
        ]
    }
    tomb_res = auth_client.post("/api/v1/sync/reports", headers=headers, json=tombstone_payload)
    assert tomb_res.status_code == 200

    # Pull and verify tombstone record has revision 2 and isDeleted=True
    pull_res = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_res.status_code == 200
    reports = pull_res.json()["reports"]
    assert len(reports) == 1
    assert reports[0]["clientReportId"] == "rep-tombstone-test"
    assert reports[0]["revision"] == 2
    assert reports[0]["isDeleted"] is True
    assert reports[0]["deletedAt"] is not None


def test_purge_synced_reports(auth_client: TestClient) -> None:
    """Verify DELETE /api/v1/sync/reports purges cloud backup reports."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    # Upload two reports
    now = datetime.now(UTC)
    auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-purge-1",
                    "snapshotId": "snap-1",
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": make_summary_payload(outcome_state="cautious"),
                },
                {
                    "clientReportId": "rep-purge-2",
                    "snapshotId": "snap-2",
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": make_summary_payload(outcome_state="suspicious"),
                },
            ]
        },
    )

    # Purge reports
    del_res = auth_client.delete("/api/v1/sync/reports", headers=headers)
    assert del_res.status_code == 200
    del_data = del_res.json()
    assert del_data["purgedCount"] == 2

    # Pull reports now yields empty list (note: user must re-enable sync to pull)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})
    pull_res = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_res.status_code == 200
    assert pull_res.json()["reports"] == []


def test_purge_available_when_sync_is_disabled(auth_client: TestClient) -> None:
    """Verify cloud purge works even when user has sync disabled."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # Enable sync and upload 1 report
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})
    now = datetime.now(UTC)
    auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-dis-1",
                    "snapshotId": "snap-dis-1",
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )

    # User disables sync
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": False})

    # User purges while sync is disabled -> succeeds!
    del_res = auth_client.delete("/api/v1/sync/reports", headers=headers)
    assert del_res.status_code == 200
    assert del_res.json()["purgedCount"] == 1


def test_resurrection_prevention_after_purge(auth_client: TestClient) -> None:
    """Verify that stale uploads created before purge cannot resurrect purged reports."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # Enable sync and upload report 1
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})
    t_old = datetime.now(UTC) - timedelta(minutes=10)
    auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-stale-1",
                    "snapshotId": "snap-stale-1",
                    "clientUpdatedAt": t_old.isoformat(),
                    "syncGeneration": 1,
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )

    # Purge reports
    auth_client.delete("/api/v1/sync/reports", headers=headers)

    # Re-enable sync
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    # Stale second client attempts to push old report with generation 1 and old timestamp
    stale_res = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-stale-1",
                    "snapshotId": "snap-stale-1",
                    "clientUpdatedAt": t_old.isoformat(),
                    "syncGeneration": 1,
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert stale_res.status_code == 200

    # Pull reports: the stale report must NOT have been resurrected!
    pull_res = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_res.status_code == 200
    assert len(pull_res.json()["reports"]) == 0


def test_pull_cursor_tie_breaker_with_identical_timestamps(auth_client: TestClient) -> None:
    """Verify pagination with identical timestamps using cursor tie-breaker."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    shared_time = datetime.now(UTC)

    # Push two reports with the exact same timestamp
    auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-aaa",
                    "snapshotId": "snap-1",
                    "clientUpdatedAt": shared_time.isoformat(),
                    "reportPayload": make_summary_payload(),
                },
                {
                    "clientReportId": "rep-bbb",
                    "snapshotId": "snap-2",
                    "clientUpdatedAt": shared_time.isoformat(),
                    "reportPayload": make_summary_payload(),
                },
            ]
        },
    )

    # Pull page 1 with limit=1
    page1 = auth_client.get("/api/v1/sync/reports?limit=1", headers=headers)
    assert page1.status_code == 200
    data1 = page1.json()
    assert len(data1["reports"]) == 1
    assert data1["reports"][0]["clientReportId"] == "rep-aaa"
    assert data1["hasMore"] is True
    cursor = data1["nextCursor"]
    assert cursor is not None
    assert "|" in cursor

    # Pull page 2 using cursor
    page2 = auth_client.get(f"/api/v1/sync/reports?limit=1&cursor={cursor}", headers=headers)
    assert page2.status_code == 200
    data2 = page2.json()
    assert len(data2["reports"]) == 1
    assert data2["reports"][0]["clientReportId"] == "rep-bbb"


def test_sync_push_allows_tombstone_when_opted_out(auth_client: TestClient) -> None:
    """Verify that a user who has opted out (syncEnabled=False) CAN still push deletion tombstones."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # User profile has syncEnabled=False by default
    res = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-tombstone-opted-out",
                    "snapshotId": "snap-tomb",
                    "clientUpdatedAt": datetime.now(UTC).isoformat(),
                    "isDeleted": True,
                    "deletedAt": datetime.now(UTC).isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert res.status_code == 200
    data = res.json()
    assert data["acceptedCount"] == 1
    assert "rep-tombstone-opted-out" in data["syncedReportIds"]


def test_sync_push_skips_stale_reports_preceding_purge(auth_client: TestClient) -> None:
    """Verify that reports dated before a purge cannot resurrect purged records."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # 1. Enable sync and push report
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})
    now = datetime.now(UTC)
    stale_time = now - timedelta(hours=2)

    auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-initial",
                    "snapshotId": "snap-1",
                    "clientUpdatedAt": stale_time.isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )

    # 2. Purge reports -> increments generation, sets sync_purged_at, syncEnabled=False
    purge_res = auth_client.delete("/api/v1/sync/reports", headers=headers)
    assert purge_res.status_code == 200

    # 3. Re-enable sync
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    # 4. Attempt to push stale report dated BEFORE purge
    stale_push = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-stale-resurrect",
                    "snapshotId": "snap-stale",
                    "clientUpdatedAt": (now - timedelta(hours=1)).isoformat(),  # Precedes purge
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert stale_push.status_code == 200
    # Accepted count should be 0 because stale report preceding purge was skipped!
    assert stale_push.json()["acceptedCount"] == 0

    # 4b. Attempt to push report with stale syncGeneration (1 < 2) even with fresh timestamp
    stale_gen_push = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-stale-gen",
                    "snapshotId": "snap-stale-gen",
                    "syncGeneration": 1,
                    "clientUpdatedAt": (now + timedelta(hours=1)).isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert stale_gen_push.status_code == 200
    assert stale_gen_push.json()["acceptedCount"] == 0

    # 4c. Attempt to push report with future syncGeneration (999 > 2)
    future_gen_push = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-future-gen",
                    "snapshotId": "snap-future-gen",
                    "syncGeneration": 999,
                    "clientUpdatedAt": (now + timedelta(hours=1)).isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert future_gen_push.status_code == 200
    assert future_gen_push.json()["acceptedCount"] == 0

    # 4d. Pushing with exact matching generation (2) succeeds
    valid_gen_push = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-valid-gen",
                    "snapshotId": "snap-valid-gen",
                    "syncGeneration": 2,
                    "clientUpdatedAt": (now + timedelta(hours=1)).isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert valid_gen_push.status_code == 200
    assert valid_gen_push.json()["acceptedCount"] == 1

    # 5. Pull reports to confirm only valid generation was saved
    pull = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull.status_code == 200
    assert len(pull.json()["reports"]) == 1
    assert pull.json()["reports"][0]["clientReportId"] == "rep-valid-gen"

def test_sync_account_isolation_prevents_cross_user_leakage(auth_client: TestClient) -> None:
    """Ensures reports, cursors, and purges are strictly isolated per authenticated user."""
    user_a = str(uuid.uuid4())
    user_b = str(uuid.uuid4())
    headers_a = get_auth_headers(user_a, "user_a@example.com")
    headers_b = get_auth_headers(user_b, "user_b@example.com")

    # 1. Enable sync for both users
    auth_client.patch("/api/v1/account/profile", headers=headers_a, json={"syncEnabled": True})
    auth_client.patch("/api/v1/account/profile", headers=headers_b, json={"syncEnabled": True})

    # 2. User A pushes reports
    now = datetime.now(UTC)
    push_a = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers_a,
        json={
            "reports": [
                {
                    "clientReportId": "rep-user-a-1",
                    "snapshotId": "snap-a-1",
                    "syncGeneration": 1,
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": make_summary_payload(),
                },
                {
                    "clientReportId": "rep-user-a-2",
                    "snapshotId": "snap-a-2",
                    "syncGeneration": 1,
                    "clientUpdatedAt": (now + timedelta(seconds=1)).isoformat(),
                    "reportPayload": make_summary_payload(),
                },
            ]
        },
    )
    assert push_a.status_code == 200
    assert push_a.json()["acceptedCount"] == 2

    # 3. User B pulls reports -> receives 0 (isolated from User A)
    pull_b = auth_client.get("/api/v1/sync/reports", headers=headers_b)
    assert pull_b.status_code == 200
    assert len(pull_b.json()["reports"]) == 0

    # 4. User B purges reports -> purgedCount is 0, does not affect User A
    purge_b = auth_client.delete("/api/v1/sync/reports", headers=headers_b)
    assert purge_b.status_code == 200
    assert purge_b.json()["purgedCount"] == 0

    # 5. User A pulls reports -> still has both reports
    pull_a = auth_client.get("/api/v1/sync/reports", headers=headers_a)
    assert pull_a.status_code == 200
    assert len(pull_a.json()["reports"]) == 2
    ids_a = {r["clientReportId"] for r in pull_a.json()["reports"]}
    assert ids_a == {"rep-user-a-1", "rep-user-a-2"}


def test_sync_strictly_rejects_extra_unapproved_fields(auth_client: TestClient) -> None:
    """Rejects unapproved extra fields (user_notes, credentials, prompts) via allowlist."""
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    now = datetime.now(UTC)

    # 1. Attempt payload with unapproved extra field in reportPayload
    bad_payload_extra = make_summary_payload()
    bad_payload_extra["user_notes"] = "Suspicious phishing attempt from unknown sender"

    resp_extra = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-unapproved-field",
                    "snapshotId": "snap-unapproved",
                    "syncGeneration": 1,
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": bad_payload_extra,
                }
            ]
        },
    )
    assert resp_extra.status_code in (400, 422)

    # 2. Attempt payload with forbidden sensitive key (evidence, password)
    bad_payload_sensitive = make_summary_payload()
    bad_payload_sensitive["evidence"] = "Exact text containing bank details"

    resp_sensitive = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-sensitive-key",
                    "snapshotId": "snap-sensitive",
                    "syncGeneration": 1,
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": bad_payload_sensitive,
                }
            ]
        },
    )
    assert resp_sensitive.status_code in (400, 422)


def test_sync_telemetry_events_recorded(auth_client: TestClient) -> None:
    """Validates that sync push, pull, purge, and opt-in rejection emit bounded telemetry."""
    metrics.reset()
    user_id = str(uuid.uuid4())
    headers = get_auth_headers(user_id)

    # 1. Unopted pull -> emits sync_opt_in_changed:consent_rejected
    pull_unopted = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_unopted.status_code == 403

    # 2. Opt-in
    auth_client.patch("/api/v1/account/profile", headers=headers, json={"syncEnabled": True})

    # 3. Push reports -> emits sync_push_completed:success
    now = datetime.now(UTC)
    push_resp = auth_client.post(
        "/api/v1/sync/reports",
        headers=headers,
        json={
            "reports": [
                {
                    "clientReportId": "rep-telem-1",
                    "snapshotId": "snap-telem-1",
                    "syncGeneration": 1,
                    "clientUpdatedAt": now.isoformat(),
                    "reportPayload": make_summary_payload(),
                }
            ]
        },
    )
    assert push_resp.status_code == 200

    # 4. Pull reports -> emits sync_pull_completed:success
    pull_resp = auth_client.get("/api/v1/sync/reports", headers=headers)
    assert pull_resp.status_code == 200

    # 5. Purge reports -> emits sync_purged:success
    purge_resp = auth_client.delete("/api/v1/sync/reports", headers=headers)
    assert purge_resp.status_code == 200

    summary = metrics.get_summary()
    counters = summary["counters"]
    assert "sync_opt_in_changed:consent_rejected" in counters
    assert "sync_push_completed:success" in counters
    assert "sync_pull_completed:success" in counters
    assert "sync_purged:success" in counters



def test_sync_conflict_resolution_tombstone_wins_on_equal_timestamp() -> None:
    """Deterministic conflict resolution: tombstone takes precedence on equal clientUpdatedAt."""
    app_state = AppState()
    user_id = str(uuid.uuid4())
    ts = datetime(2026, 11, 3, 10, 0, 0, tzinfo=UTC)

    # 1. Incoming active report
    item_active = {
        "clientReportId": "rep-conflict-1",
        "snapshotId": "snap-1",
        "syncGeneration": 1,
        "clientUpdatedAt": ts,
        "reportPayload": make_summary_payload(),
        "isDeleted": False,
    }
    app_state.save_synced_reports(user_id, [item_active])
    saved = app_state.synced_reports[f"{user_id}:rep-conflict-1"]
    assert saved["isDeleted"] is False

    # 2. Incoming tombstone with EXACT same clientUpdatedAt
    item_tombstone = {
        "clientReportId": "rep-conflict-1",
        "snapshotId": "snap-1",
        "syncGeneration": 1,
        "clientUpdatedAt": ts,
        "reportPayload": make_summary_payload(),
        "isDeleted": True,
        "deletedAt": ts,
    }
    app_state.save_synced_reports(user_id, [item_tombstone])
    saved = app_state.synced_reports[f"{user_id}:rep-conflict-1"]
    assert saved["isDeleted"] is True

    # 3. Subsequent active report with EXACT same timestamp does NOT resurrect it
    app_state.save_synced_reports(user_id, [item_active])
    saved = app_state.synced_reports[f"{user_id}:rep-conflict-1"]
    assert saved["isDeleted"] is True


def test_sync_conflict_resolution_stale_update_rejected() -> None:
    """Deterministic conflict resolution: stale update with older clientUpdatedAt is rejected."""
    app_state = AppState()
    user_id = str(uuid.uuid4())
    t1 = datetime(2026, 11, 3, 10, 0, 0, tzinfo=UTC)
    t2 = datetime(2026, 11, 3, 11, 0, 0, tzinfo=UTC)

    # 1. Save newer report at t2
    payload_newer = make_summary_payload(indicator_count=5)
    item_newer = {
        "clientReportId": "rep-stale-1",
        "snapshotId": "snap-2",
        "syncGeneration": 1,
        "clientUpdatedAt": t2,
        "reportPayload": payload_newer,
        "isDeleted": False,
    }
    app_state.save_synced_reports(user_id, [item_newer])
    saved = app_state.synced_reports[f"{user_id}:rep-stale-1"]
    assert saved["reportPayload"]["indicatorCount"] == 5

    # 2. Attempt to save older report at t1
    payload_older = make_summary_payload(indicator_count=1)
    item_older = {
        "clientReportId": "rep-stale-1",
        "snapshotId": "snap-1",
        "syncGeneration": 1,
        "clientUpdatedAt": t1,
        "reportPayload": payload_older,
        "isDeleted": False,
    }
    app_state.save_synced_reports(user_id, [item_older])
    saved = app_state.synced_reports[f"{user_id}:rep-stale-1"]
    # Unchanged: older update was rejected
    assert saved["reportPayload"]["indicatorCount"] == 5
    assert saved["clientUpdatedAt"] == t2


@pytest.mark.asyncio
async def test_sync_push_fails_closed_on_database_error() -> None:
    """When Supabase is configured and returns error, push raises 503 and records telemetry."""
    metrics.reset()
    user_id = str(uuid.uuid4())
    settings = Settings(
        SUPABASE_URL="https://example.supabase.co",
        SUPABASE_SERVICE_ROLE_KEY="test-key",
        ENVIRONMENT="test",
    )
    app_state = AppState()
    app_state.set_sync_enabled(user_id, True)

    def mock_handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(500, json={"message": "Internal Database Error"})

    mock_client = httpx.AsyncClient(transport=httpx.MockTransport(mock_handler))
    svc = SyncService(settings=settings, app_state=app_state, http_client=mock_client)

    item = SyncedReportItem(
        clientReportId="rep-fail-1",
        snapshotId="snap-fail-1",
        syncGeneration=1,
        clientUpdatedAt=datetime.now(UTC),
        reportPayload=make_summary_payload(),
    )

    with pytest.raises(TrustCueError) as exc_info:
        await svc.push_reports(user_id=user_id, request=SyncReportsPushRequest(reports=[item]))

    assert exc_info.value.status_code == 503
    assert exc_info.value.code == "database_error"
    assert f"{user_id}:rep-fail-1" not in app_state.synced_reports

    summary = metrics.get_summary()
    assert summary["counters"].get("sync_push_completed:database_error") == 1


@pytest.mark.asyncio
async def test_sync_pull_fails_closed_on_database_error() -> None:
    """When Supabase is configured and pull query fails, pull raises 503 and records telemetry."""
    metrics.reset()
    user_id = str(uuid.uuid4())
    settings = Settings(
        SUPABASE_URL="https://example.supabase.co",
        SUPABASE_SERVICE_ROLE_KEY="test-key",
        ENVIRONMENT="test",
    )
    app_state = AppState()
    app_state.set_sync_enabled(user_id, True)

    def mock_handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(502, text="Bad Gateway")

    mock_client = httpx.AsyncClient(transport=httpx.MockTransport(mock_handler))
    svc = SyncService(settings=settings, app_state=app_state, http_client=mock_client)

    with pytest.raises(TrustCueError) as exc_info:
        await svc.pull_reports(user_id=user_id)

    assert exc_info.value.status_code == 503
    assert exc_info.value.code == "database_error"

    summary = metrics.get_summary()
    assert summary["counters"].get("sync_pull_completed:database_error") == 1


@pytest.mark.asyncio
async def test_sync_purge_fails_closed_on_database_error() -> None:
    """When Supabase is configured and purge fails, purge raises 503 and records telemetry."""
    metrics.reset()
    user_id = str(uuid.uuid4())
    settings = Settings(
        SUPABASE_URL="https://example.supabase.co",
        SUPABASE_SERVICE_ROLE_KEY="test-key",
        ENVIRONMENT="test",
    )
    app_state = AppState()
    app_state.set_sync_enabled(user_id, True)

    def mock_handler(request: httpx.Request) -> httpx.Response:
        if "profiles" in str(request.url):
            return httpx.Response(200, json=[{"sync_enabled": True}])
        return httpx.Response(500, json={"message": "Failed to delete"})

    mock_client = httpx.AsyncClient(transport=httpx.MockTransport(mock_handler))
    svc = SyncService(settings=settings, app_state=app_state, http_client=mock_client)

    with pytest.raises(TrustCueError) as exc_info:
        await svc.purge_reports(user_id=user_id)

    assert exc_info.value.status_code == 503
    assert exc_info.value.code == "database_error"

    summary = metrics.get_summary()
    assert summary["counters"].get("sync_purged:database_error") == 1


@pytest.mark.asyncio
async def test_sync_purge_does_not_mutate_app_state_on_db_error() -> None:
    """Fail-closed purge must preserve in-memory sync state and records if database purge fails."""
    user_id = str(uuid.uuid4())
    settings = Settings(
        SUPABASE_URL="https://example.supabase.co",
        SUPABASE_SERVICE_ROLE_KEY="test-key",
        ENVIRONMENT="test",
    )
    app_state = AppState()
    app_state.set_sync_enabled(user_id, True)
    app_state.save_synced_reports(
        user_id,
        [
            {
                "clientReportId": "rep-keep-on-err",
                "snapshotId": "snap-1",
                "syncGeneration": 1,
                "clientUpdatedAt": datetime.now(UTC),
                "reportPayload": make_summary_payload(),
            }
        ],
    )

    def mock_handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(503, json={"message": "Unavailable"})

    mock_client = httpx.AsyncClient(transport=httpx.MockTransport(mock_handler))
    svc = SyncService(settings=settings, app_state=app_state, http_client=mock_client)

    with pytest.raises(TrustCueError) as exc_info:
        await svc.purge_reports(user_id=user_id)

    assert exc_info.value.status_code == 503
    assert app_state.get_sync_enabled(user_id) is True
    assert app_state.get_sync_generation(user_id) == 1
    assert f"{user_id}:rep-keep-on-err" in app_state.synced_reports


@pytest.mark.asyncio
async def test_sync_purge_rpc_returns_db_count_and_syncs_profile_state() -> None:
    """When RPC purge succeeds even with empty app_state (cold container), returns DB count and bumps gen."""
    metrics.reset()
    user_id = str(uuid.uuid4())
    settings = Settings(
        SUPABASE_URL="https://example.supabase.co",
        SUPABASE_SERVICE_ROLE_KEY="test-key",
        ENVIRONMENT="test",
    )
    app_state = AppState()
    app_state.set_sync_enabled(user_id, True)

    def mock_handler(request: httpx.Request) -> httpx.Response:
        url_str = str(request.url)
        if "rpc/purge_synced_reports" in url_str:
            return httpx.Response(200, json=4)
        if "rest/v1/profiles" in url_str and request.method == "GET":
            return httpx.Response(
                200,
                json=[
                    {
                        "sync_enabled": False,
                        "sync_generation": 2,
                        "sync_purged_at": "2026-12-01T03:00:00Z",
                    }
                ],
            )
        return httpx.Response(404)

    mock_client = httpx.AsyncClient(transport=httpx.MockTransport(mock_handler))
    svc = SyncService(settings=settings, app_state=app_state, http_client=mock_client)

    res = await svc.purge_reports(user_id=user_id)
    assert res.purged_count == 4
    assert app_state.get_sync_enabled(user_id) is False
    assert app_state.get_sync_generation(user_id) == 2
    assert metrics.get_summary()["counters"].get("sync_purged:success") == 1
