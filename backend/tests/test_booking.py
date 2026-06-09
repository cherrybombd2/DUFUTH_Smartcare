from app.core.dependencies import get_booking_service


class FakeBookingService:
    def list_departments(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return [
            {
                "id": "cardiology",
                "name": "Cardiology",
                "description": "Heart and blood pressure care",
                "icon": "favorite",
                "isActive": True,
            }
        ]

    def list_doctors(
        self,
        department_id: str | None = None,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "dr-emily-roberts",
                "departmentId": department_id or "cardiology",
                "fullName": "Dr. Emily Roberts",
                "specialty": "Cardiologist",
                "bio": "Consultant cardiologist",
                "consultationMode": "in_person",
                "yearsOfExperience": 12,
                "isActive": True,
            }
        ]

    def list_availability_slots(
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
                "id": "slot-1000",
                "departmentId": department_id or "cardiology",
                "doctorId": doctor_id or "dr-emily-roberts",
                "date": slot_date or "2026-05-06",
                "startTime": "10:00",
                "endTime": "10:30",
                "status": "available",
            }
        ]

    def create_appointment(self, *, auth_user, payload) -> dict:
        return {
            "id": "appt_1234567890ab",
            "patientUid": auth_user.uid,
            "departmentId": payload.department_id,
            "departmentName": "Cardiology",
            "doctorId": payload.doctor_id,
            "doctorName": "Dr. Emily Roberts",
            "slotId": payload.slot_id,
            "appointmentDate": "2026-05-06",
            "startTime": "10:00",
            "endTime": "10:30",
            "status": "booked",
        }

    def list_patient_appointments(
        self,
        uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return [
            {
                "id": "appt_1234567890ab",
                "patientUid": uid,
                "departmentId": "cardiology",
                "departmentName": "Cardiology",
                "doctorId": "dr-emily-roberts",
                "doctorName": "Dr. Emily Roberts",
                "slotId": "slot-1000",
                "appointmentDate": "2026-05-06",
                "startTime": "10:00",
                "endTime": "10:30",
                "status": "booked",
            }
        ]

    def cancel_appointment(self, *, auth_user, appointment_id: str) -> dict:
        return {
            "id": appointment_id,
            "patientUid": auth_user.uid,
            "departmentId": "cardiology",
            "departmentName": "Cardiology",
            "doctorId": "dr-emily-roberts",
            "doctorName": "Dr. Emily Roberts",
            "slotId": "slot-1000",
            "appointmentDate": "2026-05-06",
            "startTime": "10:00",
            "endTime": "10:30",
            "status": "cancelled",
        }

    def reschedule_appointment(self, *, auth_user, appointment_id: str, payload) -> dict:
        return {
            "id": appointment_id,
            "patientUid": auth_user.uid,
            "departmentId": payload.department_id,
            "departmentName": "Cardiology",
            "doctorId": payload.doctor_id,
            "doctorName": "Dr. Emily Roberts",
            "slotId": payload.slot_id,
            "appointmentDate": "2026-05-07",
            "startTime": "11:00",
            "endTime": "11:30",
            "status": "booked",
        }


class BookingServiceDepartmentFilterHarness:
    def __init__(self) -> None:
        self.department_repo = _FakeDepartmentRepository()
        self.doctor_repo = _FakeDoctorRepository()
        self.slot_repo = _FakeSlotRepository()
        self.notification_service = _LifecycleNotificationService()

    def build(self):
        from app.services.booking_service import BookingService

        return BookingService(
            department_repo=self.department_repo,
            doctor_repo=self.doctor_repo,
            slot_repo=self.slot_repo,
            appointment_repo=None,  # unused in these tests
            user_repo=None,  # unused in these tests
            patient_repo=None,  # unused in these tests
            reminder_repo=None,  # unused in these tests
            notification_service=self.notification_service,
        )


class BookingServiceReminderLifecycleHarness:
    def __init__(self) -> None:
        self.department_repo = _LifecycleDepartmentRepository()
        self.doctor_repo = _LifecycleDoctorRepository()
        self.slot_repo = _LifecycleSlotRepository()
        self.appointment_repo = _LifecycleAppointmentRepository()
        self.user_repo = _LifecycleUserRepository()
        self.patient_repo = _LifecyclePatientRepository()
        self.reminder_repo = _LifecycleReminderRepository()
        self.notification_service = _LifecycleNotificationService()

    def build(self):
        from app.services.booking_service import BookingService

        return BookingService(
            department_repo=self.department_repo,
            doctor_repo=self.doctor_repo,
            slot_repo=self.slot_repo,
            appointment_repo=self.appointment_repo,
            user_repo=self.user_repo,
            patient_repo=self.patient_repo,
            reminder_repo=self.reminder_repo,
            notification_service=self.notification_service,
        )


class _FakeDepartmentRepository:
    def list_active(self, *, limit: int | None = None, offset: int = 0) -> list[dict]:
        return [
            {"id": "cardiology", "name": "Cardiology", "isActive": True},
        ]

    def get_by_id(self, department_id: str) -> dict | None:
        data = {
            "cardiology": {"id": "cardiology", "name": "Cardiology", "isActive": True},
            "closed-dept": {"id": "closed-dept", "name": "Closed", "isActive": False},
        }
        return data.get(department_id)


class _FakeDoctorRepository:
    def list_active(
        self,
        department_id: str | None = None,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        data = [
            {"id": "doc-open", "departmentId": "cardiology", "isActive": True},
            {"id": "doc-hidden", "departmentId": "closed-dept", "isActive": True},
        ]
        if department_id:
            return [item for item in data if item["departmentId"] == department_id]
        return data


class _FakeSlotRepository:
    def list_available(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        slot_date: str | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        data = [
            {
                "id": "slot-open",
                "departmentId": "cardiology",
                "doctorId": "doc-open",
                "date": slot_date or "2026-05-06",
                "startTime": "10:00",
                "endTime": "10:30",
                "status": "available",
            },
            {
                "id": "slot-hidden",
                "departmentId": "closed-dept",
                "doctorId": "doc-hidden",
                "date": slot_date or "2026-05-06",
                "startTime": "11:00",
                "endTime": "11:30",
                "status": "available",
            },
        ]
        filtered = data
        if department_id:
            filtered = [item for item in filtered if item["departmentId"] == department_id]
        if doctor_id:
            filtered = [item for item in filtered if item["doctorId"] == doctor_id]
        return filtered


class _LifecycleDepartmentRepository:
    def get_by_id(self, department_id: str) -> dict | None:
        if department_id != "cardiology":
            return None
        return {"id": "cardiology", "name": "Cardiology", "isActive": True}

    def list_active(self, *, limit: int | None = None, offset: int = 0) -> list[dict]:
        return [{"id": "cardiology", "name": "Cardiology", "isActive": True}]


class _LifecycleDoctorRepository:
    def get_by_id(self, doctor_id: str) -> dict | None:
        if doctor_id != "dr-emily":
            return None
        return {
            "id": "dr-emily",
            "fullName": "Dr. Emily Roberts",
            "departmentId": "cardiology",
            "userId": "doctor-user",
            "isActive": True,
        }

    def list_active(
        self,
        department_id: str | None = None,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        return [self.get_by_id("dr-emily")]


class _LifecycleSlotRepository:
    def __init__(self) -> None:
        self.slots = {
            "slot-1": {
                "id": "slot-1",
                "departmentId": "cardiology",
                "doctorId": "dr-emily",
                "date": "2026-05-08",
                "startTime": "10:00",
                "endTime": "10:30",
                "status": "available",
            },
            "slot-2": {
                "id": "slot-2",
                "departmentId": "cardiology",
                "doctorId": "dr-emily",
                "date": "2026-05-09",
                "startTime": "11:00",
                "endTime": "11:30",
                "status": "available",
            },
        }

    def get_by_id(self, slot_id: str) -> dict | None:
        return self.slots.get(slot_id)

    def mark_booked(self, slot_id: str, *, patient_uid: str, appointment_id: str) -> None:
        self.slots[slot_id]["status"] = "booked"

    def mark_available(self, slot_id: str) -> None:
        self.slots[slot_id]["status"] = "available"

    def list_available(
        self,
        *,
        department_id=None,
        doctor_id=None,
        slot_date=None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        return [slot for slot in self.slots.values() if slot["status"] == "available"]


class _LifecycleAppointmentRepository:
    def __init__(self) -> None:
        self.items: dict[str, dict] = {}

    def create(self, data: dict) -> dict:
        self.items[data["id"]] = dict(data)
        return self.items[data["id"]]

    def get_by_id(self, appointment_id: str) -> dict | None:
        return self.items.get(appointment_id)

    def update(self, appointment_id: str, data: dict) -> dict:
        self.items[appointment_id] = {
            **self.items[appointment_id],
            **data,
        }
        return self.items[appointment_id]

    def list_for_patient(
        self,
        patient_uid: str,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        return [item for item in self.items.values() if item["patientUid"] == patient_uid]


class _LifecycleUserRepository:
    def get_by_id(self, uid: str) -> dict | None:
        if uid == "doctor-user":
            return {"uid": uid, "role": "doctor", "fullName": "Dr. Emily Roberts"}
        return {"uid": uid, "role": "patient", "fullName": "Jane Doe"}


class _LifecyclePatientRepository:
    def get_by_user_id(self, uid: str) -> dict | None:
        return {"id": "patient-1", "userId": uid}


class _LifecycleReminderRepository:
    def __init__(self) -> None:
        self.items: dict[str, dict] = {}

    def upsert(self, reminder_id: str, data: dict) -> dict:
        self.items[reminder_id] = {
            **self.items.get(reminder_id, {"id": reminder_id}),
            **data,
            "id": reminder_id,
        }
        return self.items[reminder_id]

    def get_by_id(self, reminder_id: str) -> dict | None:
        return self.items.get(reminder_id)

    def update(self, reminder_id: str, data: dict) -> dict:
        return self.upsert(reminder_id, data)


class _LifecycleNotificationService:
    def __init__(self) -> None:
        self.sent: list[dict] = []

    def send_to_user(self, *, user_uid: str, title: str, body: str, data=None) -> int:
        self.sent.append(
            {
                "user_uid": user_uid,
                "title": title,
                "body": body,
                "data": data or {},
            }
        )
        return 1


def override_booking_service() -> FakeBookingService:
    return FakeBookingService()


def test_list_departments(client):
    client.app.dependency_overrides[get_booking_service] = override_booking_service

    response = client.get("/api/v1/departments")

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload[0]["id"] == "cardiology"
    assert payload[0]["isActive"] is True


def test_create_appointment(client):
    client.app.dependency_overrides[get_booking_service] = override_booking_service

    response = client.post(
        "/api/v1/appointments",
        headers={"Authorization": "Bearer test-token:test-user"},
        json={
            "department_id": "cardiology",
            "doctor_id": "dr-emily-roberts",
            "slot_id": "slot-1000",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    payload = response.json()
    assert payload["patientUid"] == "test-user"
    assert payload["slotId"] == "slot-1000"


def test_cancel_appointment(client):
    client.app.dependency_overrides[get_booking_service] = override_booking_service

    response = client.post(
        "/api/v1/appointments/appt_1234567890ab/cancel",
        headers={"Authorization": "Bearer test-token:test-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "appt_1234567890ab"
    assert payload["status"] == "cancelled"


def test_reschedule_appointment(client):
    client.app.dependency_overrides[get_booking_service] = override_booking_service

    response = client.post(
        "/api/v1/appointments/appt_1234567890ab/reschedule",
        headers={"Authorization": "Bearer test-token:test-user"},
        json={
            "department_id": "cardiology",
            "doctor_id": "dr-emily-roberts",
            "slot_id": "slot-1100",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "appt_1234567890ab"
    assert payload["slotId"] == "slot-1100"
    assert payload["status"] == "booked"


def test_list_doctors_hides_doctors_from_inactive_departments():
    harness = BookingServiceDepartmentFilterHarness()
    service = harness.build()

    doctors = service.list_doctors()

    assert [doctor["id"] for doctor in doctors] == ["doc-open"]


def test_list_availability_hides_slots_from_inactive_departments():
    harness = BookingServiceDepartmentFilterHarness()
    service = harness.build()

    slots = service.list_availability_slots()

    assert [slot["id"] for slot in slots] == ["slot-open"]


def test_booking_lifecycle_creates_updates_and_cancels_reminder():
    harness = BookingServiceReminderLifecycleHarness()
    service = harness.build()
    from app.core.security import AuthenticatedUser
    from app.schemas.booking import AppointmentCreateRequest

    auth_user = AuthenticatedUser(
        uid="test-user",
        email=None,
        firebase_claims={},
    )

    created = service.create_appointment(
        auth_user=auth_user,
        payload=AppointmentCreateRequest(
            department_id="cardiology",
            doctor_id="dr-emily",
            slot_id="slot-1",
        ),
    )
    reminder_id = f"rem_{created['id']}"
    assert harness.reminder_repo.items[reminder_id]["status"] == "pending"
    assert harness.reminder_repo.items[reminder_id]["appointmentDate"] == "2026-05-08"
    assert len(harness.notification_service.sent) == 2
    assert harness.notification_service.sent[0]["title"] == "Appointment booked"
    assert harness.notification_service.sent[1]["title"] == "New patient booking"

    rescheduled = service.reschedule_appointment(
        auth_user=auth_user,
        appointment_id=created["id"],
        payload=AppointmentCreateRequest(
            department_id="cardiology",
            doctor_id="dr-emily",
            slot_id="slot-2",
        ),
    )
    assert harness.reminder_repo.items[reminder_id]["appointmentDate"] == "2026-05-09"
    assert rescheduled["slotId"] == "slot-2"
    assert len(harness.notification_service.sent) == 4
    assert harness.notification_service.sent[2]["title"] == "Appointment rescheduled"
    assert harness.notification_service.sent[3]["title"] == "Patient rescheduled visit"

    cancelled = service.cancel_appointment(
        auth_user=auth_user,
        appointment_id=created["id"],
    )
    assert cancelled["status"] == "cancelled"
    assert harness.reminder_repo.items[reminder_id]["status"] == "cancelled"
    assert len(harness.notification_service.sent) == 6
    assert harness.notification_service.sent[4]["title"] == "Appointment cancelled"
    assert harness.notification_service.sent[5]["title"] == "Patient cancelled appointment"


def test_reschedule_rejects_department_change():
    harness = BookingServiceReminderLifecycleHarness()
    service = harness.build()
    from app.core.security import AuthenticatedUser
    from app.schemas.booking import AppointmentCreateRequest
    from fastapi import HTTPException

    auth_user = AuthenticatedUser(
        uid="test-user",
        email=None,
        firebase_claims={},
    )

    created = service.create_appointment(
        auth_user=auth_user,
        payload=AppointmentCreateRequest(
            department_id="cardiology",
            doctor_id="dr-emily",
            slot_id="slot-1",
        ),
    )

    try:
        service.reschedule_appointment(
            auth_user=auth_user,
            appointment_id=created["id"],
            payload=AppointmentCreateRequest(
                department_id="neurology",
                doctor_id="dr-emily",
                slot_id="slot-2",
            ),
        )
        assert False, "Expected HTTPException when department changes during reschedule."
    except HTTPException as exc:
        assert exc.status_code == 400
        assert exc.detail == "Rescheduling must stay within the original department."
