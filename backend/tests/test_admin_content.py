from app.core.dependencies import get_admin_content_service
from app.core.dependencies import get_user_repository


class FakeAdminContentService:
    def get_hospital_info(self) -> dict:
        return {
            "id": "hospital_info",
            "hospitalName": "DUFUTH",
            "tagline": "Care with confidence",
            "address": "Federal Teaching Hospital Road",
            "phone": "+2348000000000",
            "email": "support@example.com",
            "emergencyPhone": "+2348111111111",
            "workingHours": "Mon-Fri, 8:00 AM - 5:00 PM",
            "visitingHours": "Daily, 4:00 PM - 6:00 PM",
            "website": "https://example.com",
            "directions": "Main gate, administrative block",
            "about": "Teaching hospital appointment platform",
            "notice": "Bring a valid ID to your first appointment.",
        }

    def upsert_hospital_info(self, payload) -> dict:
        return {
            "id": "hospital_info",
            "hospitalName": payload.hospital_name,
            "tagline": payload.tagline,
            "address": payload.address,
            "phone": payload.phone,
            "email": payload.email,
            "emergencyPhone": payload.emergency_phone,
            "workingHours": payload.working_hours,
            "visitingHours": payload.visiting_hours,
            "website": payload.website,
            "directions": payload.directions,
            "about": payload.about,
            "notice": payload.notice,
        }

    def list_faq_items(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return [
            {
                "id": "faq_001",
                "question": "How do I book?",
                "answer": "Use the Book Now flow.",
                "category": "Appointments",
                "sortOrder": 1,
                "isActive": True,
            }
        ]

    def create_faq_item(self, payload) -> dict:
        return {
            "id": "faq_002",
            "question": payload.question,
            "answer": payload.answer,
            "category": payload.category,
            "sortOrder": payload.sort_order,
            "isActive": payload.is_active,
        }

    def update_faq_item(self, faq_id: str, payload) -> dict:
        return {
            "id": faq_id,
            "question": payload.question or "Updated question",
            "answer": payload.answer or "Updated answer",
            "category": payload.category,
            "sortOrder": payload.sort_order if payload.sort_order is not None else 2,
            "isActive": payload.is_active if payload.is_active is not None else True,
        }


class FakeUserRepository:
    def get_by_id(self, uid: str) -> dict | None:
        if uid == "admin-user":
            return {
                "uid": uid,
                "role": "admin",
                "fullName": "Admin User",
                "email": "admin@example.com",
                "status": "active",
            }
        return None


def override_admin_content_service() -> FakeAdminContentService:
    return FakeAdminContentService()


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_get_admin_hospital_info(client):
    client.app.dependency_overrides[get_admin_content_service] = (
        override_admin_content_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get("/api/v1/admin/hospital-info", headers=_admin_headers())

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["hospitalName"] == "DUFUTH"


def test_upsert_admin_hospital_info(client):
    client.app.dependency_overrides[get_admin_content_service] = (
        override_admin_content_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.put(
        "/api/v1/admin/hospital-info",
        headers=_admin_headers(),
        json={
            "hospital_name": "DUFUTH SmartCare",
            "tagline": "Book with ease",
            "address": "Federal Teaching Hospital Road",
            "phone": "+2348000000000",
            "email": "support@example.com",
            "emergency_phone": "+2348111111111",
            "working_hours": "Mon-Fri",
            "visiting_hours": "Daily",
            "website": "https://example.com",
            "directions": "Main gate",
            "about": "About DUFUTH",
            "notice": "Notice text",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["hospitalName"] == "DUFUTH SmartCare"


def test_list_admin_faq_items(client):
    client.app.dependency_overrides[get_admin_content_service] = (
        override_admin_content_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get("/api/v1/admin/faq", headers=_admin_headers())

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["category"] == "Appointments"


def test_create_admin_faq_item(client):
    client.app.dependency_overrides[get_admin_content_service] = (
        override_admin_content_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.post(
        "/api/v1/admin/faq",
        headers=_admin_headers(),
        json={
            "question": "Where is the hospital?",
            "answer": "Main gate area.",
            "category": "General",
            "sort_order": 2,
            "is_active": True,
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    payload = response.json()
    assert payload["id"] == "faq_002"
    assert payload["question"] == "Where is the hospital?"


def test_update_admin_faq_item(client):
    client.app.dependency_overrides[get_admin_content_service] = (
        override_admin_content_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.patch(
        "/api/v1/admin/faq/faq_001",
        headers=_admin_headers(),
        json={
            "question": "Updated question",
            "answer": "Updated answer",
            "category": "Support",
            "sort_order": 5,
            "is_active": False,
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["sortOrder"] == 5
    assert payload["isActive"] is False
