"""Khai báo cấu trúc dữ liệu, kiểm tra đầu vào và tuần tự hóa cho danh mục thuốc."""
from marshmallow import Schema, ValidationError, fields, pre_load


class CategorySchema(Schema):
    """Schema CategorySchema: định nghĩa các trường và ràng buộc dữ liệu cho danh mục thuốc."""
    MaLoaiThuoc = fields.Integer(dump_only=True)
    TenLoaiThuoc = fields.String(required=True)

    @pre_load
    def normalize_name(self, data, **kwargs):
        """Loại bỏ khoảng trắng thừa và kiểm tra tên danh mục."""
        data = dict(data)
        name = data.get('TenLoaiThuoc')
        if not isinstance(name, str):
            raise ValidationError('Invalid category name')
        name = ' '.join(name.split())
        if not name or len(name) > 255 or '\x00' in name:
            raise ValidationError('Invalid category name')
        data['TenLoaiThuoc'] = name
        return data
