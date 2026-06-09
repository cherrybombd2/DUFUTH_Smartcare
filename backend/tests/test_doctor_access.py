from app.core.dependencies import get_doctor_repository, get_user_repository


class FakeUserRepository:
    def get_by_id(self, uid: str) -> dict | None:
        records = {
            "doctor-user": {
                "uid": "doctor-user",
                "role": "doctor",
                "fullName": "Dr. Fatima Yusuf",
                "email": "fatima@example.com",
                "status": "active",
            },
            "patient-user": {
                "uid": "patient-user",
                "role": "patient",
                "fullName": "Patient User",
                "email": "patient@example.com",
                "status": "active",
            },
        }
        return records.get(uid)


class FakeDoctorRepository:
    def get_by_user_id(self, user_id: str) -> dict | None:
        if user_id != "doctor-user":
            return None
        return {
            "id": "dr-fatima-yusuf",
            "userId": "doctor-user",
            "departmentId": "general-medicine",
            "fullName": "Dr. Fatima Yusuf",
            "specialty": "General Medicine",
            "isActive": True,
        }


def override_user_repository() -> FakeUserRepository:
    return FakeUserRepository()


def override_doctor_repository() -> FakeDoctorRepository:
    return FakeDoctorRepository()


def test_doctor_health_allows_linked_doctor_user(client):
    client.app.dependency_overrides[get_user_repository] = override_user_repository
    client.app.dependency_overrides[get_doctor_repository] = override_doctor_repository

    response = client.get(
        "/api/v1/doctor/health",
        headers={"Authorization": "Bearer test-token:doctor-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_doctor_health_blocks_non_doctor_user(client):
    client.app.dependency_overrides[get_user_repository] = override_user_repository
    client.app.dependency_overrides[get_doctor_repository] = override_doctor_repository

    response = client.get(
        "/api/v1/doctor/health",
        headers={"Authorization": "Bearer test-token:patient-user"},
    )

    client.app.dependency_overrides.clear()

    assert response.status_code == 403
    assert response.json()["detail"] == "You do not have doctor access to this resource."
