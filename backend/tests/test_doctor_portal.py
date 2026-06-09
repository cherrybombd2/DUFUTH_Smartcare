from app.core.dependencies import (
    DoctorAccessContext,
    get_current_doctor_user,
    get_doctor_portal_service,
)


class FakeDoctorPortalService:
    def get_profile(self, *, doctor_record: dict, user_record: dict) -> dict:
        return {
            **doctor_record,
            "departmentName": "General Medicine",
            "email": user_record.get("email"),
            "gender": user_record.get("gender"),
            "phone": user_record.get("phone"),
            "status": user_record.get("status"),
        }

    def list_appointments(
        self,
        *,
        doctor_record: dict,
        appointment_date: str | None = None,
        status_filter: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "appt_123",
                "patientUid": "patient-1",
                "patientName": "Amaka Obi",
                "patientGender": "female",
                "patientEmail": "amaka@example.com",
                "patientPhone": "08012345678",
                "departmentId": "general-medicine",
                "departmentName": "General Medicine",
                "doctorId": doctor_record["id"],
                "doctorName": "Dr. Fatima Yusuf",
                "slotId": "slot_123",
                "appointmentDate": appointment_date or "2026-05-08",
                "startTime": "09:30",
                "endTime": "10:00",
                "status": status_filter or "booked",
            }
        ]

    def get_appointment(self, *, doctor_record: dict, appointment_id: str) -> dict:
        return self.list_appointments(doctor_record=doctor_record)[0] | {
            "id": appointment_id,
        }

    def list_schedule_slots(
        self,
        *,
        doctor_record: dict,
        slot_date: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "slot_123",
                "departmentId": "general-medicine",
                "departmentName": "General Medicine",
                "doctorId": doctor_record["id"],
                "doctorName": "Dr. Fatima Yusuf",
                "date": slot_date or "2026-05-08",
                "startTime": "09:30",
                "endTime": "10:00",
                "status": "booked",
                "bookedBy": "patient-1",
                "appointmentId": "appt_123",
            },
            {
                "id": "slot_124",
                "departmentId": "general-medicine",
                "departmentName": "General Medicine",
                "doctorId": doctor_record["id"],
                "doctorName": "Dr. Fatima Yusuf",
                "date": slot_date or "2026-05-08",
                "startTime": "10:30",
                "endTime": "11:00",
                "status": "available",
                "bookedBy": None,
                "appointmentId": None,
            },
        ]

def override_doctor_access() -> DoctorAccessContext:
    return DoctorAccessContext(
        auth_user=type(
            "AuthUser",
            (),
            {"uid": "doctor-user", "email": "fatima@example.com", "name": "Dr. Fatima Yusuf"},
        )(),
        user_record={
            "uid": "doctor-user",
            "role": "doctor",
            "fullName": "Dr. Fatima Yusuf",
            "email": "fatima@example.com",
            "gender": "female",
            "phone": "08030000000",
            "status": "active",
        },
        doctor_record={
            "id": "dr-fatima-yusuf",
            "userId": "doctor-user",
            "departmentId": "general-medicine",
            "fullName": "Dr. Fatima Yusuf",
            "specialty": "General Medicine",
            "consultationMode": "in_person",
            "yearsOfExperience": 11,
            "isActive": True,
        },
    )


def override_doctor_portal_service() -> FakeDoctorPortalService:
    return FakeDoctorPortalService()


def test_get_doctor_profile(client):
    client.app.dependency_overrides[get_current_doctor_user] = override_doctor_access
    client.app.dependency_overrides[get_doctor_portal_service] = (
        override_doctor_portal_service
    )

    response = client.get(
        "/api/v1/doctor/profile",
        headers={"Authorization": "Bearer test-token:doctor-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "dr-fatima-yusuf"
    assert payload["departmentName"] == "General Medicine"
    assert payload["gender"] == "female"


def test_list_doctor_appointments(client):
    client.app.dependency_overrides[get_current_doctor_user] = override_doctor_access
    client.app.dependency_overrides[get_doctor_portal_service] = (
        override_doctor_portal_service
    )

    response = client.get(
        "/api/v1/doctor/appointments?date=2026-05-08&status_filter=booked",
        headers={"Authorization": "Bearer test-token:doctor-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["patientName"] == "Amaka Obi"
    assert payload[0]["patientGender"] == "female"
    assert payload[0]["doctorId"] == "dr-fatima-yusuf"


def test_get_doctor_appointment_detail(client):
    client.app.dependency_overrides[get_current_doctor_user] = override_doctor_access
    client.app.dependency_overrides[get_doctor_portal_service] = (
        override_doctor_portal_service
    )

    response = client.get(
        "/api/v1/doctor/appointments/appt_999",
        headers={"Authorization": "Bearer test-token:doctor-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "appt_999"
    assert payload["patientGender"] == "female"
    assert payload["patientEmail"] == "amaka@example.com"


def test_list_doctor_schedule(client):
    client.app.dependency_overrides[get_current_doctor_user] = override_doctor_access
    client.app.dependency_overrides[get_doctor_portal_service] = (
        override_doctor_portal_service
    )

    response = client.get(
        "/api/v1/doctor/schedule?date=2026-05-08",
        headers={"Authorization": "Bearer test-token:doctor-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 2
    assert payload[0]["doctorId"] == "dr-fatima-yusuf"
    assert payload[0]["departmentName"] == "General Medicine"
