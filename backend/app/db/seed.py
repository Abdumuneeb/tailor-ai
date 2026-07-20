from datetime import date, timedelta
from sqlalchemy import select
from app.db.session import Base, SessionLocal, engine
from app.models import MeasurementProfile, Order, OrderStatus, OrderStatusLog, Tailor, TailorService, User


def seed() -> None:
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        if db.scalar(select(User.id).limit(1)): return
        users = [User(name="Ali Raza", phone="+923001111111", city="Lahore"), User(name="Ayesha Khan", phone="+923002222222", city="Karachi")]
        tailors = [Tailor(shop_name="Libas Studio", phone="+923003333333", city="Lahore", verified=True), Tailor(shop_name="Karigar House", phone="+923004444444", city="Karachi", verified=True)]
        db.add_all(users + tailors); db.flush()
        db.add_all([TailorService(tailor_id=tailors[0].id, garment_type="shalwar_kameez", base_price=3500), TailorService(tailor_id=tailors[1].id, garment_type="kurta", base_price=2800)])
        measurements = [MeasurementProfile(user_id=users[0].id, chest=98, waist=86, shoulder=45, sleeve_length=61, height=175), MeasurementProfile(user_id=users[1].id, chest=91, waist=76, shoulder=40, sleeve_length=56, height=163)]
        db.add_all(measurements); db.flush()
        orders = [Order(user_id=users[0].id, tailor_id=tailors[0].id, measurement_id=measurements[0].id, garment_type="shalwar_kameez", status=OrderStatus.stitching, price=3500, due_date=date.today() + timedelta(days=5)), Order(user_id=users[1].id, tailor_id=tailors[1].id, measurement_id=measurements[1].id, garment_type="kurta", status=OrderStatus.placed, price=2800, due_date=date.today() + timedelta(days=7))]
        db.add_all(orders); db.flush()
        db.add_all([OrderStatusLog(order_id=orders[0].id, status=OrderStatus.placed), OrderStatusLog(order_id=orders[0].id, status=OrderStatus.accepted), OrderStatusLog(order_id=orders[0].id, status=OrderStatus.cutting), OrderStatusLog(order_id=orders[0].id, status=OrderStatus.stitching), OrderStatusLog(order_id=orders[1].id, status=OrderStatus.placed)])
        db.commit()


if __name__ == "__main__": seed()

