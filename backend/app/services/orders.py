from uuid import UUID
from fastapi import HTTPException
from sqlalchemy import func, select
from sqlalchemy.orm import Session
from app.models import MeasurementProfile, Order, OrderStatus, OrderStatusLog, Tailor, User
from app.schemas import MeasurementOverride, OrderCreate

ALLOWED_TRANSITIONS: dict[OrderStatus, set[OrderStatus]] = {
    OrderStatus.placed: {OrderStatus.accepted, OrderStatus.cancelled},
    OrderStatus.accepted: {OrderStatus.cutting, OrderStatus.cancelled},
    OrderStatus.cutting: {OrderStatus.stitching},
    OrderStatus.stitching: {OrderStatus.ready},
    OrderStatus.ready: {OrderStatus.delivered},
    OrderStatus.delivered: set(),
    OrderStatus.cancelled: set(),
}


def can_transition(current: OrderStatus, target: OrderStatus) -> bool:
    return target in ALLOWED_TRANSITIONS[current]


class OrderService:
    def __init__(self, db: Session):
        self.db = db

    def create(self, payload: OrderCreate) -> Order:
        for model, identity, label in ((User, payload.user_id, "user"), (Tailor, payload.tailor_id, "tailor"), (MeasurementProfile, payload.measurement_id, "measurement")):
            if not self.db.get(model, identity):
                raise HTTPException(404, f"Unknown {label}")
        measurement = self.db.get(MeasurementProfile, payload.measurement_id)
        if measurement.user_id != payload.user_id:
            raise HTTPException(422, "Measurement profile belongs to another user")
        order = Order(**payload.model_dump(), status=OrderStatus.placed)
        self.db.add(order)
        self.db.flush()
        self.db.add(OrderStatusLog(order_id=order.id, status=order.status))
        self.db.commit()
        self.db.refresh(order)
        return order

    def transition(self, order_id: UUID, target: OrderStatus) -> Order:
        order = self.db.get(Order, order_id)
        if not order:
            raise HTTPException(404, "Order not found")
        if not can_transition(order.status, target):
            raise HTTPException(409, f"Cannot move order from {order.status.value} to {target.value}")
        order.status = target
        self.db.add(OrderStatusLog(order_id=order.id, status=target))
        self.db.commit()
        self.db.refresh(order)
        return order

    def override_measurements(self, order_id: UUID, payload: MeasurementOverride) -> MeasurementProfile:
        order = self.db.get(Order, order_id)
        if not order:
            raise HTTPException(404, "Order not found")
        measurement = self.db.get(MeasurementProfile, order.measurement_id)
        for key, value in payload.model_dump().items():
            setattr(measurement, key, value)
        measurement.tailor_adjusted = True
        self.db.commit()
        self.db.refresh(measurement)
        return measurement

    def list(self, page: int, page_size: int, user_id: UUID | None, tailor_id: UUID | None, status: OrderStatus | None):
        query = select(Order)
        count_query = select(func.count()).select_from(Order)
        for condition in (Order.user_id == user_id if user_id else None, Order.tailor_id == tailor_id if tailor_id else None, Order.status == status if status else None):
            if condition is not None:
                query, count_query = query.where(condition), count_query.where(condition)
        total = self.db.scalar(count_query) or 0
        items = list(self.db.scalars(query.offset((page - 1) * page_size).limit(page_size)).all())
        return items, total

