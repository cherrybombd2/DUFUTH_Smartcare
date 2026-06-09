from app.core.dependencies import get_admin_doctor_service
from app.core.dependencies import get_user_repository


class FakeAdminDoctorService:
    def list_doctors(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return [
            {
                "id": "dr-emily-roberts",
                "departmentId": "cardiology",
                "fullName": "Dr. Emily Roberts",
                "linkedAccountEmail": "emily@example.com",
                "linkedAccountName": "Dr. Emily Roberts",
                "specialty": "Cardiologist",
                "bio": "Heart specialist",
                "consultationMode": "in_person",
                "yearsOfExperience": 12,
                "isActive": True,
            }
        ]

    def create_doctor(self, payload) -> dict:
        return {
            "id": "dr-james-adebayo",
            "departmentId": payload.department_id,
            "fullName": payload.full_name,
            "specialty": payload.specialty,
            "bio": payload.bio,
            "consultationMode": payload.consultation_mode,
            "yearsOfExperience": payload.years_of_experience,
            "isActive": payload.is_active,
        }

    def update_doctor(self, doctor_id: str, payload) -> dict:
        return {
            "id": doctor_id,
            "departmentId": payload.department_id or "cardiology",
            "fullName": payload.full_name or "Dr. Emily Roberts",
            "specialty": payload.specialty or "Cardiologist",
            "bio": payload.bio,
            "consultationMode": payload.consultation_mode or "in_person",
            "yearsOfExperience": payload.years_of_experience or 12,
            "isActive": payload.is_active if payload.is_active is not None else True,
        }

    def search_linkable_users_by_email(
        self,
        email_query: str,
        *,
        exclude_doctor_id: str | None = None,
    ) -> list[dict]:
        if "tenma" not in email_query.lower():
            return []
        return [
            {
                "uid": "user-tenma",
                "fullName": "Dr Tenma",
                "email": "drtenma@example.com",
                "role": "patient",
                "status": "active",
                "gender": "male",
            }
        ]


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


def override_admin_doctor_service() -> FakeAdminDoctorService:
    return FakeAdminDoctorService()


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_list_admin_doctors(client):
    client.app.dependency_overrides[get_admin_doctor_service] = (
        override_admin_doctor_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get("/api/v1/admin/doctors", headers=_admin_headers())

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["id"] == "dr-emily-roberts"


def test_create_admin_doctor(client):
    client.app.dependency_overrides[get_admin_doctor_service] = (
        override_admin_doctor_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.post(
        "/api/v1/admin/doctors",
        headers=_admin_headers(),
        json={
            "department_id": "cardiology",
            "full_name": "Dr. James Adebayo",
            "specialty": "Pediatrician",
            "bio": "Child specialist",
            "consultation_mode": "in_person",
            "years_of_experience": 8,
            "is_active": True,
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    payload = response.json()
    assert payload["id"] == "dr-james-adebayo"
    assert payload["departmentId"] == "cardiology"


def test_update_admin_doctor(client):
    client.app.dependency_overrides[get_admin_doctor_service] = (
        override_admin_doctor_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.patch(
        "/api/v1/admin/doctors/dr-emily-roberts",
        headers=_admin_headers(),
        json={
            "specialty": "Senior Cardiologist",
            "is_active": False,
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "dr-emily-roberts"
    assert payload["isActive"] is False


def test_search_admin_users_by_email(client):
    client.app.dependency_overrides[get_admin_doctor_service] = (
        override_admin_doctor_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get(
        "/api/v1/admin/users/search?email=tenma",
        headers=_admin_headers(),
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 1
    assert payload[0]["uid"] == "user-tenma"
    assert payload[0]["email"] == "drtenma@example.com"
