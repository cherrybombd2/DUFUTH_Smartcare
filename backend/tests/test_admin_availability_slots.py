from app.core.dependencies import get_admin_availability_slot_service
from app.core.dependencies import get_user_repository


class FakeAdminAvailabilitySlotService:
    def list_slots(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        slot_date: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "slot-dr-emily-roberts-20260506-0900",
                "departmentId": department_id or "cardiology",
                "doctorId": doctor_id or "dr-emily-roberts",
                "date": slot_date or "2026-05-06",
                "startTime": "09:00",
                "endTime": "10:00",
                "status": "available",
                "bookedBy": None,
                "appointmentId": None,
            }
        ]

    def create_slot(self, payload) -> dict:
        return {
            "id": "slot-dr-emily-roberts-20260506-0900",
            "departmentId": payload.department_id,
            "doctorId": payload.doctor_id,
            "date": payload.date,
            "startTime": payload.start_time,
            "endTime": payload.end_time,
            "status": payload.status,
            "bookedBy": None,
            "appointmentId": None,
        }

    def bulk_create_slots(self, payload) -> list[dict]:
        return [
            {
                "id": f"slot-{payload.doctor_id}-20260506-0900",
                "departmentId": payload.department_id,
                "doctorId": payload.doctor_id,
                "date": payload.date,
                "startTime": slot.start_time,
                "endTime": slot.end_time,
                "status": payload.status,
                "bookedBy": None,
                "appointmentId": None,
            }
            for slot in payload.slots
        ]

    def update_slot(self, slot_id: str, payload) -> dict:
        return {
            "id": slot_id,
            "departmentId": payload.department_id or "cardiology",
            "doctorId": payload.doctor_id or "dr-emily-roberts",
            "date": payload.date or "2026-05-06",
            "startTime": payload.start_time or "09:00",
            "endTime": payload.end_time or "10:00",
            "status": payload.status or "blocked",
            "bookedBy": None,
            "appointmentId": None,
        }


class FakeUserRepository:
    def get_by_id(self, uid: str) -> dict | None:
        if uid == "admin-user":
            return {
                "uid": uid,
                "role": "admin",
                "fullName": "Admin User",
                "email": "admin@example.com",
                "status": "active",
            }
        return None


def override_admin_slot_service() -> FakeAdminAvailabilitySlotService:
    return FakeAdminAvailabilitySlotService()


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_list_admin_availability_slots(client):
    client.app.dependency_overrides[get_admin_availability_slot_service] = (
        override_admin_slot_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get(
        "/api/v1/admin/availability-slots?department_id=cardiology&doctor_id=dr-emily-roberts&date=2026-05-06",
        headers=_admin_headers(),
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["status"] == "available"


def test_create_admin_availability_slot(client):
    client.app.dependency_overrides[get_admin_availability_slot_service] = (
        override_admin_slot_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.post(
        "/api/v1/admin/availability-slots",
        headers=_admin_headers(),
        json={
            "department_id": "cardiology",
            "doctor_id": "dr-emily-roberts",
            "date": "2026-05-06",
            "start_time": "09:00",
            "end_time": "10:00",
            "status": "available",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    payload = response.json()
    assert payload["doctorId"] == "dr-emily-roberts"


def test_bulk_create_admin_availability_slots(client):
    client.app.dependency_overrides[get_admin_availability_slot_service] = (
        override_admin_slot_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.post(
        "/api/v1/admin/availability-slots/bulk",
        headers=_admin_headers(),
        json={
            "department_id": "cardiology",
            "doctor_id": "dr-emily-roberts",
            "date": "2026-05-06",
            "status": "available",
            "slots": [
                {
                    "start_time": "09:00",
                    "end_time": "10:00",
                },
                {
                    "start_time": "10:00",
                    "end_time": "11:00",
                },
            ],
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    payload = response.json()
    assert len(payload) == 2


def test_update_admin_availability_slot(client):
    client.app.dependency_overrides[get_admin_availability_slot_service] = (
        override_admin_slot_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.patch(
        "/api/v1/admin/availability-slots/slot-dr-emily-roberts-20260506-0900",
        headers=_admin_headers(),
        json={
            "status": "blocked",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["status"] == "blocked"
