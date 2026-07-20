from uuid import UUID
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from app.core.config import Settings, get_settings

bearer = HTTPBearer(auto_error=False)


def current_actor_id(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer),
    settings: Settings = Depends(get_settings),
) -> UUID:
    if not credentials:
        raise HTTPException(401, "Authentication required")
    if settings.auth_mode == "development" and credentials.credentials.startswith("dev:"):
        try:
            return UUID(credentials.credentials.removeprefix("dev:"))
        except ValueError as exc:
            raise HTTPException(401, "Invalid development token") from exc
    if settings.auth_mode == "firebase":
        try:
            import firebase_admin
            from firebase_admin import auth
            if not firebase_admin._apps:
                firebase_admin.initialize_app()
            decoded = auth.verify_id_token(credentials.credentials, check_revoked=True)
            # Firebase UIDs are converted deterministically for authorization/audit keys.
            from uuid import NAMESPACE_URL, uuid5
            return uuid5(NAMESPACE_URL, f"firebase:{decoded['uid']}")
        except Exception as exc:
            raise HTTPException(401, "Invalid or expired Firebase token") from exc
    raise HTTPException(401, "Invalid bearer token")
