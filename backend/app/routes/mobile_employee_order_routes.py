"""API JWT dành cho nhân viên: xử lý đơn, bán tại quầy và đổi trả.

Separate employee JWT API; never authenticates with Web cookies."""
from flask import Blueprint, jsonify, request, g
from marshmallow import Schema, fields, validate, ValidationError

from app.routes.mobile_auth_routes import mobile_headers
from app.services import mobile_auth_service, mobile_employee_order_service as service
from app.services.auth_service import AuthError
from app.schemas.order_schema import ReturnOrderSchema
from app.services import employee_return_service as returns
from app.services import counter_order_service as counter
from app.services import mobile_checkout_service
from app.schemas.order_schema import CounterQuoteSchema, CounterCreateSchema
from app.schemas.public_catalog_schema import PublicProductQuerySchema

mobile_employee_order_bp = Blueprint('mobile_employee_orders', __name__,
                                    url_prefix='/api/mobile/employee')


class OrderQuery(Schema):
    """Schema OrderQuery: định nghĩa các trường và ràng buộc dữ liệu cho xử lý đơn hàng của nhân viên cho Mobile."""
    search = fields.String(load_default='', validate=[validate.Length(max=100),
        validate.Regexp(r'^[^\x00]*$')])
    status = fields.String(load_default='processing', validate=validate.OneOf(
        ['processing', 'shipping', 'delivered', 'returns']))
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=20, validate=validate.Range(min=1, max=50))


class OrderUpdate(Schema):
    """Schema OrderUpdate: định nghĩa các trường và ràng buộc dữ liệu cho xử lý đơn hàng của nhân viên cho Mobile."""
    from_status = fields.Integer(strict=True, required=True, validate=validate.OneOf([0, 1, 2]))
    to_status = fields.Integer(strict=True, required=True, validate=validate.OneOf([2, 3]))


@mobile_employee_order_bp.before_request
def authenticate():
    """Xác thực yêu cầu và thiết lập người dùng trong ngữ cảnh xử lý."""
    request.max_content_length = 16 * 1024
    if request.method == 'OPTIONS':
        return None
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro != 1:
        raise AuthError('FORBIDDEN', 403)
    g.mobile_employee_user = user


@mobile_employee_order_bp.get('/orders')
def orders():
    """Trả danh sách đơn theo bộ lọc và quyền của người dùng."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Duplicate query')
        values = OrderQuery().load(request.args.to_dict())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='EMPLOYEE_ORDERS_LISTED', **service.list_orders(**values))


@mobile_employee_order_bp.get('/home')
def home():
    """Tổng hợp thông tin phục vụ màn hình chính của nhân viên Mobile."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_HOME', **service.home())


@mobile_employee_order_bp.get('/orders/<int:order_id>/returns')
def return_detail(order_id):
    """Trả chi tiết đơn và các dòng thuốc có thể đổi trả."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_RETURN_DETAIL', order=returns.detail(order_id))


@mobile_employee_order_bp.post('/orders/<int:order_id>/returns')
def return_submit(order_id):
    # Chỉ thêm cổng JWT; dùng nguyên validation và giao dịch đổi trả của Web.
    """Tiếp nhận yêu cầu trả các dòng thuốc trong đơn."""
    if request.args or not request.is_json:
        raise AuthError('INVALID_REQUEST', 400)
    try:
        body = request.get_json(silent=True)
        if not isinstance(body, dict):
            raise ValidationError('Expected object')
        values = ReturnOrderSchema().load(body)
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='EMPLOYEE_RETURNED',
                   **returns.submit(g.mobile_employee_user, order_id, **values))


@mobile_employee_order_bp.get('/orders/<int:order_id>/detail')
def detail(order_id):
    """Lấy thông tin chi tiết xử lý đơn hàng của nhân viên cho Mobile."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_ORDER_DETAIL', order=service.detail(order_id))


@mobile_employee_order_bp.post('/orders/<int:order_id>/cancel')
def cancel(order_id):
    """Hủy đơn hàng sau khi kiểm tra quyền truy cập và điều kiện trạng thái."""
    if request.args or not request.is_json or request.get_json(silent=True) != {}:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_ORDER_CANCELLED', order=service.cancel(g.mobile_employee_user, order_id))


@mobile_employee_order_bp.post('/orders/<int:order_id>/status')
def update(order_id):
    """Cập nhật dữ liệu xử lý đơn hàng của nhân viên cho Mobile."""
    if request.args or not request.is_json:
        raise AuthError('INVALID_REQUEST', 400)
    try:
        body = request.get_json(silent=True)
        if not isinstance(body, dict):
            raise ValidationError('Expected object')
        values = OrderUpdate().load(body)
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='EMPLOYEE_ORDER_UPDATED', order=service.update(g.mobile_employee_user, order_id, **values))


@mobile_employee_order_bp.errorhandler(AuthError)
def failure(error):
    """Chuẩn hóa lỗi thành phản hồi JSON cho API tương ứng."""
    return jsonify(code=error.code), error.status


@mobile_employee_order_bp.errorhandler(413)
def too_large(error):
    """Trả lỗi HTTP 413 khi yêu cầu vượt giới hạn kích thước."""
    return jsonify(code='INVALID_REQUEST'), 413


mobile_employee_order_bp.after_request(mobile_headers)


def counter_body(schema, callback, code):
    """Đọc và kiểm tra JSON cho thao tác bán hàng tại quầy."""
    if request.args or not request.is_json or not isinstance(request.get_json(silent=True), dict):
        raise AuthError('INVALID_REQUEST', 400)
    try:
        values = schema().load(request.get_json())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code=code, **callback(values))


@mobile_employee_order_bp.get('/counter/customer')
def counter_customer():
    """Tra cứu khách hàng theo số điện thoại khi bán tại quầy."""
    if set(request.args) != {'phone'} or len(request.args.getlist('phone')) != 1 or len(request.args['phone']) > 24:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='COUNTER_CUSTOMER', **counter.customer(request.args['phone']))


@mobile_employee_order_bp.get('/counter/products')
def counter_products():
    """Trả thuốc và đơn vị bán để nhân viên chọn tại quầy."""
    try:
        if any(len(v) != 1 for _, v in request.args.lists()):
            raise ValidationError('Duplicate query')
        values = PublicProductQuerySchema().load(request.args.to_dict())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='COUNTER_PRODUCTS', **counter.catalog(values))


@mobile_employee_order_bp.post('/counter/quote')
def counter_quote():
    """Tính trước giá trị đơn tại quầy trước khi xác nhận tạo."""
    return counter_body(CounterQuoteSchema, counter.quote, 'COUNTER_QUOTE')


@mobile_employee_order_bp.post('/counter')
def counter_create():
    """Tiếp nhận yêu cầu tạo đơn tại quầy."""
    return counter_body(CounterCreateSchema,
        lambda values: dict(order=counter.create(g.mobile_employee_user, values, mobile=True)), 'COUNTER_CREATED')


@mobile_employee_order_bp.get('/counter/pending')
def counter_pending():
    """Trả danh sách đơn tại quầy chưa hoàn tất."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='COUNTER_PENDING', items=counter.pending())


@mobile_employee_order_bp.get('/counter/<int:order_id>')
def counter_detail(order_id):
    """Trả chi tiết đơn hàng tại quầy."""
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='COUNTER_ORDER', order=counter.detail(order_id))


@mobile_employee_order_bp.post('/counter/<int:order_id>/complete')
def counter_complete(order_id):
    """Tiếp nhận thao tác hoàn tất đơn hàng tại quầy."""
    if request.args or not request.is_json or request.get_json(silent=True) != {}:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='COUNTER_COMPLETED', order=counter.complete(g.mobile_employee_user, order_id))


@mobile_employee_order_bp.post('/counter/<int:order_id>/payment')
def counter_payment(order_id):
    """Khởi tạo thanh toán cho đơn tại quầy."""
    if request.args or not request.is_json or request.get_json(silent=True) != {}:
        raise AuthError('INVALID_REQUEST', 400)
    counter.detail(order_id)
    # Quyền nhân viên đã được kiểm tra; vé thanh toán vẫn gắn chủ đơn thật.
    from app.repositories import don_hang_repository
    order = don_hang_repository.find(order_id)
    if not order.KenhDatHang:
        raise AuthError('ORDER_NOT_FOUND', 404)
    payload = {'code': 'PAYMENT_LINK_CREATED', 'path': 'mobile/checkout/payment',
               'ticket': mobile_checkout_service.payment_ticket(order.MaNguoiMua, order_id)}
    qr = mobile_checkout_service.payment_qr(order_id)
    if qr is not None:
        payload['qr'] = qr
    return jsonify(payload)
