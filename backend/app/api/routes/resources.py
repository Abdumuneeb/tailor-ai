from pathlib import Path
from uuid import UUID, uuid4
from fastapi import APIRouter, Depends, File, Form, Query, UploadFile
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, selectinload
from app.core.config import Settings, get_settings
from app.core.security import current_actor_id
from app.db.session import get_db
from app.models import MeasurementProfile, Order, OrderPhoto, OrderStatus, Tailor, TailorService, User
from app.schemas import (
    EstimateRead, MeasurementCreate, MeasurementOverride, MeasurementRead, OrderCreate,
    OrderRead, OrderStatusUpdate, Page, PhotoCreate, PhotoRead, TailorCreate,
    TailorRead, TailorServiceCreate, TailorServiceRead, UserCreate, UserRead,
)
from app.services.ai import AIService
from app.services.orders import OrderService

router = APIRouter()


@router.post("/users", response_model=UserRead, status_code=201)
def create_user(payload: UserCreate, db: Session = Depends(get_db)):
    user = User(**payload.model_dump())
    db.add(user); db.commit(); db.refresh(user)
    return user


@router.get("/users/{user_id}", response_model=UserRead)
def get_user(user_id: UUID, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    from fastapi import HTTPException
    user = db.get(User, user_id)
    if not user: raise HTTPException(404, "User not found")
    return user


@router.post("/tailors", response_model=TailorRead, status_code=201)
def create_tailor(payload: TailorCreate, db: Session = Depends(get_db)):
    tailor = Tailor(**payload.model_dump()); db.add(tailor); db.commit(); db.refresh(tailor)
    return tailor


@router.get("/tailors", response_model=Page[TailorRead])
def search_tailors(city: str | None = None, garment_type: str | None = None, query: str | None = None, page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100), db: Session = Depends(get_db)):
    statement = select(Tailor).options(selectinload(Tailor.services))
    count = select(func.count()).select_from(Tailor)
    if city: statement, count = statement.where(Tailor.city.ilike(city)), count.where(Tailor.city.ilike(city))
    if query:
        condition = or_(Tailor.shop_name.ilike(f"%{query}%"), Tailor.city.ilike(f"%{query}%"))
        statement, count = statement.where(condition), count.where(condition)
    if garment_type:
        statement = statement.join(Tailor.services).where(TailorService.garment_type == garment_type)
        count = count.join(Tailor.services).where(TailorService.garment_type == garment_type)
    items = list(db.scalars(statement.offset((page - 1) * page_size).limit(page_size)).unique().all())
    return Page(items=items, page=page, page_size=page_size, total=db.scalar(count) or 0)


@router.post("/tailors/{tailor_id}/services", response_model=TailorServiceRead, status_code=201)
def add_tailor_service(tailor_id: UUID, payload: TailorServiceCreate, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    service = TailorService(tailor_id=tailor_id, **payload.model_dump()); db.add(service); db.commit(); db.refresh(service)
    return service


@router.post("/measurements", response_model=MeasurementRead, status_code=201)
def create_measurement(payload: MeasurementCreate, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    measurement = MeasurementProfile(**payload.model_dump()); db.add(measurement); db.commit(); db.refresh(measurement)
    return measurement


@router.get("/measurements", response_model=Page[MeasurementRead])
def list_measurements(user_id: UUID, page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100), _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    condition = MeasurementProfile.user_id == user_id
    total = db.scalar(select(func.count()).select_from(MeasurementProfile).where(condition)) or 0
    items = list(db.scalars(select(MeasurementProfile).where(condition).offset((page - 1) * page_size).limit(page_size)).all())
    return Page(items=items, page=page, page_size=page_size, total=total)


@router.post("/measurements/estimate", response_model=EstimateRead)
async def estimate_measurements(front: UploadFile = File(), side: UploadFile = File(), height_cm: float = Form(ge=80, le=250), _: UUID = Depends(current_actor_id), settings: Settings = Depends(get_settings)):
    return await AIService(settings).estimate(front, side, height_cm)


@router.post("/orders", response_model=OrderRead, status_code=201)
def create_order(payload: OrderCreate, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    return OrderService(db).create(payload)


@router.get("/orders", response_model=Page[OrderRead])
def list_orders(user_id: UUID | None = None, tailor_id: UUID | None = None, status: OrderStatus | None = None, page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100), _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    items, total = OrderService(db).list(page, page_size, user_id, tailor_id, status)
    return Page(items=items, page=page, page_size=page_size, total=total)


@router.patch("/orders/{order_id}/status", response_model=OrderRead)
def update_order_status(order_id: UUID, payload: OrderStatusUpdate, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    return OrderService(db).transition(order_id, payload.status)


@router.patch("/orders/{order_id}/measurements", response_model=MeasurementRead)
def override_measurements(order_id: UUID, payload: MeasurementOverride, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    return OrderService(db).override_measurements(order_id, payload)


@router.post("/orders/{order_id}/photos", response_model=PhotoRead, status_code=201)
def add_order_photo(order_id: UUID, payload: PhotoCreate, _: UUID = Depends(current_actor_id), db: Session = Depends(get_db)):
    photo = OrderPhoto(order_id=order_id, **payload.model_dump()); db.add(photo); db.commit(); db.refresh(photo)
    return photo


@router.post("/orders/{order_id}/photos/upload", response_model=PhotoRead, status_code=201)
async def upload_order_photo(
    order_id: UUID,
    photo: UploadFile = File(),
    angle: str = Form(pattern="^(front|side)$"),
    _: UUID = Depends(current_actor_id),
    settings: Settings = Depends(get_settings),
    db: Session = Depends(get_db),
):
    from fastapi import HTTPException
    if not db.get(Order, order_id):
        raise HTTPException(404, "Order not found")
    content = await photo.read()
    if not content or len(content) > 6_000_000:
        raise HTTPException(413, "Photo must be non-empty and under 6 MB")
    content_type = photo.content_type or ""
    if content_type not in {"image/jpeg", "image/png", "image/webp"}:
        raise HTTPException(415, "Only JPEG, PNG, and WebP photos are supported")
    extension = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp"}[content_type]
    directory = Path(settings.upload_dir).resolve() / str(order_id)
    directory.mkdir(parents=True, exist_ok=True)
    filename = f"{angle}-{uuid4().hex}{extension}"
    (directory / filename).write_bytes(content)
    relative_url = f"/uploads/{order_id}/{filename}"
    record = OrderPhoto(order_id=order_id, photo_url=f"{settings.public_base_url.rstrip('/')}{relative_url}", angle=angle)
    db.add(record); db.commit(); db.refresh(record)
    return record
