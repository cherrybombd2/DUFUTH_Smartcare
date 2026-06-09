from app.core.dependencies import get_admin_user_service, get_user_repository


class FakeAdminUserService:
    def __init__(self) -> None:
        self.last_list_filters: dict | None = None
        self.updated: tuple[str, dict, str] | None = None

    def list_users(
        self,
        *,
        role: str | None = None,
        status_filter: str | None = None,
        query: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        self.last_list_filters = {
            "role": role,
            "status_filter": status_filter,
            "query": query,
        }
        return [
            {
                "uid": "user-001",
                "fullName": "Cherry Bomb",
                "email": "cherry@example.com",
                "phone": "08012345678",
                "role": "patient",
                "status": "active",
            },
            {
                "uid": "user-002",
                "fullName": "Dr Tenma",
                "email": "tenma@example.com",
                "phone": "08022223333",
                "role": "doctor",
                "status": "inactive",
            },
        ]

    def update_user(
        self,
        user_id: str,
        payload,
        *,
        acting_admin_uid: str,
    ) -> dict:
        self.updated = (user_id, payload.model_dump(), acting_admin_uid)
        return {
            "uid": user_id,
            "fullName": "Cherry Bomb",
            "email": "cherry@example.com",
            "phone": "08012345678",
            "role": "patient",
            "status": payload.status,
        }


class FakeUserRepo:
    def get_by_id(self, uid: str):
        if uid == "admin-user":
            return {
                "uid": uid,
                "role": "admin",
                "status": "active",
                "email": "admin@example.com",
            }
        return None


def override_admin_user_service() -> FakeAdminUserService:
    return FakeAdminUserService()


def _admin_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token:admin-user"}


def test_list_admin_users(client):
    fake_service = override_admin_user_service()
    client.app.dependency_overrides.clear()
    client.app.dependency_overrides[get_user_repository] = lambda: FakeUserRepo()
    client.app.dependency_overrides[get_admin_user_service] = lambda: fake_service

    response = client.get(
        "/api/v1/admin/users?role=patient&status_filter=active&query=cherry",
        headers=_admin_headers(),
    )

    assert response.status_code == 200
    body = response.json()
    assert len(body) == 2
    assert body[0]["uid"] == "user-001"
    assert fake_service.last_list_filters == {
        "role": "patient",
        "status_filter": "active",
        "query": "cherry",
    }


def test_update_admin_user_status(client):
    fake_service = override_admin_user_service()
    client.app.dependency_overrides.clear()
    client.app.dependency_overrides[get_user_repository] = lambda: FakeUserRepo()
    client.app.dependency_overrides[get_admin_user_service] = lambda: fake_service

    response = client.patch(
        "/api/v1/admin/users/user-001",
        headers=_admin_headers(),
        json={"status": "inactive"},
    )

    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "inactive"
    assert fake_service.updated == (
        "user-001",
        {"status": "inactive"},
        "admin-user",
    )
