import pytest
from app.models import OrderStatus
from app.services.orders import can_transition


@pytest.mark.parametrize("current,target", [(OrderStatus.placed, OrderStatus.accepted), (OrderStatus.accepted, OrderStatus.cutting), (OrderStatus.cutting, OrderStatus.stitching), (OrderStatus.stitching, OrderStatus.ready), (OrderStatus.ready, OrderStatus.delivered)])
def test_valid_order_progression(current, target):
    assert can_transition(current, target)


def test_cannot_skip_cutting():
    assert not can_transition(OrderStatus.accepted, OrderStatus.ready)


def test_delivered_is_terminal():
    assert all(not can_transition(OrderStatus.delivered, target) for target in OrderStatus)
