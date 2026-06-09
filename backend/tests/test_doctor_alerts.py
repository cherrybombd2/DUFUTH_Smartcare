from app.core.dependencies import (
    DoctorAccessContext,
    get_current_doctor_user,
    get_reminder_service,
)


class FakeDoctorReminderService:
    def list_doctor_alerts(
        self,
        doctor_user_uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "doc_alert_appt_123",
                "appointmentId": "appt_123",
                "patientUid": "patient-1",
                "patientName": "Amaka Obi",
                "doctorUserUid": doctor_user_uid,
                "departmentName": "General Medicine",
                "doctorName": "Dr. Fatima Yusuf",
                "appointmentDate": "2026-05-08",
                "startTime": "09:30",
                "endTime": "10:00",
                "remindAt": "2026-05-07T08:00:00+00:00",
                "title": "New appointment booked",
                "message": "Amaka Obi booked a consultation for 2026-05-08 at 09:30.",
                "type": "new_booking",
                "status": "pending",
            }
        ]

    def update_doctor_alert(self, *, auth_user, reminder_id: str, payload) -> dict:
        return {
            "id": reminder_id,
            "appointmentId": "appt_123",
            "patientUid": "patient-1",
            "patientName": "Amaka Obi",
            "doctorUserUid": auth_user.uid,
            "departmentName": "General Medicine",
            "doctorName": "Dr. Fatima Yusuf",
            "appointmentDate": "2026-05-08",
            "startTime": "09:30",
            "endTime": "10:00",
            "remindAt": "2026-05-07T08:00:00+00:00",
            "title": "New appointment booked",
            "message": "Amaka Obi booked a consultation for 2026-05-08 at 09:30.",
            "type": "new_booking",
            "status": payload.status,
        }


def override_reminder_service() -> FakeDoctorReminderService:
    return FakeDoctorReminderService()


def override_doctor_access() -> DoctorAccessContext:
    return DoctorAccessContext(
        auth_user=type(
            "AuthUser",
            (),
            {
                "uid": "doctor-user",
                "email": "fatima@example.com",
                "name": "Dr. Fatima Yusuf",
            },
        )(),
        user_record={
            "uid": "doctor-user",
            "role": "doctor",
            "fullName": "Dr. Fatima Yusuf",
            "email": "fatima@example.com",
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


def test_list_doctor_alerts(client):
    client.app.dependency_overrides[get_current_doctor_user] = override_doctor_access
    client.app.dependency_overrides[get_reminder_service] = override_reminder_service

    response = client.get(
        "/api/v1/doctor/alerts",
        headers={"Authorization": "Bearer test-token:doctor-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["id"] == "doc_alert_appt_123"
    assert payload[0]["patientName"] == "Amaka Obi"


def test_update_doctor_alert(client):
    client.app.dependency_overrides[get_current_doctor_user] = override_doctor_access
    client.app.dependency_overrides[get_reminder_service] = override_reminder_service

    response = client.patch(
        "/api/v1/doctor/alerts/doc_alert_appt_123",
        headers={"Authorization": "Bearer test-token:doctor-user"},
        json={"status": "read"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "doc_alert_appt_123"
    assert payload["status"] == "read"
