from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timedelta, timezone

from app.repositories.availability_slot_repo import AvailabilitySlotRepository


LOCAL_TIMEZONE = timezone(timedelta(hours=1))
NON_BOOKED_SLOT_STATUSES = {"available", "blocked"}


@dataclass(frozen=True)
class ExpiredSlotCleanupResult:
    checked: int
    matched: int
    deleted: int


class ExpiredSlotCleanupService:
    def __init__(
        self,
        *,
        slot_repo: AvailabilitySlotRepository,
    ) -> None:
        self.slot_repo = slot_repo

    def cleanup_expired_non_booked_slots(
        self,
        *,
        now: datetime | None = None,
        grace_hours: int = 24,
        department_id: str | None = None,
        doctor_id: str | None = None,
        apply: bool = False,
    ) -> ExpiredSlotCleanupResult:
        slots = self.list_expired_non_booked_slots(
            now=now,
            grace_hours=grace_hours,
            department_id=department_id,
            doctor_id=doctor_id,
        )
        checked_slots = self.slot_repo.list_all(
            department_id=department_id,
            doctor_id=doctor_id,
        )

        deleted = 0
        if apply:
            for slot in slots:
                slot_id = str(slot.get("id", "")).strip()
                if not slot_id:
                    continue
                self.slot_repo.delete(slot_id)
                deleted += 1

        return ExpiredSlotCleanupResult(
            checked=len(checked_slots),
            matched=len(slots),
            deleted=deleted,
        )

    def list_expired_non_booked_slots(
        self,
        *,
        now: datetime | None = None,
        grace_hours: int = 24,
        department_id: str | None = None,
        doctor_id: str | None = None,
    ) -> list[dict]:
        current_time = now or datetime.now(LOCAL_TIMEZONE)
        cutoff = current_time - timedelta(hours=grace_hours)

        slots = self.slot_repo.list_all(
            department_id=department_id,
            doctor_id=doctor_id,
        )
        return [
            slot
            for slot in slots
            if self._is_expired_non_booked_slot(slot, cutoff=cutoff)
        ]

    def _is_expired_non_booked_slot(
        self,
        slot: dict,
        *,
        cutoff: datetime,
    ) -> bool:
        normalized_status = str(slot.get("status", "")).strip().lower()
        if normalized_status not in NON_BOOKED_SLOT_STATUSES:
            return False

        slot_date = str(slot.get("date", "")).strip()
        end_time = str(slot.get("endTime", "")).strip()
        if not slot_date or not end_time:
            return False

        try:
            slot_end = datetime.fromisoformat(f"{slot_date}T{end_time}:00").replace(
                tzinfo=LOCAL_TIMEZONE
            )
        except ValueError:
            return False

        return slot_end <= cutoff
