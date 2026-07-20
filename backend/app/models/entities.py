import enum
import uuid
from datetime import date, datetime, timezone
from sqlalchemy import Boolean, Date, DateTime, Enum, Float, ForeignKey, Index, String
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.db.session import Base


class OrderStatus(str, enum.Enum):
    placed = "placed"
    accepted = "accepted"
    cutting = "cutting"
    stitching = "stitching"
    ready = "ready"
    delivered = "delivered"
    cancelled = "cancelled"


class User(Base):
    __tablename__ = "users"
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    name: Mapped[str] = mapped_column(String(120))
    phone: Mapped[str] = mapped_column(String(30), unique=True, index=True)
    city: Mapped[str] = mapped_column(String(80), index=True)
    measurements: Mapped[list["MeasurementProfile"]] = relationship(back_populates="user")


class MeasurementProfile(Base):
    __tablename__ = "measurement_profiles"
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    chest: Mapped[float] = mapped_column(Float)
    waist: Mapped[float] = mapped_column(Float)
    shoulder: Mapped[float] = mapped_column(Float)
    sleeve_length: Mapped[float] = mapped_column(Float)
    height: Mapped[float] = mapped_column(Float)
    tailor_adjusted: Mapped[bool] = mapped_column(Boolean, default=False)
    user: Mapped[User] = relationship(back_populates="measurements")


class Tailor(Base):
    __tablename__ = "tailors"
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    shop_name: Mapped[str] = mapped_column(String(120), index=True)
    city: Mapped[str] = mapped_column(String(80), index=True)
    phone: Mapped[str] = mapped_column(String(30), unique=True)
    verified: Mapped[bool] = mapped_column(Boolean, default=False)
    services: Mapped[list["TailorService"]] = relationship(back_populates="tailor", cascade="all, delete-orphan")


class TailorService(Base):
    __tablename__ = "tailor_services"
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    tailor_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("tailors.id"), index=True)
    garment_type: Mapped[str] = mapped_column(String(80), index=True)
    base_price: Mapped[float] = mapped_column(Float)
    tailor: Mapped[Tailor] = relationship(back_populates="services")


class Order(Base):
    __tablename__ = "orders"
    __table_args__ = (Index("ix_orders_status_user", "status", "user_id"), Index("ix_orders_status_tailor", "status", "tailor_id"))
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"), index=True)
    tailor_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("tailors.id"), index=True)
    measurement_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("measurement_profiles.id"), index=True)
    garment_type: Mapped[str] = mapped_column(String(80))
    status: Mapped[OrderStatus] = mapped_column(Enum(OrderStatus), default=OrderStatus.placed, index=True)
    price: Mapped[float] = mapped_column(Float)
    due_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    user: Mapped[User] = relationship()
    tailor: Mapped[Tailor] = relationship()
    measurement: Mapped[MeasurementProfile] = relationship()
    status_log: Mapped[list["OrderStatusLog"]] = relationship(back_populates="order", cascade="all, delete-orphan", order_by="OrderStatusLog.updated_at")
    photos: Mapped[list["OrderPhoto"]] = relationship(back_populates="order", cascade="all, delete-orphan")


class OrderPhoto(Base):
    __tablename__ = "order_photos"
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    order_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("orders.id"), index=True)
    photo_url: Mapped[str] = mapped_column(String(500))
    angle: Mapped[str] = mapped_column(String(20))
    order: Mapped[Order] = relationship(back_populates="photos")


class OrderStatusLog(Base):
    __tablename__ = "order_status_log"
    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid.uuid4)
    order_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("orders.id"), index=True)
    status: Mapped[OrderStatus] = mapped_column(Enum(OrderStatus))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    order: Mapped[Order] = relationship(back_populates="status_log")
