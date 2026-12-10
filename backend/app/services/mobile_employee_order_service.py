"""Cung cấp dữ liệu và thao tác đơn hàng cho Mobile qua nghiệp vụ nhân viên dùng chung.

Mobile employee reads reuse the approved order serializers and detail service."""
from app.repositories import mobile_employee_order_repository as repository
from app.services import employee_order_service
from app.services.cart_service import operation
from app.extensions import db
from app.services.auth_service import AuthError
from app.services.order_expiry_service import overdue, vietnam_now
from app.services.points_service import earned_points


def summary(order, customer):
    """Tổng hợp dữ liệu tóm tắt phục vụ màn hình tương ứng."""
    return dict(employee_order_service.summary(order, customer), GhiChu=order.GhiChu or '')


@operation
def list_orders(status, page, per_page, search=''):
    """Lấy danh sách đơn hàng theo bộ lọc và phạm vi truy cập."""
    states = {'processing': (0, 1), 'shipping': (2,),
              'delivered': (3,), 'returns': (5,)}[status]
    rows, total = repository.list_orders(states, page, per_page, search) if search else repository.list_orders(states, page, per_page)
    return dict(items=[summary(order, customer) for order, customer in rows], total=total,
                page=page, per_page=per_page, pages=(total + per_page - 1) // per_page,
                status=status)


@operation
def home():
    """Tổng hợp thông tin phục vụ màn hình chính của nhân viên Mobile."""
    rows, total = repository.list_orders((1,), 1, 5)
    return dict(pending_count=total, items=[summary(order, customer) for order, customer in rows])


def detail(order_id):
    # Existing service reads stored prices/items/images and does not mutate orders.
    """Lấy thông tin chi tiết xử lý đơn hàng của nhân viên cho Mobile."""
    result = employee_order_service.detail(order_id)
    result.pop('CanPrint', None)
    return result


def cancel(actor, order_id):
    # Exactly the Web compensation path: locks, snapshot validation, quota,
    # stock and points refund. Never implement a second compensation algorithm.
    """Hủy đơn hàng sau khi kiểm tra quyền truy cập và điều kiện trạng thái."""
    return employee_order_service.cancel(actor, order_id)


@operation
def update(actor, order_id, from_status, to_status):
    """Cập nhật dữ liệu xử lý đơn hàng của nhân viên cho Mobile."""
    if not 0 < order_id <= 9223372036854775807:
        raise AuthError('ORDER_NOT_FOUND', 404)
    if (from_status, to_status) not in ((0, 3), (1, 2), (2, 3)):
        raise AuthError('INVALID_TRANSITION', 409)
    initial = employee_order_service.orders.find(order_id)
    if initial is None or employee_order_service.carts.lock_user(initial.MaNguoiMua) is None:
        raise AuthError('ORDER_NOT_FOUND', 404)
    order = employee_order_service.orders.find(order_id, lock=True)
    if order is None or order.TrangThaiDonHang != from_status:
        raise AuthError('ORDER_STATE_CHANGED', 409)
    if from_status == 0:
        lines = (order.GhiChu or '').split('\n')
        if not (len(lines) >= 2 and lines[0].startswith('Người nhận: ')
                and lines[1].startswith('Nhận tại nhà thuốc: ')):
            raise AuthError('INVALID_TRANSITION', 409)
    if overdue(order):
        raise AuthError('ORDER_EXPIRED', 409)
    if to_status == 3:
        # Delivery acknowledgement confirms settlement for both cash and QR.
        order.TrangThaiThanhToan = 1
        quantity = earned_points(order.TongThanhToan)
        if not 0 <= quantity <= 2147483647:
            raise AuthError('ORDER_POINTS_LIMIT', 409)
        if quantity:
            employee_order_service.points.award(order.MaNguoiMua, quantity, order_id, vietnam_now())
    order.TrangThaiDonHang = to_status
    order.MaNhanVien = actor.MaNguoiDung
    result = detail(order_id)
    db.session.commit()
    return result
