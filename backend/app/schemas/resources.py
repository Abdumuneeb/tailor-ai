from datetime import date, datetime
from uuid import UUID
from pydantic import BaseModel, ConfigDict, Field
from app.models.entities import OrderStatus


class ORMModel(BaseModel):
    model_config = ConfigDict(from_attributes=True)


class AuthRequest(BaseModel):
    otp_token: str = Field(min_length=3)
    name: str = Field(min_length=2, max_length=120)
    phone: str = Field(min_length=7, max_length=30)
    city: str = Field(min_length=2, max_length=80)


class UserCreate(BaseModel):
    name: str
    phone: str
    city: str


class UserRead(ORMModel):
    id: UUID
    name: str
    phone: str
    city: str


class AuthSessionRead(BaseModel):
    token: str
    user: UserRead


class TailorAuthRequest(BaseModel):
    otp_token: str = Field(min_length=3)
    shop_name: str = Field(min_length=2, max_length=120)
    phone: str = Field(min_length=7, max_length=30)
    city: str = Field(min_length=2, max_length=80)


class MeasurementCreate(BaseModel):
    user_id: UUID
    chest: float = Field(gt=0, le=300)
    waist: float = Field(gt=0, le=300)
    shoulder: float = Field(gt=0, le=150)
    sleeve_length: float = Field(gt=0, le=150)
    height: float = Field(ge=80, le=250)
    tailor_adjusted: bool = False


class MeasurementRead(MeasurementCreate, ORMModel):
    id: UUID


class MeasurementOverride(BaseModel):
    chest: float = Field(gt=0, le=300)
    waist: float = Field(gt=0, le=300)
    shoulder: float = Field(gt=0, le=150)
    sleeve_length: float = Field(gt=0, le=150)


class TailorServiceCreate(BaseModel):
    garment_type: str = Field(min_length=2, max_length=80)
    base_price: float = Field(ge=0)


class TailorServiceRead(TailorServiceCreate, ORMModel):
    id: UUID
    tailor_id: UUID


class TailorCreate(BaseModel):
    shop_name: str
    city: str
    phone: str
    verified: bool = False


class TailorRead(TailorCreate, ORMModel):
    id: UUID
    services: list[TailorServiceRead] = []


class TailorSessionRead(BaseModel):
    token: str
    tailor: TailorRead


class OrderCreate(BaseModel):
    user_id: UUID
    tailor_id: UUID
    measurement_id: UUID
    garment_type: str
    price: float = Field(ge=0)
    due_date: date | None = None


class StatusLogRead(ORMModel):
    id: UUID
    status: OrderStatus
    updated_at: datetime


class PhotoCreate(BaseModel):
    photo_url: str
    angle: str = Field(pattern="^(front|side)$")


class PhotoRead(PhotoCreate, ORMModel):
    id: UUID
    order_id: UUID


class OrderRead(OrderCreate, ORMModel):
    id: UUID
    status: OrderStatus
    status_log: list[StatusLogRead] = []
    photos: list[PhotoRead] = []
    measurement: MeasurementRead


class OrderStatusUpdate(BaseModel):
    status: OrderStatus


class EstimateRead(BaseModel):
    chest: float | None = None
    waist: float | None = None
    shoulder: float | None = None
    sleeve_length: float | None = None
    confidence: float
    quality: str
    retake_required: bool
    message: str | None = None
