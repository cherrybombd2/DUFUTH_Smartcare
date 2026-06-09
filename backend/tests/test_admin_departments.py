from app.core.dependencies import get_admin_department_service
from app.core.dependencies import get_user_repository


class FakeAdminDepartmentService:
    def list_departments(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return [
            {
                "id": "cardiology",
                "name": "Cardiology",
                "description": "Heart care",
                "icon": "favorite",
                "isActive": True,
            },
            {
                "id": "pediatrics",
                "name": "Pediatrics",
                "description": "Child care",
                "icon": "child_care",
                "isActive": False,
            },
        ]

    def create_department(self, payload) -> dict:
        return {
            "id": "radiology",
            "name": payload.name,
            "description": payload.description,
            "icon": payload.icon,
            "isActive": payload.is_active,
        }

    def update_department(self, department_id: str, payload) -> dict:
        return {
            "id": department_id,
            "name": payload.name or "Cardiology",
            "description": payload.description,
            "icon": payload.icon or "favorite",
            "isActive": payload.is_active if payload.is_active is not None else True,
        }


def override_admin_department_service() -> FakeAdminDepartmentService:
    return FakeAdminDepartmentService()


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


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_list_admin_departments(client):
    client.app.dependency_overrides[get_admin_department_service] = (
        override_admin_department_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get("/api/v1/admin/departments", headers=_admin_headers())

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert len(payload) == 2
    assert payload[0]["id"] == "cardiology"


def test_create_admin_department(client):
    client.app.dependency_overrides[get_admin_department_service] = (
        override_admin_department_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.post(
        "/api/v1/admin/departments",
        headers=_admin_headers(),
        json={
            "name": "Radiology",
            "description": "Imaging and scans",
            "icon": "medical_services",
            "is_active": True,
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    payload = response.json()
    assert payload["id"] == "radiology"
    assert payload["name"] == "Radiology"


def test_update_admin_department(client):
    client.app.dependency_overrides[get_admin_department_service] = (
        override_admin_department_service
    )
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.patch(
        "/api/v1/admin/departments/cardiology",
        headers=_admin_headers(),
        json={
            "description": "Updated description",
            "is_active": False,
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["id"] == "cardiology"
    assert payload["isActive"] is False
