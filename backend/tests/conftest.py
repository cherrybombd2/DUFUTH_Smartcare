import os

os.environ.setdefault("ALLOW_TEST_AUTH", "true")

from fastapi.testclient import TestClient
import pytest

from app.main import app


@pytest.fixture
def client() -> TestClient:
    return TestClient(app)
