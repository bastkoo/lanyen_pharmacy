"""Payload riêng cho API Mobile, tái sử dụng quy tắc tên/điện thoại của Web."""
from marshmallow import Schema, fields, validate

from app.schemas.auth_schema import RegisterSchema


class MobileOtpVerifySchema(Schema):
    """Schema MobileOtpVerifySchema: định nghĩa các trường và ràng buộc dữ liệu cho đăng nhập, OTP và phiên người dùng cho Mobile."""
    challenge_token = fields.String(required=True, validate=validate.Length(min=1, max=4096))
    otp = fields.String(required=True, validate=validate.Regexp(r"^[0-9]{6}$"))


class MobileRegisterSchema(RegisterSchema):
    """Schema MobileRegisterSchema: định nghĩa các trường và ràng buộc dữ liệu cho đăng nhập, OTP và phiên người dùng cho Mobile."""
    registration_token = fields.String(required=True, validate=validate.Length(min=1, max=4096))


class MobileRefreshSchema(Schema):
    """Schema MobileRefreshSchema: định nghĩa các trường và ràng buộc dữ liệu cho đăng nhập, OTP và phiên người dùng cho Mobile."""
    refresh_token = fields.String(required=True, validate=validate.Length(min=1, max=4096))
