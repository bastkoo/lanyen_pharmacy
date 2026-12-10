"""Thực hiện nghiệp vụ và phối hợp các thành phần liên quan cho tồn kho và hạn sử dụng."""
from datetime import datetime, timedelta, timezone

from app.repositories import inventory_repository as inventory
from app.schemas.batch_schema import ExpirySchema, InventorySummarySchema
from app.services.batch_service import page_data
from app.services.product_service import database_operation
from app.services.auth_service import AuthError


def current_date():
    """Lấy ngày hiện tại theo múi giờ được dùng cho nghiệp vụ tồn kho."""
    return datetime.now(timezone(timedelta(hours=7))).date()


@database_operation
def with_product_images(data):
    # Một truy vấn ảnh cho cả trang; không đổi bộ lọc/sắp xếp của kho Web.
    """Bổ sung hình ảnh thuốc vào dữ liệu cảnh báo tồn kho hoặc hạn dùng."""
    images = inventory.product_images({item['MaThuoc'] for item in data['items']})
    return dict(data, items=[dict(item, HinhAnh=images.get(item['MaThuoc'])) for item in data['items']])


def usable_stock(product_ids):
    """Tổng hợp lượng thuốc còn sử dụng được theo ngày hiện tại."""
    return inventory.usable_totals(product_ids, current_date())


def deduct_order_stock(required):
    """Khóa và kiểm tra lại tồn các lô theo FIFO rồi trừ số lượng quy đổi trong giao dịch của bên gọi; không commit tại đây."""
    if not required or any(type(count) is not int or count <= 0 for count in required.values()):
        raise AuthError('OUT_OF_STOCK', 409)
    batches = inventory.lock_usable_batches_fifo(list(required), current_date())
    totals = {}
    for batch in batches:
        totals[batch.MaThuoc] = totals.get(batch.MaThuoc, 0) + batch.SoLuongTon
    if any(count > totals.get(product, 0) for product, count in required.items()):
        raise AuthError('OUT_OF_STOCK', 409)
    remaining = dict(required)
    allocations = []
    for batch in batches:
        amount = min(remaining[batch.MaThuoc], batch.SoLuongTon)
        batch.SoLuongTon -= amount
        remaining[batch.MaThuoc] -= amount
        if amount:
            allocations.append(dict(MaLo=str(batch.MaLo), MaThuoc=batch.MaThuoc, SoLuong=amount))
    return allocations


@database_operation
def summary(page, per_page, low_stock=False):
    """Tổng hợp tồn kho theo thuốc, hỗ trợ chỉ lấy thuốc dưới ngưỡng cảnh báo và phân trang."""
    items, total = inventory.summary(page, per_page, low_stock=low_stock)
    return page_data(InventorySummarySchema(many=True).dump(items), total, page, per_page)


@database_operation
def expiring(days, status, page, per_page):
    """Lấy lô sắp hết hạn hoặc đã hết hạn, gắn nhãn hạn dùng và thông tin phân trang."""
    today = current_date()
    until = today + timedelta(days=days)
    items, total = inventory.expiring(today, until, status, page, per_page)
    items = [dict(item, TrangThaiHan='EXPIRED' if status == 'expired' else 'EXPIRING') for item in items]
    return dict(page_data(ExpirySchema(many=True).dump(items), total, page, per_page),
                as_of=today.isoformat(), days=days, status=status)
