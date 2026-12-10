"""Giỏ hàng JWT dùng chung xử lý giỏ hiện có, độc lập cookie Website."""
from flask import Blueprint, current_app, jsonify, request
from marshmallow import Schema, fields, validate

from app.controllers.cart_controller import CartAddSchema
from app.controllers.mobile_auth_controller import payload
from app.services import cart_service, mobile_auth_service
from app.services.otp_service import AuthError
from app.services import mobile_cart_merge_service

mobile_cart_bp = Blueprint('mobile_cart', __name__, url_prefix='/api/mobile/cart')


class GuestCartLineSchema(CartAddSchema):
    """Schema GuestCartLineSchema: định nghĩa các trường và ràng buộc dữ liệu cho giỏ thuốc cho Mobile."""
    SoLuong = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))


class GuestCartMergeSchema(Schema):
    """Schema GuestCartMergeSchema: định nghĩa các trường và ràng buộc dữ liệu cho giỏ thuốc cho Mobile."""
    merge_id = fields.String(required=True, validate=validate.Regexp(r'^[a-f0-9]{32}$'))
    created_at = fields.Integer(required=True, strict=True, validate=validate.Range(min=1))
    items = fields.List(fields.Nested(GuestCartLineSchema), required=True, validate=validate.Length(min=1, max=50))


class CartQuoteSchema(Schema):
    """Schema CartQuoteSchema: định nghĩa các trường và ràng buộc dữ liệu cho giỏ thuốc cho Mobile."""
    items = fields.List(fields.Nested(GuestCartLineSchema), required=True, validate=validate.Length(max=50))


class CartRemoveSchema(Schema):
    """Schema CartRemoveSchema: định nghĩa các trường và ràng buộc dữ liệu cho giỏ thuốc cho Mobile."""
    MaDonGia = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))


class CartEditSchema(CartRemoveSchema):
    """Schema CartEditSchema: định nghĩa các trường và ràng buộc dữ liệu cho giỏ thuốc cho Mobile."""
    DonViMoi = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))
    SoLuong = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))


@mobile_cart_bp.before_request
def authenticate_customer():
    """Xác thực JWT và kiểm tra vai trò được dùng giỏ thuốc Mobile."""
    request.max_content_length = 16 * 1024
    if request.method == 'OPTIONS':
        return None
    header = request.headers.get('Authorization', '')
    if request.endpoint == 'mobile_cart.quote' and request.method == 'POST' and not header:
        return None
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro not in (0, 1, 2):
        raise AuthError('FORBIDDEN', 403)
    from flask import g
    g.mobile_cart_owner = user.MaNguoiDung


@mobile_cart_bp.get('')
def read():
    """Đọc dữ liệu giỏ thuốc cho Mobile."""
    from flask import g
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(cart_service.get_cart(owner_id=g.mobile_cart_owner, mobile=True))


@mobile_cart_bp.post('/quote')
@payload(CartQuoteSchema)
def quote(data):
    """Tính giá trị dự kiến theo lựa chọn thuốc và quy tắc giá hiện hành."""
    from flask import g
    owner_id = getattr(g, 'mobile_cart_owner', None)
    if owner_id is None:
        return cart_service.get_cart(entries=[(i['MaThuoc'], i['MaDonGia'], i['SoLuong']) for i in data['items']], guest=True, mobile=True)
    return cart_service.get_cart(selected_ids={i['MaDonGia'] for i in data['items']}, owner_id=owner_id, mobile=True)


@mobile_cart_bp.post('/items/update')
@payload(CartEditSchema)
def update(data):
    """Cập nhật dữ liệu giỏ thuốc cho Mobile."""
    from flask import g
    return cart_service.update_item(data['MaDonGia'], data['DonViMoi'], data['SoLuong'], owner_id=g.mobile_cart_owner)


@mobile_cart_bp.post('/items/remove')
@payload(CartRemoveSchema)
def remove(data):
    """Xóa bản ghi giỏ thuốc cho Mobile."""
    from flask import g
    return cart_service.remove_item(data['MaDonGia'], owner_id=g.mobile_cart_owner)


@mobile_cart_bp.post('/items')
@payload(CartAddSchema)
@cart_service.operation
def add(data):
    """Thêm dữ liệu giỏ thuốc cho Mobile."""
    from flask import g
    cart_service.add_database(g.mobile_cart_owner, [(data['MaThuoc'], data['MaDonGia'], 1)], check_stock=True)
    return {'code': 'CART_ITEM_ADDED'}


@mobile_cart_bp.post('/merge')
@payload(GuestCartMergeSchema)
@cart_service.operation
def merge(data):
    """Hợp nhất giỏ gửi từ Mobile vào giỏ của người dùng đã xác thực."""
    from flask import g
    return mobile_cart_merge_service.merge(g.mobile_cart_owner, data)


@mobile_cart_bp.errorhandler(AuthError)
def cart_error(error):
    """Chuyển lỗi giỏ thuốc thành phản hồi JSON."""
    if error.status == 409:
        current_app.logger.warning('Mobile cart request rejected: %s', error.code)
    return jsonify(code=error.code), error.status


@mobile_cart_bp.errorhandler(413)
def too_large(error):
    """Trả lỗi HTTP 413 khi yêu cầu vượt giới hạn kích thước."""
    return jsonify(code='INVALID_REQUEST'), 413


@mobile_cart_bp.after_request
def mobile_headers(response):
    """Thiết lập header bảo mật và CORS cho phản hồi Mobile."""
    response.headers['Cache-Control'] = 'no-store'
    response.headers['X-Content-Type-Options'] = 'nosniff'
    response.vary.add('Origin')
    origin = request.headers.get('Origin', '')
    allowed = (current_app.config['AUTH_ALLOWED_ORIGINS'] +
               current_app.config.get('MOBILE_AUTH_ALLOWED_ORIGINS', []))
    if origin and origin in allowed:
        response.headers['Access-Control-Allow-Origin'] = origin
        response.headers['Access-Control-Allow-Headers'] = 'Content-Type, Authorization'
        response.headers['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS'
    return response
