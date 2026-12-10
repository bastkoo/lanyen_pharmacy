"""Khai báo cấu trúc dữ liệu, kiểm tra đầu vào và tuần tự hóa cho danh mục thuốc công khai."""
from marshmallow import Schema, ValidationError, fields, pre_load, validate


class PublicCategoryQuerySchema(Schema):
    """Schema PublicCategoryQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho danh mục thuốc công khai."""
    search = fields.String(load_default='', validate=validate.Length(max=255))
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=100, validate=validate.Range(min=1, max=100))

    @pre_load
    def trim_search(self, data, **kwargs):
        """Loại bỏ khoảng trắng thừa trong từ khóa tìm kiếm."""
        data = dict(data)
        if '\x00' in data.get('search', ''):
            raise ValidationError({'search': ['Invalid text']})
        if 'search' in data:
            data['search'] = data['search'].strip()
        return data


class PublicProductQuerySchema(PublicCategoryQuerySchema):
    """Schema PublicProductQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho danh mục thuốc công khai."""
    category_id = fields.Integer(validate=validate.Range(min=1, max=2147483647))
    ke_don = fields.String(validate=validate.OneOf(['true', 'false']))
    sort_order = fields.String(load_default='asc', validate=validate.OneOf(['asc', 'desc']))
    per_page = fields.Integer(load_default=12, validate=validate.Range(min=1, max=100))


class PublicProductSchema(Schema):
    """Schema thuốc công khai; không xuất ngưỡng cảnh báo tồn kho nội bộ.

Public browsing fields; internal stock thresholds remain private."""
    MaThuoc = fields.Integer(dump_only=True)
    MaLoaiThuoc = fields.Integer(dump_only=True)
    TenThuoc = fields.String(dump_only=True)
    HinhAnh = fields.String(dump_only=True)
    MoTa = fields.String(dump_only=True)
    QuyCachDongGoi = fields.String(dump_only=True)
    NhaSanXuat = fields.String(dump_only=True)
    NuocSanXuat = fields.String(dump_only=True)
    KeDon = fields.Boolean(dump_only=True)
    PhanLoai = fields.Boolean(dump_only=True)


class PublicPromotionQuerySchema(Schema):
    """Schema PublicPromotionQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho danh mục thuốc công khai."""
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=12, validate=validate.Range(min=1, max=100))


class PublicProductDetailQuerySchema(Schema):
    """Schema PublicProductDetailQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho danh mục thuốc công khai."""
    promotion_id = fields.Integer(validate=validate.Range(min=1, max=2147483647))


class PublicProductDetailSchema(PublicProductSchema):
    """Schema PublicProductDetailSchema: định nghĩa các trường và ràng buộc dữ liệu cho danh mục thuốc công khai."""
    MaDuoc = fields.String(dump_only=True)
    MaVach = fields.String(dump_only=True)
    SoDangKy = fields.String(dump_only=True)
    DangBaoChe = fields.String(dump_only=True)
    CachDung = fields.String(dump_only=True)
    ChongChiDinh = fields.String(dump_only=True)
    BaoQuan = fields.String(dump_only=True)
    PhanLoai = fields.Boolean(dump_only=True)
