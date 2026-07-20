from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session
from app.core.config import Settings, get_settings
from app.db.session import get_db
from app.models import Tailor, User
from app.schemas import AuthRequest, AuthSessionRead, TailorAuthRequest, TailorSessionRead

router = APIRouter()


@router.post("/auth/session", response_model=AuthSessionRead)
def create_session(payload: AuthRequest, settings: Settings = Depends(get_settings), db: Session = Depends(get_db)):
    if settings.auth_mode == "development" and not payload.otp_token.startswith("dev-"):
        raise HTTPException(401, "Use a dev-* OTP token in local development")
    if settings.auth_mode == "firebase":
        try:
            import firebase_admin
            from firebase_admin import auth
            if not firebase_admin._apps: firebase_admin.initialize_app()
            decoded = auth.verify_id_token(payload.otp_token, check_revoked=True)
            verified_phone = decoded.get("phone_number")
            if not verified_phone or verified_phone != payload.phone:
                raise HTTPException(401, "Token phone number does not match")
        except HTTPException: raise
        except Exception as exc: raise HTTPException(401, "Invalid or expired Firebase token") from exc
    user = db.scalar(select(User).where(User.phone == payload.phone))
    if user:
        user.name, user.city = payload.name, payload.city
    else:
        user = User(name=payload.name, phone=payload.phone, city=payload.city); db.add(user)
    db.commit(); db.refresh(user)
    token = f"dev:{user.id}" if settings.auth_mode == "development" else payload.otp_token
    return AuthSessionRead(token=token, user=user)


@router.post("/auth/tailor-session", response_model=TailorSessionRead)
def create_tailor_session(payload: TailorAuthRequest, settings: Settings = Depends(get_settings), db: Session = Depends(get_db)):
    if settings.auth_mode == "development" and not payload.otp_token.startswith("dev-"):
        raise HTTPException(401, "Use a dev-* OTP token in local development")
    if settings.auth_mode == "firebase":
        try:
            import firebase_admin
            from firebase_admin import auth
            if not firebase_admin._apps: firebase_admin.initialize_app()
            decoded = auth.verify_id_token(payload.otp_token, check_revoked=True)
            if decoded.get("phone_number") != payload.phone: raise HTTPException(401, "Token phone number does not match")
        except HTTPException: raise
        except Exception as exc: raise HTTPException(401, "Invalid or expired Firebase token") from exc
    tailor = db.scalar(select(Tailor).where(Tailor.phone == payload.phone))
    if tailor:
        tailor.shop_name, tailor.city = payload.shop_name, payload.city
    else:
        tailor = Tailor(shop_name=payload.shop_name, phone=payload.phone, city=payload.city, verified=False); db.add(tailor)
    db.commit(); db.refresh(tailor)
    token = f"dev:{tailor.id}" if settings.auth_mode == "development" else payload.otp_token
    return TailorSessionRead(token=token, tailor=tailor)
