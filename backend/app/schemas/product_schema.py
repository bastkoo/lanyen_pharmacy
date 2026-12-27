"""Khai báo cấu trúc dữ liệu, kiểm tra đầu vào và tuần tự hóa cho thuốc."""
from urllib.parse import urlsplit

from marshmallow import Schema, ValidationError, fields, pre_load, validate


def required_text(max_length=None):
    """Kiểm tra chuỗi bắt buộc có nội dung sau khi loại khoảng trắng."""
    return fields.String(required=True, validate=validate.Length(min=1, max=max_length))


def https_url(value):
    """Kiểm tra đường dẫn hình ảnh sử dụng HTTPS và có định dạng hợp lệ."""
    validate.URL(schemes={'https'})(value)
    try:
        parsed = urlsplit(value)
        parsed.port  # Reject malformed/out-of-range ports.
        if parsed.scheme != 'https' or any(char.isspace() for char in value) or '\\' in value:
            raise ValueError
    except ValueError:
        raise ValidationError('Invalid HTTPS URL') from None


class ProductSchema(Schema):
    """Schema ProductSchema: định nghĩa các trường và ràng buộc dữ liệu cho thuốc."""
    MaThuoc = fields.Integer(dump_only=True)
    NgungSuDung = fields.Boolean(dump_only=True, dump_default=False)
    MaLoaiThuoc = fields.Integer(required=True, strict=True, validate=validate.Range(min=1, max=2147483647))
    HinhAnh = fields.String(required=True, validate=https_url)
    TenThuoc = required_text(255)
    MoTa = required_text()
    MaDuoc = required_text(50)
    MaVach = required_text(255)
    SoDangKy = required_text(100)
    DangBaoChe = required_text(255)
    QuyCachDongGoi = required_text(255)
    NhaSanXuat = required_text(255)
    NuocSanXuat = required_text(255)
    CachDung = required_text()
    ChongChiDinh = required_text()
    BaoQuan = required_text()
    NguongTonKho = fields.Integer(required=True, strict=True, validate=validate.Range(min=0, max=2147483647))
    PhanLoai = fields.Boolean()
    KeDon = fields.Boolean(required=True)

    @pre_load
    def validate_types_and_trim(self, data, **kwargs):
        """Kiểm tra kiểu dữ liệu và loại khoảng trắng thừa của thông tin thuốc."""
        data = dict(data)
        for key in ('MaLoaiThuoc', 'NguongTonKho'):
            if key in data and type(data[key]) is not int:
                raise ValidationError({key: ['Must be an integer']})
        for key in ('PhanLoai', 'KeDon'):
            if key in data and type(data[key]) is not bool:
                raise ValidationError({key: ['Must be a boolean']})
        for key, value in data.items():
            if isinstance(value, str):
                if '\x00' in value:
                    raise ValidationError({key: ['Invalid text']})
                data[key] = value.strip()
        return data


class ProductCreateSchema(ProductSchema):
    """Schema ProductCreateSchema: định nghĩa các trường và ràng buộc dữ liệu cho thuốc."""
    PhanLoai = fields.Boolean(load_default=False)


class ProductQuerySchema(Schema):
    """Schema ProductQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho thuốc."""
    search = fields.String(load_default='', validate=validate.Length(max=255))
    category_id = fields.Integer(validate=validate.Range(min=1, max=2147483647))
    phan_loai = fields.String(validate=validate.OneOf(['true', 'false']))
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=20, validate=validate.Range(min=1, max=100))
    sort_by = fields.String(load_default='MaThuoc', validate=validate.OneOf(
        ['MaThuoc', 'TenThuoc', 'MaDuoc', 'MaVach', 'SoDangKy', 'MaLoaiThuoc', 'NguongTonKho', 'PhanLoai']))
    sort_order = fields.String(load_default='asc', validate=validate.OneOf(['asc', 'desc']))
