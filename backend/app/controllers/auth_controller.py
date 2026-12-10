"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho đăng nhập, OTP và phiên người dùng."""
import secrets
from functools import wraps

from flask import g, jsonify, request, session
from marshmallow import ValidationError

from app.schemas.auth_schema import OtpRequestSchema, OtpVerifySchema, RegisterSchema, UserSchema, ProfileSchema
from app.services import auth_service, otp_service
from app.utils.auth import csrf_token
from app.schemas.unit_schema import UnitQuerySchema
from app.services.points_service import list_points


def payload(schema):
    """Tạo decorator kiểm tra JSON qua schema trước khi gọi view."""
    def decorate(view):
        """Tạo lớp bọc cho view, áp dụng quy tắc của payload trước khi thực thi."""
        @wraps(view)
        def wrapped():
            """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của decorate."""
            if not request.is_json:
                return jsonify(code='JSON_REQUIRED'), 415
            body = request.get_json(silent=True)
            if not isinstance(body, dict):
                return jsonify(code='INVALID_REQUEST'), 400
            try:
                return view(schema().load(body))
            except ValidationError:
                return jsonify(code='INVALID_REQUEST'), 400
            except auth_service.AuthError as error:
                return jsonify(code=error.code), error.status
        return wrapped
    return decorate


def authenticated(user):
    """Hoàn tất đăng nhập và trả thông tin người dùng cùng dữ liệu phiên."""
    from app.services.cart_service import merge_guest
    merge_guest(user.MaNguoiDung)
    session.clear()
    session.permanent = True
    session['user_id'] = user.MaNguoiDung
    return jsonify(code='AUTHENTICATED', user=UserSchema().dump(user), csrf_token=csrf_token())


@payload(OtpRequestSchema)
def request_otp(data):
    """Yêu cầu gửi OTP sau khi kiểm tra số điện thoại và giới hạn tần suất."""
    phone = otp_service.normalize_phone(data['phone'])
    session.pop('verification_proof', None)
    session.setdefault('otp_binding', secrets.token_urlsafe(32))
    return jsonify(otp_service.request_otp(phone, request.remote_addr or 'unknown'))


@payload(OtpVerifySchema)
def verify_otp(data):
    """Xác minh OTP và trả kết quả đăng nhập hoặc bước đăng ký tiếp theo."""
    phone = otp_service.normalize_phone(data['phone'])
    binding = session.get('otp_binding')
    if not binding:
        raise auth_service.AuthError('VERIFICATION_EXPIRED', 401)
    proof = otp_service.verify_otp(phone, data['otp'], request.remote_addr or 'unknown', binding)
    session['verification_proof'] = proof
    user = auth_service.login_phone(phone)
    if user is None:
        return jsonify(code='PROFILE_REQUIRED', csrf_token=csrf_token())
    otp_service.consume_proof(proof, binding)
    return authenticated(user)


@payload(RegisterSchema)
def register(data):
    """Hoàn tất đăng ký từ thông tin khách hàng và bằng chứng OTP."""
    proof = session.pop('verification_proof', None)
    binding = session.get('otp_binding', '')
    if not proof or not binding:
        raise auth_service.AuthError('VERIFICATION_EXPIRED', 401)
    phone = otp_service.consume_proof(proof, binding)
    return authenticated(auth_service.login_phone(phone, data['ho_ten']))


def me():
    """Trả thông tin tài khoản hiện đang đăng nhập."""
    return jsonify(code='AUTHENTICATED', user=UserSchema().dump(g.current_user), csrf_token=csrf_token())


@payload(ProfileSchema)
def update_profile(data):
    """Kiểm tra và cập nhật thông tin hồ sơ người dùng."""
    return jsonify(code='PROFILE_UPDATED', user=auth_service.update_profile(g.current_user.MaNguoiDung, data))


def points():
    """Trả lịch sử và số dư xu của tài khoản đang đăng nhập."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated query')
        filters = UnitQuerySchema().load(request.args.to_dict())
    except ValidationError:
        return jsonify(code='INVALID_REQUEST'), 400
    return jsonify(code='POINTS_LISTED', **list_points(g.current_user.MaNguoiDung, **filters))


def logout():
    """Kết thúc phiên đăng nhập theo cơ chế xác thực của API."""
    session.clear()
    return jsonify(code='LOGGED_OUT')
