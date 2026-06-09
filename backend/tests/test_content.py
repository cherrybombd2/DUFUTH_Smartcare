from app.core.dependencies import get_content_service


class FakeContentService:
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


def override_content_service() -> FakeContentService:
    return FakeContentService()


def test_get_hospital_info(client):
    client.app.dependency_overrides[get_content_service] = override_content_service

    response = client.get("/api/v1/hospital-info")

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["hospitalName"] == "DUFUTH"
    assert payload["workingHours"] == "Mon-Fri, 8:00 AM - 5:00 PM"


def test_list_faq_items(client):
    client.app.dependency_overrides[get_content_service] = override_content_service

    response = client.get("/api/v1/faq")

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["question"] == "How do I book?"
