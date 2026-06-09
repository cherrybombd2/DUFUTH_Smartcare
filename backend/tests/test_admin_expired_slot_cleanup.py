from app.core.dependencies import (
    get_expired_slot_cleanup_service,
    get_user_repository,
)
from app.services.expired_slot_cleanup_service import ExpiredSlotCleanupResult


class FakeExpiredSlotCleanupService:
    def __init__(self) -> None:
        self.last_payload: dict | None = None

    def cleanup_expired_non_booked_slots(
        self,
        *,
        grace_hours: int = 24,
        department_id: str | None = None,
        doctor_id: str | None = None,
        apply: bool = False,
    ) -> ExpiredSlotCleanupResult:
        self.last_payload = {
            "grace_hours": grace_hours,
            "department_id": department_id,
            "doctor_id": doctor_id,
            "apply": apply,
        }
        return ExpiredSlotCleanupResult(
            checked=18,
            matched=7,
            deleted=7,
        )


class FakeUserRepo:
    def get_by_id(self, uid: str):
        if uid == "admin-user":
            return {
                "uid": uid,
                "role": "admin",
                "status": "active",
                "email": "admin@example.com",
            }
        return None


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_cleanup_expired_non_booked_slots_endpoint(client):
    fake_service = FakeExpiredSlotCleanupService()
    client.app.dependency_overrides.clear()
    client.app.dependency_overrides[get_user_repository] = lambda: FakeUserRepo()
    client.app.dependency_overrides[get_expired_slot_cleanup_service] = (
        lambda: fake_service
    )

    response = client.post(
        "/api/v1/admin/maintenance/cleanup-expired-slots",
        headers=_admin_headers(),
        json={
            "graceHours": 36,
            "departmentId": "cardiology",
            "doctorId": "dr-tenma",
        },
    )

    assert response.status_code == 200
    body = response.json()
    assert body == {
        "checked": 18,
        "matched": 7,
        "deleted": 7,
        "graceHours": 36,
        "applied": True,
    }
    assert fake_service.last_payload == {
        "grace_hours": 36,
        "department_id": "cardiology",
        "doctor_id": "dr-tenma",
        "apply": True,
    }
