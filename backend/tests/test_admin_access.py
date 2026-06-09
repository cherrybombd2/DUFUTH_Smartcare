from app.core.dependencies import get_user_repository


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
        if uid == "patient-user":
            return {
                "uid": uid,
                "role": "patient",
                "fullName": "Patient User",
                "email": "patient@example.com",
                "status": "active",
            }
        return None


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def test_admin_health_allows_admin_user(client):
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get(
        "/api/v1/admin/health",
        headers={"Authorization": "Bearer test-token:admin-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_admin_health_blocks_non_admin_user(client):
    client.app.dependency_overrides[get_user_repository] = override_user_repository

    response = client.get(
        "/api/v1/admin/health",
        headers={"Authorization": "Bearer test-token:patient-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 403
    assert response.json()["detail"] == "You do not have admin access to this resource."
