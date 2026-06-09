from __future__ import annotations

from datetime import datetime, timezone
from uuid import uuid4

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class AppointmentRepository:
    collection_name = "appointments"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def create(self, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        appointment_id = data.get("id") or f"appt_{uuid4().hex[:12]}"
        payload = {
            **data,
            "id": appointment_id,
            "createdAt": now,
            "updatedAt": now,
        }
        self.client.collection(self.collection_name).document(appointment_id).set(payload)
        return payload

    def get_by_id(self, appointment_id: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(appointment_id).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def update(self, appointment_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(appointment_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
            },
            merge=True,
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = appointment_id
        return fresh

    def list_for_patient(
        self,
        patient_uid: str,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where("patientUid", "==", patient_uid)

        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(
            items,
            key=lambda item: (
                str(item.get("appointmentDate", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def list_for_doctor(
        self,
        doctor_id: str,
        *,
        appointment_date: str | None = None,
        status: str | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where("doctorId", "==", doctor_id)
        if appointment_date:
            query = query.where("appointmentDate", "==", appointment_date)
        if status:
            query = query.where("status", "==", status)

        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(
            items,
            key=lambda item: (
                str(item.get("appointmentDate", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def list_all(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        appointment_date: str | None = None,
        status: str | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name)
        if department_id:
            query = query.where("departmentId", "==", department_id)
        if doctor_id:
            query = query.where("doctorId", "==", doctor_id)
        if appointment_date:
            query = query.where("appointmentDate", "==", appointment_date)
        if status:
            query = query.where("status", "==", status)

        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(
            items,
            key=lambda item: (
                str(item.get("appointmentDate", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def count_future_active_for_doctor(self, doctor_id: str, *, from_date: str) -> int:
        count = 0
        query = (
            self.client.collection(self.collection_name)
            .where("doctorId", "==", doctor_id)
            .where("appointmentDate", ">=", from_date)
        )
        for snapshot in query.stream():
            item = snapshot.to_dict() or {}
            if item.get("status") == "cancelled":
                continue
            count += 1
        return count

    def has_any_for_department(self, department_id: str) -> bool:
        query = (
            self.client.collection(self.collection_name)
            .where("departmentId", "==", department_id)
            .limit(1)
        )
        for _ in query.stream():
            return True
        return False
