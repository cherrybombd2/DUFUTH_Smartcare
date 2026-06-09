from __future__ import annotations

from datetime import date, timedelta, datetime, timezone
from pathlib import Path
import sys

sys.path.append(str(Path(__file__).resolve().parents[1]))

from app.core.firebase import get_firestore_client


def seed_departments() -> None:
    client = get_firestore_client()
    collection = client.collection("departments")
    now = datetime.now(timezone.utc)
    departments = [
        {
            "id": "cardiology",
            "name": "Cardiology",
            "description": "Heart, blood pressure, and circulation care.",
            "icon": "favorite",
            "isActive": True,
        },
        {
            "id": "pediatrics",
            "name": "Pediatrics",
            "description": "Child health consultations and follow-up visits.",
            "icon": "child_care",
            "isActive": True,
        },
        {
            "id": "general-medicine",
            "name": "General Medicine",
            "description": "Routine physician review and first-contact care.",
            "icon": "medical_services",
            "isActive": True,
        },
    ]

    for item in departments:
        collection.document(item["id"]).set(
            {
                **item,
                "updatedAt": now,
            },
            merge=True,
        )


def seed_doctors() -> None:
    client = get_firestore_client()
    collection = client.collection("doctor_profiles")
    now = datetime.now(timezone.utc)
    doctors = [
        {
            "id": "dr-emily-roberts",
            "departmentId": "cardiology",
            "fullName": "Dr. Emily Roberts",
            "specialty": "Cardiologist",
            "bio": "Consultant cardiologist focused on hypertension and follow-up care.",
            "consultationMode": "in_person",
            "yearsOfExperience": 12,
            "isActive": True,
        },
        {
            "id": "dr-james-adebayo",
            "departmentId": "pediatrics",
            "fullName": "Dr. James Adebayo",
            "specialty": "Pediatrician",
            "bio": "Routine child wellness visits and pediatric follow-up care.",
            "consultationMode": "in_person",
            "yearsOfExperience": 9,
            "isActive": True,
        },
        {
            "id": "dr-fatima-yusuf",
            "departmentId": "general-medicine",
            "fullName": "Dr. Fatima Yusuf",
            "specialty": "General Physician",
            "bio": "Adult consultations, referrals, and ongoing medical review.",
            "consultationMode": "in_person",
            "yearsOfExperience": 10,
            "isActive": True,
        },
    ]

    for item in doctors:
        collection.document(item["id"]).set(
            {
                **item,
                "updatedAt": now,
            },
            merge=True,
        )


def seed_slots() -> None:
    client = get_firestore_client()
    collection = client.collection("availability_slots")
    now = datetime.now(timezone.utc)
    base_date = date.today()
    templates = [
        ("cardiology", "dr-emily-roberts", ["09:00", "10:00", "11:00"]),
        ("pediatrics", "dr-james-adebayo", ["10:00", "11:00", "13:00"]),
        ("general-medicine", "dr-fatima-yusuf", ["09:30", "12:00", "14:00"]),
    ]

    for day_offset in range(5):
        slot_date = (base_date + timedelta(days=day_offset)).isoformat()
        for department_id, doctor_id, times in templates:
            for time_value in times:
                slot_id = f"{doctor_id}-{slot_date}-{time_value.replace(':', '')}"
                end_hour, end_minute = map(int, time_value.split(":"))
                end_minute += 30
                if end_minute >= 60:
                    end_hour += 1
                    end_minute -= 60
                end_time = f"{end_hour:02d}:{end_minute:02d}"
                collection.document(slot_id).set(
                    {
                        "departmentId": department_id,
                        "doctorId": doctor_id,
                        "date": slot_date,
                        "startTime": time_value,
                        "endTime": end_time,
                        "status": "available",
                        "updatedAt": now,
                    },
                    merge=True,
                )


if __name__ == "__main__":
    seed_departments()
    seed_doctors()
    seed_slots()
    print("Demo booking data seeded successfully.")
