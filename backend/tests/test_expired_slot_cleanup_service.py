from datetime import datetime, timedelta, timezone

from app.services.expired_slot_cleanup_service import ExpiredSlotCleanupService


LOCAL_TIMEZONE = timezone(timedelta(hours=1))


class FakeAvailabilitySlotRepo:
    def __init__(self, slots: list[dict]) -> None:
        self._slots = slots
        self.deleted_ids: list[str] = []

    def list_all(self, *, department_id=None, doctor_id=None, slot_date=None):
        items = list(self._slots)
        if department_id:
            items = [item for item in items if item.get("departmentId") == department_id]
        if doctor_id:
            items = [item for item in items if item.get("doctorId") == doctor_id]
        if slot_date:
            items = [item for item in items if item.get("date") == slot_date]
        return items

    def delete(self, slot_id: str) -> None:
        self.deleted_ids.append(slot_id)


def test_cleanup_matches_only_expired_non_booked_slots():
    repo = FakeAvailabilitySlotRepo(
        [
            {
                "id": "slot-available-old",
                "departmentId": "cardiology",
                "doctorId": "dr-1",
                "date": "2026-06-04",
                "startTime": "09:00",
                "endTime": "10:00",
                "status": "available",
            },
            {
                "id": "slot-blocked-old",
                "departmentId": "cardiology",
                "doctorId": "dr-1",
                "date": "2026-06-04",
                "startTime": "10:00",
                "endTime": "11:00",
                "status": "blocked",
            },
            {
                "id": "slot-booked-old",
                "departmentId": "cardiology",
                "doctorId": "dr-1",
                "date": "2026-06-04",
                "startTime": "11:00",
                "endTime": "12:00",
                "status": "booked",
            },
            {
                "id": "slot-available-fresh",
                "departmentId": "cardiology",
                "doctorId": "dr-1",
                "date": "2026-06-07",
                "startTime": "12:00",
                "endTime": "13:00",
                "status": "available",
            },
        ]
    )
    service = ExpiredSlotCleanupService(slot_repo=repo)

    result = service.cleanup_expired_non_booked_slots(
        now=datetime(2026, 6, 7, 13, 30, tzinfo=LOCAL_TIMEZONE),
        grace_hours=24,
        apply=False,
    )

    assert result.checked == 4
    assert result.matched == 2
    assert result.deleted == 0


def test_cleanup_deletes_matching_slots_when_apply_is_true():
    repo = FakeAvailabilitySlotRepo(
        [
            {
                "id": "slot-available-old",
                "departmentId": "cardiology",
                "doctorId": "dr-1",
                "date": "2026-06-04",
                "startTime": "09:00",
                "endTime": "10:00",
                "status": "available",
            },
            {
                "id": "slot-blocked-old",
                "departmentId": "cardiology",
                "doctorId": "dr-2",
                "date": "2026-06-04",
                "startTime": "10:00",
                "endTime": "11:00",
                "status": "blocked",
            },
        ]
    )
    service = ExpiredSlotCleanupService(slot_repo=repo)

    result = service.cleanup_expired_non_booked_slots(
        now=datetime(2026, 6, 7, 13, 30, tzinfo=LOCAL_TIMEZONE),
        grace_hours=24,
        department_id="cardiology",
        apply=True,
    )

    assert result.checked == 2
    assert result.matched == 2
    assert result.deleted == 2
    assert repo.deleted_ids == ["slot-available-old", "slot-blocked-old"]
