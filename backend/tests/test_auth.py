from app.core.dependencies import get_auth_service


class FakeAuthService:
    def get_profile_bundle(self, uid: str) -> dict:
        return {
            "user": {
                "uid": uid,
                "role": "patient",
                "fullName": "Jane Doe",
                "email": f"{uid}@example.com",
                "phone": "+2348012345678",
                "status": "active",
            },
            "patient_profile": {
                "userId": uid,
                "gender": "female",
                "dateOfBirth": "2000-01-01",
                "address": "Abuja",
                "emergencyContactName": "John Doe",
                "emergencyContactPhone": "+2348011111111",
                "medicalRecordNumber": "DUFUTH-0001",
            },
        }

    def register_patient(self, auth_user, payload) -> dict:
        return self.get_profile_bundle(auth_user.uid)

    def update_patient_profile(self, uid: str, payload) -> dict:
        return self.get_profile_bundle(uid)

    def register_device_token(self, auth_user, payload) -> dict:
        return {
            "success": True,
            "token_id": "device_123",
            "token": payload.token,
            "platform": payload.platform,
            "uid": auth_user.uid,
        }


def override_auth_service() -> FakeAuthService:
    return FakeAuthService()


def test_healthcheck(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_healthcheck_head(client):
    # Uptime monitors (e.g. UptimeRobot) default to HEAD; it must return 200.
    response = client.head("/health")

    assert response.status_code == 200


def test_verify_token(client):
    client.app.dependency_overrides[get_auth_service] = override_auth_service

    response = client.post(
        "/api/v1/auth/verify-token",
        headers={"Authorization": "Bearer test-token:test-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    body = response.json()
    assert body["valid"] is True
    assert body["user"]["uid"] == "test-user"
    assert body["user"]["profile_complete"] is True


def test_register(client):
    client.app.dependency_overrides[get_auth_service] = override_auth_service

    response = client.post(
        "/api/v1/auth/register",
        headers={"Authorization": "Bearer test-token:new-patient"},
        json={
            "full_name": "Jane Doe",
            "phone": "+2348012345678",
            "gender": "female",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 201
    assert response.json()["uid"] == "new-patient"


def test_register_device_token(client):
    client.app.dependency_overrides[get_auth_service] = override_auth_service

    response = client.post(
        "/api/v1/auth/device-token",
        headers={"Authorization": "Bearer test-token:test-user"},
        json={
            "token": "token-abc",
            "platform": "android",
        },
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    payload = response.json()
    assert payload["success"] is True
    assert payload["uid"] == "test-user"
