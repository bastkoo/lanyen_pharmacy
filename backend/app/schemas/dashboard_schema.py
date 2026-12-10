"""Khai báo cấu trúc dữ liệu, kiểm tra đầu vào và tuần tự hóa cho thống kê tổng quan."""
from marshmallow import Schema, fields, validate


# Labels copied from the approved DonHang model comments; no revenue policy inferred.
ORDER_STATUS_LABELS = {0: 'Chờ duyệt', 1: 'Đang xử lý', 2: 'Đang giao',
                       3: 'Hoàn thành', 4: 'Đã hủy', 5: 'Đổi trả'}


class DashboardQuerySchema(Schema):
    """Schema DashboardQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho thống kê tổng quan."""
    days = fields.Integer(load_default=30, validate=validate.OneOf([7, 30, 90]))


class RecentOrdersQuerySchema(DashboardQuerySchema):
    """Schema RecentOrdersQuerySchema: định nghĩa các trường và ràng buộc dữ liệu cho thống kê tổng quan."""
    limit = fields.Integer(load_default=5, validate=validate.Range(min=1, max=20))


class RecentOrderSchema(Schema):
    # PostgreSQL BIGINT can exceed JavaScript's safe integer range.
    """Schema RecentOrderSchema: định nghĩa các trường và ràng buộc dữ liệu cho thống kê tổng quan."""
    MaDonHang = fields.String()
    NgayDat = fields.DateTime()
    TongThanhToan = fields.String()
    TrangThaiDonHang = fields.Integer()
    TenTrangThai = fields.Method('status_label')

    def status_label(self, order):
        """Ánh xạ mã trạng thái đơn hàng thành nhãn hiển thị."""
        return ORDER_STATUS_LABELS.get(order['TrangThaiDonHang'], 'Không xác định')
