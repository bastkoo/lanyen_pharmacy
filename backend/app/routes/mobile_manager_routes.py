"""API JWT dành cho quản lý, tái sử dụng nghiệp vụ dashboard, kho và khuyến mãi của Web.

Manager JWT endpoints reusing Web dashboard, inventory and promotion rules."""
from flask import Blueprint, jsonify, request
from marshmallow import Schema, fields, validate, ValidationError

from app.routes.mobile_auth_routes import mobile_headers
from app.routes.product_routes import product_error
from app.services import mobile_auth_service, dashboard_service, inventory_service
from app.services import product_service
from app.services.auth_service import AuthError
from app.services.product_service import ProductError
from app.schemas.dashboard_schema import DashboardQuerySchema
from app.schemas.promotion_schema import PromotionSchema
from app.schemas.promotion_item_schema import PromotionItemCreateSchema, PromotionItemSchema
from app.schemas.product_schema import ProductQuerySchema
from app.services import promotion_service, promotion_item_service, mobile_promotion_service

mobile_manager_bp = Blueprint('mobile_manager', __name__, url_prefix='/api/mobile/manager')


class PageQuery(Schema):
    """Schema PageQuery: định nghĩa các trường và ràng buộc dữ liệu cho chức năng quản lý nhà thuốc cho Mobile."""
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=5, validate=validate.Range(min=1, max=50))


def query(schema):
    """Đọc và kiểm tra các tham số truy vấn theo schema."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Duplicate query')
        return schema().load(request.args.to_dict())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None


@mobile_manager_bp.before_request
def authenticate():
    """Xác thực yêu cầu và thiết lập người dùng trong ngữ cảnh xử lý."""
    request.max_content_length = 16 * 1024
    if request.method == 'OPTIONS':
        return None
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro != 2:
        raise AuthError('FORBIDDEN', 403)


def payload(schema):
    """Đọc đối tượng JSON của yêu cầu, kiểm tra qua schema và chuyển lỗi dữ liệu thành lỗi API."""
    if request.args or not request.is_json or not isinstance(request.get_json(silent=True), dict):
        raise AuthError('INVALID_REQUEST', 400)
    try:
        return schema().load(request.get_json())
    except (ValidationError, ValueError, TypeError):
        raise AuthError('INVALID_REQUEST', 400) from None


@mobile_manager_bp.get('/promotions')
def promotion_list():
    """Trả danh sách chương trình khuyến mãi theo bộ lọc."""
    today = inventory_service.current_date()
    return jsonify(code='PROMOTIONS_LISTED', as_of=today.isoformat(),
                   **promotion_service.list_promotions(**query(PageQuery), today=today))


@mobile_manager_bp.post('/promotions')
def promotion_create():
    """Tiếp nhận yêu cầu tạo chương trình khuyến mãi."""
    return jsonify(code='PROMOTION_CREATED', promotion=promotion_service.create_promotion(payload(PromotionSchema)),
                   as_of=inventory_service.current_date().isoformat()), 201


@mobile_manager_bp.get('/promotions/products')
def promotion_products():
    """Trả danh sách thuốc có thể chọn khi cấu hình khuyến mãi."""
    return jsonify(code='PROMOTION_PRODUCTS', **mobile_promotion_service.products(query(ProductQuerySchema)))


@mobile_manager_bp.get('/promotions/<int:promotion_id>')
def promotion_detail(promotion_id):
    """Trả cấu hình một chương trình khuyến mãi."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='PROMOTION_FOUND', promotion=promotion_service.get_promotion(promotion_id),
                   as_of=inventory_service.current_date().isoformat())


@mobile_manager_bp.post('/promotions/<int:promotion_id>/update')
def promotion_update(promotion_id):
    """Tiếp nhận yêu cầu sửa chương trình khuyến mãi."""
    return jsonify(code='PROMOTION_UPDATED', promotion=promotion_service.update_promotion(promotion_id, payload(PromotionSchema)),
                   as_of=inventory_service.current_date().isoformat())


@mobile_manager_bp.get('/promotions/<int:promotion_id>/items')
def promotion_items(promotion_id):
    """Trả danh sách thuốc đã được chọn vào chương trình khuyến mãi."""
    return jsonify(code='PROMOTION_ITEMS_LISTED', **mobile_promotion_service.items(promotion_id, **query(PageQuery)))


@mobile_manager_bp.post('/promotions/<int:promotion_id>/items')
def promotion_add_item(promotion_id):
    """Thêm thuốc cùng cấu hình ưu đãi vào chương trình."""
    return jsonify(code='PROMOTION_ITEM_CREATED', item=promotion_item_service.create_item(promotion_id, payload(PromotionItemCreateSchema))), 201


@mobile_manager_bp.get('/promotions/<int:promotion_id>/items/<int:product_id>')
def promotion_item(promotion_id, product_id):
    """Trả cấu hình ưu đãi của một thuốc trong chương trình."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    data = mobile_promotion_service.enrich({'items': [promotion_item_service.get_item(promotion_id, product_id)]})
    return jsonify(code='PROMOTION_ITEM_FOUND', item=data['items'][0], as_of=data['as_of'])


@mobile_manager_bp.post('/promotions/<int:promotion_id>/items/<int:product_id>/update')
def promotion_update_item(promotion_id, product_id):
    """Cập nhật cấu hình ưu đãi của thuốc trong chương trình."""
    return jsonify(code='PROMOTION_ITEM_UPDATED', item=promotion_item_service.update_item(promotion_id, product_id, payload(PromotionItemSchema)))


@mobile_manager_bp.post('/promotions/<int:promotion_id>/items/<int:product_id>/delete')
def promotion_delete_item(promotion_id, product_id):
    """Xóa thuốc khỏi chương trình khuyến mãi."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    promotion_item_service.delete_item(promotion_id, product_id)
    return jsonify(code='PROMOTION_ITEM_DELETED')


@mobile_manager_bp.errorhandler(promotion_service.PromotionError)
def promotion_failure(error):
    """Chuyển lỗi cấu hình khuyến mãi thành phản hồi Mobile."""
    return jsonify(code=error.code), error.status


@mobile_manager_bp.get('/dashboard/revenue')
def revenue():
    """Tổng hợp doanh thu theo khoảng thời gian được chọn."""
    return jsonify(code='MANAGER_REVENUE', **dashboard_service.revenue(**query(DashboardQuerySchema)))


@mobile_manager_bp.get('/dashboard/summary')
def summary():
    """Tổng hợp dữ liệu tóm tắt phục vụ màn hình tương ứng."""
    values = query(DashboardQuerySchema)
    stats = dashboard_service.summary(**values)
    products = product_service.list_products({'page': 1, 'per_page': 1})
    return jsonify(code='MANAGER_SUMMARY', **stats, products=products['total'])


@mobile_manager_bp.get('/inventory/low-stock')
def low_stock():
    """Trả danh sách thuốc có tồn kho thấp hơn ngưỡng cảnh báo."""
    return jsonify(code='LOW_STOCK_LISTED', **inventory_service.with_product_images(
        inventory_service.summary(**query(PageQuery), low_stock=True)))


@mobile_manager_bp.get('/inventory/expiring')
def expiring():
    """Lấy các lô thuốc sắp hết hạn theo điều kiện truy vấn."""
    return jsonify(code='EXPIRING_BATCHES_LISTED', **inventory_service.with_product_images(
        inventory_service.expiring(**query(PageQuery), days=30, status='expiring')))


@mobile_manager_bp.errorhandler(AuthError)
def auth_error(error):
    """Chuyển lỗi xác thực thành phản hồi JSON với mã HTTP của lỗi."""
    return jsonify(code=error.code), error.status


mobile_manager_bp.register_error_handler(ProductError, product_error)
mobile_manager_bp.after_request(mobile_headers)
