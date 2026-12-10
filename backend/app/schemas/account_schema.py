"""Schema Marshmallow cho API quản lý tài khoản: tạo, sửa, lọc và khóa/mở khóa.

Khai báo trường được phép nhận, chuẩn hóa chuỗi/số điện thoại và kiểm tra kiểu
dữ liệu trước khi vào Service. Phản hồi tái sử dụng UserSchema của luồng xác thực.
"""

from marshmallow import Schema, ValidationError, fields, pre_load, validate

from app.schemas.auth_schema import OtpRequestSchema, UserSchema
from app.schemas.product_schema import https_url
from app.schemas.unit_schema import UnitQuerySchema
from app.services.otp_service import AuthError, normalize_phone


class AccountSchema(Schema):
    """Dữ liệu tạo/sửa: bắt buộc tên, số điện thoại và vai trò; hồ sơ phụ tùy chọn."""
    HoTen = fields.String(required=True, validate=validate.Length(min=1, max=255))
    SDT = fields.String(required=True, validate=validate.Length(min=1, max=15))
    VaiTro = fields.Integer(required=True, strict=True, validate=validate.OneOf([0, 1, 2]))
    Email = fields.Email(allow_none=True, validate=validate.Length(max=255))
    AnhDaiDien = fields.String(allow_none=True, validate=https_url)

    @pre_load
    def normalize_values(self, data, **kwargs):
        """Cắt khoảng trắng, chặn ký tự điều khiển và chuẩn hóa số điện thoại.

        Kiểm tra vai trò đúng kiểu int, không nhận boolean/chuỗi thay số.
        Email và URL ảnh rỗng được chuyển thành None; không sửa object đầu vào.
        """
        data = dict(data)
        if 'VaiTro' in data and type(data['VaiTro']) is not int:
            raise ValidationError({'VaiTro': ['Must be an integer']})
        for key in ('HoTen', 'Email', 'AnhDaiDien'):
            value = data.get(key)
            if isinstance(value, str):
                if any(ord(char) < 32 for char in value):
                    raise ValidationError({key: ['Invalid text']})
                data[key] = value.strip()
                if key != 'HoTen' and not data[key]:
                    data[key] = None
        if 'SDT' in data:
            try:
                raw = OtpRequestSchema().load({'phone': data['SDT']})['phone']
                data['SDT'] = normalize_phone(raw)
            except (ValidationError, AuthError):
                raise ValidationError({'SDT': ['Invalid phone']}) from None
        return data


class AccountCreateSchema(AccountSchema):
    """Khi tạo mới, điền None cho email/ảnh bị bỏ qua; khi sửa thì giữ giá trị cũ."""
    Email = fields.Email(allow_none=True, load_default=None, validate=validate.Length(max=255))
    AnhDaiDien = fields.String(allow_none=True, load_default=None, validate=https_url)


class AccountStatusSchema(Schema):
    """Chỉ nhận TrangThai để khóa (True) hoặc mở khóa (False) tài khoản."""
    TrangThai = fields.Boolean(required=True)

    @pre_load
    def strict_status(self, data, **kwargs):
        """Bắt buộc boolean JSON thật, không chấp nhận số hay chuỗi tương đương."""
        if 'TrangThai' in data and type(data['TrangThai']) is not bool:
            raise ValidationError({'TrangThai': ['Must be a boolean']})
        return data


class AccountQuerySchema(UnitQuerySchema):
    """Bộ lọc tên/SĐT, vai trò, trạng thái; kế thừa quy tắc phân trang có sẵn."""
    search = fields.String(load_default='', validate=validate.Length(max=255))
    role = fields.Integer(validate=validate.OneOf([0, 1, 2]))
    status = fields.String(validate=validate.OneOf(['true', 'false']))

    @pre_load
    def normalize_search(self, data, **kwargs):
        """Cắt khoảng trắng từ khóa và từ chối ký tự NUL trước khi truy vấn."""
        data = dict(data)
        if 'search' in data:
            if '\x00' in data['search']:
                raise ValidationError({'search': ['Invalid text']})
            data['search'] = data['search'].strip()
        return data


# Dùng lại bảy trường tài khoản công khai; không trả OTP hoặc thông tin session.
AccountOutputSchema = UserSchema
