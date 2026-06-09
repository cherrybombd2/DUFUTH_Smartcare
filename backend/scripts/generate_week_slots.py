from __future__ import annotations

import argparse
from dataclasses import dataclass
from datetime import date, datetime, time, timedelta
from pathlib import Path
import re
import sys

sys.path.append(str(Path(__file__).resolve().parents[1]))

from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.repositories.doctor_repo import DoctorRepository


@dataclass(frozen=True)
class TimeWindow:
    start: time
    end: time


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=(
            "Generate availability slots for all active doctors for the next week "
            "or any configurable date range."
        )
    )
    parser.add_argument(
        "--days",
        type=int,
        default=7,
        help="Number of calendar days to generate slots for. Default: 7.",
    )
    parser.add_argument(
        "--start-date",
        type=str,
        default=date.today().isoformat(),
        help="Start date in YYYY-MM-DD format. Default: today.",
    )
    parser.add_argument(
        "--slot-minutes",
        type=int,
        default=30,
        help="Length of each slot in minutes. Default: 30.",
    )
    parser.add_argument(
        "--morning-start",
        type=str,
        default="09:00",
        help="Morning session start time. Default: 09:00.",
    )
    parser.add_argument(
        "--morning-end",
        type=str,
        default="12:00",
        help="Morning session end time. Default: 12:00.",
    )
    parser.add_argument(
        "--afternoon-start",
        type=str,
        default="14:00",
        help="Afternoon session start time. Default: 14:00.",
    )
    parser.add_argument(
        "--afternoon-end",
        type=str,
        default="17:00",
        help="Afternoon session end time. Default: 17:00.",
    )
    parser.add_argument(
        "--weekdays-only",
        action="store_true",
        help="Generate slots only for Monday to Friday.",
    )
    parser.add_argument(
        "--doctor-id",
        type=str,
        default=None,
        help="Optional: generate slots for only one doctor id.",
    )
    return parser.parse_args()


def parse_date(value: str) -> date:
    try:
        return date.fromisoformat(value)
    except ValueError as exc:
        raise ValueError(f"Invalid date '{value}'. Use YYYY-MM-DD.") from exc


def parse_clock(value: str) -> time:
    try:
        return time.fromisoformat(value)
    except ValueError as exc:
        raise ValueError(f"Invalid time '{value}'. Use HH:MM.") from exc


def build_windows(args: argparse.Namespace) -> list[TimeWindow]:
    windows = [
        TimeWindow(
            start=parse_clock(args.morning_start),
            end=parse_clock(args.morning_end),
        ),
        TimeWindow(
            start=parse_clock(args.afternoon_start),
            end=parse_clock(args.afternoon_end),
        ),
    ]
    for window in windows:
        if window.start >= window.end:
            raise ValueError("Each time window start must be earlier than its end.")
    return windows


def iter_slot_ranges(
    *,
    slot_date: date,
    windows: list[TimeWindow],
    slot_minutes: int,
) -> list[tuple[str, str]]:
    if slot_minutes <= 0:
        raise ValueError("Slot minutes must be greater than 0.")

    ranges: list[tuple[str, str]] = []
    for window in windows:
        current = datetime.combine(slot_date, window.start)
        window_end = datetime.combine(slot_date, window.end)

        while current + timedelta(minutes=slot_minutes) <= window_end:
            end = current + timedelta(minutes=slot_minutes)
            ranges.append((current.strftime("%H:%M"), end.strftime("%H:%M")))
            current = end

    return ranges


def build_slot_id(*, doctor_id: str, slot_date: str, start_time: str) -> str:
    sanitized_date = re.sub(r"[^0-9]", "", slot_date)
    sanitized_time = re.sub(r"[^0-9]", "", start_time)
    return f"slot-{doctor_id}-{sanitized_date}-{sanitized_time}"


def main() -> None:
    args = parse_args()
    start_date = parse_date(args.start_date)
    windows = build_windows(args)

    doctor_repo = DoctorRepository()
    slot_repo = AvailabilitySlotRepository()

    doctors = doctor_repo.list_active()
    if args.doctor_id:
        doctors = [doctor for doctor in doctors if doctor.get("id") == args.doctor_id]

    if not doctors:
        print("No active doctors found for slot generation.")
        return

    total_created = 0
    total_skipped = 0

    for doctor in doctors:
        doctor_id = str(doctor.get("id", "")).strip()
        department_id = str(doctor.get("departmentId", "")).strip()
        doctor_name = str(doctor.get("fullName", doctor_id)).strip()
        if not doctor_id or not department_id:
            print(f"Skipping doctor record with missing id/department: {doctor!r}")
            continue

        created_for_doctor = 0
        skipped_for_doctor = 0

        for day_offset in range(args.days):
            slot_day = start_date + timedelta(days=day_offset)
            if args.weekdays_only and slot_day.weekday() >= 5:
                continue

            slot_date = slot_day.isoformat()
            for start_time, end_time in iter_slot_ranges(
                slot_date=slot_day,
                windows=windows,
                slot_minutes=args.slot_minutes,
            ):
                slot_id = build_slot_id(
                    doctor_id=doctor_id,
                    slot_date=slot_date,
                    start_time=start_time,
                )
                if slot_repo.get_by_id(slot_id):
                    skipped_for_doctor += 1
                    continue

                slot_repo.create(
                    slot_id,
                    {
                        "departmentId": department_id,
                        "doctorId": doctor_id,
                        "date": slot_date,
                        "startTime": start_time,
                        "endTime": end_time,
                        "status": "available",
                        "bookedBy": None,
                        "appointmentId": None,
                    },
                )
                created_for_doctor += 1

        total_created += created_for_doctor
        total_skipped += skipped_for_doctor
        print(
            f"{doctor_name} ({doctor_id}): created {created_for_doctor} slots, "
            f"skipped {skipped_for_doctor} existing slots."
        )

    print(
        f"Finished generating slots. Created {total_created} new slots and "
        f"skipped {total_skipped} existing slots."
    )


if __name__ == "__main__":
    main()
