from dataclasses import dataclass
from datetime import datetime


@dataclass(slots=True)
class UserRecord:
    uid: str
    role: str
    full_name: str
    email: str | None
    phone: str | None
    status: str
    created_at: datetime | None = None
    updated_at: datetime | None = None
