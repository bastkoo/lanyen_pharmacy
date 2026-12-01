"""Mobile employee reads reuse the approved order serializers and detail service."""
from app.repositories import mobile_employee_order_repository as repository
from app.services import employee_order_service
from app.services.cart_service import operation


def summary(order, customer):
    return dict(employee_order_service.summary(order, customer), GhiChu=order.GhiChu or '')


@operation
def list_orders(status, page, per_page):
    states = (0, 1) if status == 'processing' else (2,)
    rows, total = repository.list_orders(states, page, per_page)
    return dict(items=[summary(order, customer) for order, customer in rows], total=total,
                page=page, per_page=per_page, pages=(total + per_page - 1) // per_page,
                status=status)


@operation
def home():
    rows, total = repository.list_orders((1,), 1, 5)
    return dict(pending_count=total, items=[summary(order, customer) for order, customer in rows])


def detail(order_id):
    # Existing service reads stored prices/items/images and does not mutate orders.
    result = employee_order_service.detail(order_id)
    result.pop('CanPrint', None)
    return result
