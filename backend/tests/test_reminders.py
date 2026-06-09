from app.core.dependencies import get_reminder_service


class FakeReminderService:
    def list_patient_reminders(
        self,
        uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "rem_appt_123",
                "appointmentId": "appt_123",
                "patientUid": uid,
                "departmentName": "Cardiology",
                "doctorName": "Dr. Emily Roberts",
                "appointmentDate": "2026-05-07",
                "startTime": "10:00",
                "endTime": "10:30",
                "remindAt": "2026-05-07T08:00:00+00:00",
                "title": "Upcoming appointment reminder",
                "message": "You have an appointment with Dr. Emily Roberts on 2026-05-07 at 10:00.",
                "type": "appointment_reminder",
                "status": "pending",
            }
        ]

    def update_reminder(self, *, auth_user, reminder_id: str, payload) -> dict:
        return {
            "id": reminder_id,
            "appointmentId": "appt_123",
            "patientUid": auth_user.uid,
            "departmentName": "Cardiology",
            "doctorName": "Dr. Emily Roberts",
            "appointmentDate": "2026-05-07",
            "startTime": "10:00",
            "endTime": "10:30",
            "remindAt": "2026-05-07T08:00:00+00:00",
            "title": "Upcoming appointment reminder",
            "message": "You have an appointment with Dr. Emily Roberts on 2026-05-07 at 10:00.",
            "type": "appointment_reminder",
            "status": payload.status,
        }


def override_reminder_service() -> FakeReminderService:
    return FakeReminderService()


def test_list_my_reminders(client):
    client.app.dependency_overrides[get_reminder_service] = override_reminder_service

    response = client.get(
        "/api/v1/reminders/me",
        headers={"Authorization": "Bearer test-token:test-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["id"] == "rem_appt_123"
    assert payload[0]["status"] == "pending"


def test_update_my_reminder(client):
    client.app.dependency_overrides[get_reminder_service] = override_reminder_service

    response = client.patch(
        "/api/v1/reminders/rem_appt_123",
        headers={"Authorization": "Bearer test-token:test-user"},
        json={"status": "read"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "rem_appt_123"
    assert payload["status"] == "read"
