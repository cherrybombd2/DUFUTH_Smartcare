from __future__ import annotations

import argparse
from pathlib import Path
import sys

sys.path.append(str(Path(__file__).resolve().parents[1]))

from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.services.expired_slot_cleanup_service import (
    ExpiredSlotCleanupService,
    NON_BOOKED_SLOT_STATUSES,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Find and optionally delete expired non-booked availability slots "
            "such as available or blocked slots."
        )
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Actually delete the expired slots. Default mode is dry-run only.",
    )
    parser.add_argument(
        "--grace-hours",
        type=int,
        default=24,
        help="Only clean slots whose end time is older than this many hours.",
    )
    parser.add_argument(
        "--department-id",
        type=str,
        default=None,
        help="Optional: limit cleanup to one department.",
    )
    parser.add_argument(
        "--doctor-id",
        type=str,
        default=None,
        help="Optional: limit cleanup to one doctor.",
    )
    parser.add_argument(
        "--verbose",
        action="store_true",
        help="Print each expired slot candidate.",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    repo = AvailabilitySlotRepository()
    service = ExpiredSlotCleanupService(slot_repo=repo)

    expired = service.list_expired_non_booked_slots(
        grace_hours=args.grace_hours,
        department_id=args.department_id,
        doctor_id=args.doctor_id,
    )

    result = service.cleanup_expired_non_booked_slots(
        grace_hours=args.grace_hours,
        department_id=args.department_id,
        doctor_id=args.doctor_id,
        apply=args.apply,
    )

    if result.matched == 0:
        print("No expired non-booked slots found.")
        return

    for slot in expired:
        if args.verbose:
            print(
                f"{slot.get('id')} | {slot.get('departmentId')} | {slot.get('doctorId')} | "
                f"{slot.get('date')} {slot.get('startTime')}-{slot.get('endTime')} | "
                f"{str(slot.get('status', '')).lower()}"
            )

    if not args.apply:
        print(
            f"Dry run complete. Found {result.matched} expired non-booked slots "
            f"older than {args.grace_hours} hour(s). "
            "Run again with --apply to delete them."
        )
        return

    status_labels = ", ".join(sorted(NON_BOOKED_SLOT_STATUSES))
    print(
        f"Deleted {result.deleted} expired slot(s) with statuses: {status_labels}."
    )


if __name__ == "__main__":
    main()
