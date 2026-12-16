"""Đặt hàng Mobile JWT; bridge SePay chỉ mang vé ngắn hạn, không đưa JWT vào URL."""
import html
import secrets

from flask import Blueprint, Response, current_app, g, jsonify, request
from marshmallow import Schema, fields, validate, validates_schema, ValidationError

from app.schemas.order_schema import (OrderCreateSchema, OrderReorderSchema,
                                     ReorderCheckoutSchema, OrderListQuerySchema)
from app.schemas.address_schema import AddressSchema
from app.services import mobile_auth_service, mobile_checkout_service as checkout
from app.services import address_service, order_service
from app.services.otp_service import AuthError

mobile_checkout_bp = Blueprint('mobile_checkout', __name__, url_prefix='/api/mobile/checkout')


class QuoteSchema(Schema):
    """Schema QuoteSchema: định nghĩa các trường và ràng buộc dữ liệu cho đặt hàng và cầu nối thanh toán Mobile."""
    MaDonGia = fields.List(fields.Integer(strict=True, validate=validate.Range(min=1, max=2147483647)), required=True, validate=validate.Length(min=1, max=1000))
    DoiDiem = fields.Boolean(load_default=False)

    @validates_schema(pass_original=True)
    def check(self, data, original_data, **kwargs):
        """Kiểm tra dữ liệu đầu vào theo các ràng buộc khai báo trên schema."""
        if type(original_data.get('DoiDiem', False)) is not bool or len(set(data['MaDonGia'])) != len(data['MaDonGia']):
            raise ValidationError('Invalid selection')


class CreateSchema(OrderCreateSchema):
    """Schema CreateSchema: định nghĩa các trường và ràng buộc dữ liệu cho đặt hàng và cầu nối thanh toán Mobile."""
    request_id = fields.UUID(required=True)


class ReorderCreateSchema(ReorderCheckoutSchema):
    """Schema ReorderCreateSchema: định nghĩa các trường và ràng buộc dữ liệu cho đặt hàng và cầu nối thanh toán Mobile."""
    request_id = fields.UUID(required=True)


class ReorderQuoteSchema(OrderReorderSchema):
    """Schema ReorderQuoteSchema: định nghĩa các trường và ràng buộc dữ liệu cho đặt hàng và cầu nối thanh toán Mobile."""
    DoiDiem = fields.Boolean(load_default=False)

    @validates_schema(pass_original=True)
    def strict_points(self, data, original_data, **kwargs):
        """Yêu cầu cờ sử dụng xu là boolean thay vì tự chuyển kiểu."""
        if type(original_data.get('DoiDiem', False)) is not bool:
            raise ValidationError('Invalid points')


def body(schema):
    """Đọc JSON và kiểm tra dữ liệu theo schema trước khi xử lý."""
    if not request.is_json:
        raise AuthError('JSON_REQUIRED', 415)
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        raise AuthError('INVALID_REQUEST', 400)
    try:
        return schema().load(data)
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None


@mobile_checkout_bp.before_request
def authenticate():
    """Xác thực yêu cầu và thiết lập người dùng trong ngữ cảnh xử lý."""
    request.max_content_length = 128 * 1024
    if request.method == 'OPTIONS' or request.endpoint in {'mobile_checkout.payment_landing', 'mobile_checkout.payment_open', 'mobile_checkout.payment_return'}:
        return None
    if request.args and request.endpoint != 'mobile_checkout.orders':
        raise AuthError('INVALID_REQUEST', 400)
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro not in (0, 1, 2):
        raise AuthError('FORBIDDEN', 403)
    g.mobile_checkout_user = user


@mobile_checkout_bp.post('/quote')
def quote():
    """Tính giá trị dự kiến theo lựa chọn thuốc và quy tắc giá hiện hành."""
    return jsonify(checkout.quote(g.mobile_checkout_user.MaNguoiDung, body(QuoteSchema)))


@mobile_checkout_bp.get('/addresses')
def addresses():
    """Trả danh sách địa chỉ thuộc người dùng đang đăng nhập."""
    return jsonify(code='ADDRESSES_LISTED', items=address_service.list_addresses(g.mobile_checkout_user.MaNguoiDung))


@mobile_checkout_bp.post('/addresses')
def add_address():
    """Tiếp nhận yêu cầu thêm địa chỉ nhận hàng."""
    return jsonify(code='ADDRESS_CREATED', address=address_service.create_address(g.mobile_checkout_user.MaNguoiDung, body(AddressSchema))), 201


@mobile_checkout_bp.post('/addresses/<int:address_id>/update')
def update_address(address_id):
    """Cập nhật địa chỉ."""
    return jsonify(code='ADDRESS_UPDATED', address=address_service.update_address(g.mobile_checkout_user.MaNguoiDung, address_id, body(AddressSchema)))


@mobile_checkout_bp.post('/orders')
def create_order():
    """Tiếp nhận yêu cầu tạo đơn hàng cho người dùng đã xác thực."""
    return jsonify(code='ORDER_CREATED', order=checkout.create(g.mobile_checkout_user, body(CreateSchema))), 201


@mobile_checkout_bp.get('/requests/<uuid:request_id>')
def recover(request_id):
    """Tra lại đơn theo mã yêu cầu để khôi phục sau gián đoạn tạo đơn Mobile."""
    return jsonify(code='ORDER_READ', order=checkout.recover(g.mobile_checkout_user.MaNguoiDung, request_id))


@mobile_checkout_bp.get('/orders/<int:order_id>')
def read_order(order_id):
    """Tiếp nhận yêu cầu đọc một đơn thuộc người dùng Mobile."""
    return jsonify(code='ORDER_READ', order=order_service.read(g.mobile_checkout_user.MaNguoiDung, order_id))


@mobile_checkout_bp.get('/orders')
def orders():
    """Trả danh sách đơn theo bộ lọc và quyền của người dùng."""
    try:
        if set(request.args) - {'page', 'status'} or any(len(request.args.getlist(k)) > 1 for k in request.args):
            raise ValueError()
        page = int(request.args.get('page', '1'))
        if not 1 <= page <= 2147483647:
            raise ValueError()
    except ValueError:
        raise AuthError('INVALID_REQUEST', 400) from None
    try:
        values = OrderListQuerySchema().load(dict(page=page, status=request.args.get('status', 'all')))
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='ORDERS_LISTED', **order_service.list_owned(g.mobile_checkout_user.MaNguoiDung,
                    values['status'], page, 10))


@mobile_checkout_bp.get('/orders/<int:order_id>/detail')
def order_detail(order_id):
    """Trả chi tiết đơn thuộc phạm vi người dùng được phép xem."""
    return jsonify(code='ORDER_DETAIL', order=order_service.read_detail(
        g.mobile_checkout_user.MaNguoiDung, order_id, mobile=True))


@mobile_checkout_bp.post('/orders/<int:order_id>/cancel')
def cancel_order(order_id):
    """Tiếp nhận yêu cầu hủy đơn của người dùng đã xác thực."""
    body(Schema)
    return jsonify(code='ORDER_CANCELLED', order=order_service.cancel(
        g.mobile_checkout_user.MaNguoiDung, order_id, allowed_states=(1, 2)))


@mobile_checkout_bp.get('/orders/<int:order_id>/reorder')
def reorder_options(order_id):
    """Lấy các dòng thuốc còn có thể chọn mua lại từ đơn cũ."""
    return jsonify(code='REORDER_OPTIONS', **order_service.reorder_options(
        g.mobile_checkout_user.MaNguoiDung, order_id, mobile=True))


@mobile_checkout_bp.post('/orders/<int:order_id>/reorder')
def reorder_items(order_id):
    """Tiếp nhận lựa chọn thuốc mua lại từ đơn cũ."""
    data = body(OrderReorderSchema)
    return jsonify(code='ORDER_REORDERED', **order_service.reorder(
        g.mobile_checkout_user.MaNguoiDung, order_id, data['MaChiTiet'], mobile=True))


@mobile_checkout_bp.post('/orders/<int:order_id>/reorder/quote')
def reorder_quote(order_id):
    """Tính trước giá trị đơn mua lại theo giá và tồn kho hiện tại."""
    return jsonify(checkout.quote(g.mobile_checkout_user.MaNguoiDung, body(ReorderQuoteSchema), reorder_id=order_id))


@mobile_checkout_bp.post('/orders/<int:order_id>/reorder/checkout')
def reorder_checkout(order_id):
    """Tạo đơn mua lại với các dòng thuốc được chọn từ đơn trước."""
    return jsonify(code='ORDER_CREATED', order=checkout.create(
        g.mobile_checkout_user, body(ReorderCreateSchema), reorder_id=order_id)), 201


@mobile_checkout_bp.post('/orders/<int:order_id>/payment')
def payment(order_id):
    """Chuẩn bị dữ liệu thanh toán cho đơn được phép thao tác."""
    body(Schema)
    payload = {'code': 'PAYMENT_LINK_CREATED', 'ticket': checkout.payment_ticket(g.mobile_checkout_user.MaNguoiDung, order_id), 'path': 'mobile/checkout/payment'}
    qr = checkout.payment_qr(order_id)
    if qr is not None:
        payload['qr'] = qr
    return jsonify(payload)


def page(content, script=''):
    """Tạo nội dung trang trung gian cho luồng thanh toán Mobile."""
    nonce = secrets.token_urlsafe(24)
    markup = '<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Lan Yến Pharmacy</title><body>' + content
    if script:
        markup += f'<script nonce="{nonce}">{script}</script>'
    response = Response(markup + '</body></html>', mimetype='text/html')
    response.headers['Content-Security-Policy'] = f"default-src 'none'; script-src 'nonce-{nonce}'; form-action 'self' https://pay.sepay.vn https://pay-sandbox.sepay.vn; base-uri 'none'; frame-ancestors 'none'"
    response.headers['Referrer-Policy'] = 'no-referrer'
    return response


@mobile_checkout_bp.get('/payment')
def payment_landing():
    # Fragment không gửi qua HTTP/access log. Không dùng access/refresh JWT tại bridge.
    """Hiển thị trang trung gian quay về ứng dụng sau thanh toán."""
    return page('<p>Đang mở thanh toán SePay…</p><form method="POST" action="payment/open"><input type="hidden" name="ticket"></form>',
        "const t=location.hash.slice(1);history.replaceState(null,'',location.pathname);if(t){const f=document.forms[0];f.elements.ticket.value=t;f.submit();}else{document.body.textContent='Liên kết không hợp lệ. Vui lòng quay lại ứng dụng.';}")


@mobile_checkout_bp.post('/payment/open')
def payment_open():
    """Mở biểu mẫu thanh toán từ ticket thay vì đưa JWT vào URL."""
    request.max_content_length = 4096
    if set(request.form) != {'ticket'} or len(request.form.getlist('ticket')) != 1:
        raise AuthError('INVALID_REQUEST', 400)
    form = checkout.payment_form(request.form['ticket'])
    inputs = ''.join(f'<input type="hidden" name="{html.escape(key, quote=True)}" value="{html.escape(str(value), quote=True)}">' for key, value in form['fields'].items())
    return page(f'<p>Đang chuyển đến SePay…</p><form method="POST" action="{html.escape(form["action"], quote=True)}">{inputs}<button type="submit">Mở thanh toán</button></form>', 'document.forms[0].submit();')


@mobile_checkout_bp.get('/payment/return')
def payment_return():
    # Return URL không bao giờ sửa trạng thái đơn hay coi query là bằng chứng trả tiền.
    """Xử lý điều hướng trở về sau khi người dùng đi qua cổng thanh toán."""
    return page('<h1>Lan Yến Pharmacy</h1><p>Hãy quay lại ứng dụng để kiểm tra trạng thái thanh toán. Không chuyển khoản lần nữa nếu trạng thái chưa cập nhật.</p>')


@mobile_checkout_bp.errorhandler(AuthError)
@mobile_checkout_bp.errorhandler(address_service.AddressError)
def error(value):
    """Chuyển lỗi dự kiến thành phản hồi API an toàn."""
    return jsonify(code=value.code), value.status


@mobile_checkout_bp.errorhandler(413)
def too_large(error):
    """Trả lỗi HTTP 413 khi yêu cầu vượt giới hạn kích thước."""
    return jsonify(code='INVALID_REQUEST'), 413


@mobile_checkout_bp.after_request
def headers(response):
    """Thiết lập các header phản hồi và chính sách nguồn truy cập của API."""
    response.headers['Cache-Control'] = 'no-store'
    response.headers['X-Content-Type-Options'] = 'nosniff'
    response.vary.add('Origin')
    allowed = current_app.config['AUTH_ALLOWED_ORIGINS'] + current_app.config.get('MOBILE_AUTH_ALLOWED_ORIGINS', [])
    origin = request.headers.get('Origin', '')
    if origin and origin in allowed:
        response.headers['Access-Control-Allow-Origin'] = origin
        response.headers['Access-Control-Allow-Headers'] = 'Content-Type, Authorization'
        response.headers['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS'
    return response
