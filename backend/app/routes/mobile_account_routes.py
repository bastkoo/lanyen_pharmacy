"""Tài khoản cá nhân JWT cho 0/1/2; không cấp quyền dữ liệu của người khác."""
from flask import Blueprint, g, jsonify, request
from marshmallow import Schema

from app.controllers import upload_controller
from app.controllers.mobile_auth_controller import payload
from app.routes.mobile_auth_routes import mobile_headers
from app.schemas.auth_schema import ProfileSchema, UserSchema
from app.schemas.address_schema import AddressSchema
from app.services import mobile_auth_service, auth_service, address_service, points_service
from app.services.otp_service import AuthError
from app.utils.image_validator import ImageError, MAX_IMAGE_BYTES

mobile_account_bp = Blueprint('mobile_account', __name__, url_prefix='/api/mobile/account')


def address_json(value):
    # BIGINT được truyền dạng chuỗi để Flutter Web không mất độ chính xác.
    return {**value, 'MaDiaChi': str(value['MaDiaChi'])} if 'MaDiaChi' in value else value


@mobile_account_bp.before_request
def authenticate():
    request.max_content_length = MAX_IMAGE_BYTES + 64 * 1024 if request.endpoint == 'mobile_account.avatar' else 16 * 1024
    if request.method == 'OPTIONS':
        return None
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro not in (0, 1, 2):
        raise AuthError('FORBIDDEN', 403)
    g.mobile_account_user = user


@mobile_account_bp.get('')
def read():
    balance = points_service.list_points(g.mobile_account_user.MaNguoiDung, 1, 1)['balance']
    return jsonify(code='ACCOUNT_READ', user=UserSchema().dump(g.mobile_account_user), balance=str(balance))


@mobile_account_bp.post('/profile')
@payload(ProfileSchema)
def profile(data):
    return dict(code='PROFILE_UPDATED', user=auth_service.update_profile(g.mobile_account_user.MaNguoiDung, data))


@mobile_account_bp.post('/avatar')
def avatar():
    return upload_controller.upload_avatar()


@mobile_account_bp.get('/addresses')
def addresses():
    return jsonify(code='ADDRESSES_LISTED', items=[address_json(item) for item in address_service.list_addresses(g.mobile_account_user.MaNguoiDung)])


@mobile_account_bp.post('/addresses')
@payload(AddressSchema)
def add_address(data):
    return dict(code='ADDRESS_CREATED', address=address_json(address_service.create_address(g.mobile_account_user.MaNguoiDung, data)))


@mobile_account_bp.post('/addresses/<int:address_id>/update')
def update_address(address_id):
    from app.routes.mobile_checkout_routes import body
    data = body(AddressSchema)
    return jsonify(code='ADDRESS_UPDATED', address=address_json(address_service.update_address(
        g.mobile_account_user.MaNguoiDung, address_id, data)))


@mobile_account_bp.post('/addresses/<int:address_id>/delete')
def delete_address(address_id):
    from app.routes.mobile_checkout_routes import body
    body(Schema)
    address_service.delete_address(g.mobile_account_user.MaNguoiDung, address_id)
    return jsonify(code='ADDRESS_DELETED')


@mobile_account_bp.post('/addresses/<int:address_id>/primary')
def primary_address(address_id):
    from app.routes.mobile_checkout_routes import body
    body(Schema)
    address_service.make_primary(g.mobile_account_user.MaNguoiDung, address_id)
    return jsonify(code='ADDRESS_UPDATED')


@mobile_account_bp.errorhandler(AuthError)
@mobile_account_bp.errorhandler(address_service.AddressError)
@mobile_account_bp.errorhandler(ImageError)
def error_response(error):
    return jsonify(code=error.code), error.status


@mobile_account_bp.errorhandler(413)
def too_large(error):
    return jsonify(code='IMAGE_TOO_LARGE' if request.endpoint == 'mobile_account.avatar' else 'INVALID_REQUEST'), 413


mobile_account_bp.after_request(mobile_headers)
