from app.core.dependencies import get_admin_appointment_service
from app.core.dependencies import get_user_repository


class FakeAdminAppointmentService:
    def list_appointments(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        appointment_date: str | None = None,
        status: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "appt_demo_001",
                "patientUid": "patient-001",
                "departmentId": department_id or "cardiology",
                "departmentName": "Cardiology",
                "doctorId": doctor_id or "dr-emily-roberts",
                "doctorName": "Dr. Emily Roberts",
                "slotId": "slot-001",
                "appointmentDate": appointment_date or "2026-05-06",
                "startTime": "09:00",
                "endTime": "10:00",
                "status": status or "booked",
            }
        ]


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


def override_admin_appointment_service() -> FakeAdminAppointmentService:
    return FakeAdminAppointmentService()


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_list_admin_appointments(client):
    client.app.dependency_overrides[get_admin_appointment_service] = (
        override_admin_appointment_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get(
        "/api/v1/admin/appointments?department_id=cardiology&doctor_id=dr-emily-roberts&date=2026-05-06&status_filter=booked",
        headers=_admin_headers(),
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["id"] == "appt_demo_001"
    assert payload[0]["status"] == "booked"
