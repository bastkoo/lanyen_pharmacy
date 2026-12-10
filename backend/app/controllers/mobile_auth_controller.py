"""Điều phối HTTP cho Mobile JWT, không truy cập Flask session/cookie."""
from functools import wraps

from flask import jsonify, request
from marshmallow import ValidationError
from app.schemas.auth_schema import OtpRequestSchema

from app.schemas.mobile_auth_schema import (
    MobileOtpVerifySchema, MobileRegisterSchema, MobileRefreshSchema,
)
from app.services import mobile_auth_service
from app.services.otp_service import AuthError


def payload(schema):
    """Tạo decorator kiểm tra JSON qua schema trước khi gọi view."""
    def decorate(view):
        """Tạo lớp bọc cho view, áp dụng quy tắc của payload trước khi thực thi."""
        @wraps(view)
        def wrapped():
            """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của decorate."""
            if not request.is_json:
                return jsonify(code="JSON_REQUIRED"), 415
            body = request.get_json(silent=True)
            if not isinstance(body, dict):
                return jsonify(code="INVALID_REQUEST"), 400
            try:
                data = schema().load(body)
            except ValidationError:
                return jsonify(code="INVALID_REQUEST"), 400
            return jsonify(view(data))
        return wrapped
    return decorate


@payload(OtpRequestSchema)
def request_otp(data):
    """Yêu cầu gửi OTP sau khi kiểm tra số điện thoại và giới hạn tần suất."""
    return mobile_auth_service.request_otp(data["phone"], request.remote_addr or "unknown")


@payload(MobileOtpVerifySchema)
def verify_otp(data):
    """Xác minh OTP và trả kết quả đăng nhập hoặc bước đăng ký tiếp theo."""
    return mobile_auth_service.verify_otp(data["challenge_token"], data["otp"],
                                          request.remote_addr or "unknown")


@payload(MobileRegisterSchema)
def register(data):
    """Hoàn tất đăng ký từ thông tin khách hàng và bằng chứng OTP."""
    return mobile_auth_service.register(data["registration_token"], data["ho_ten"])


def me():
    """Trả thông tin tài khoản hiện đang đăng nhập."""
    header = request.headers.get("Authorization", "")
    if not header.startswith("Bearer ") or not header[7:].strip():
        raise AuthError("UNAUTHENTICATED", 401)
    return jsonify(mobile_auth_service.me(header[7:].strip()))


@payload(MobileRefreshSchema)
def refresh(data):
    """Xoay refresh token trong Redis, giữ hạn phiên và từ chối token phát lại."""
    return mobile_auth_service.refresh(data["refresh_token"])


@payload(MobileRefreshSchema)
def logout(data):
    """Kết thúc phiên đăng nhập theo cơ chế xác thực của API."""
    return mobile_auth_service.logout(data["refresh_token"])
