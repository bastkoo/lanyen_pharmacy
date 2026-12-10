"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho thống kê tổng quan."""
from flask import jsonify, request
from marshmallow import ValidationError

from app.schemas.dashboard_schema import DashboardQuerySchema, RecentOrdersQuerySchema
from app.services import dashboard_service
from app.services.product_service import ProductError


def summary():
    """Tổng hợp dữ liệu tóm tắt phục vụ màn hình tương ứng."""
    return jsonify(code='DASHBOARD_SUMMARY', **dashboard_service.summary(**query(DashboardQuerySchema)))


def recent_orders():
    """Lấy các đơn hàng gần đây theo giới hạn và bộ lọc dashboard."""
    return jsonify(code='RECENT_ORDERS_LISTED', **dashboard_service.recent_orders(**query(RecentOrdersQuerySchema)))


def revenue():
    """Tổng hợp doanh thu theo khoảng thời gian được chọn."""
    return jsonify(code='REVENUE_LISTED', **dashboard_service.revenue(**query(DashboardQuerySchema)))


def query(schema):
    """Đọc và kiểm tra các tham số truy vấn theo schema."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated parameters')
        return schema().load(request.args.to_dict())
    except ValidationError:
        raise ProductError('INVALID_REQUEST', 400) from None
