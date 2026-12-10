"""Bổ sung ảnh, tồn kho và hạn dùng để cấu hình khuyến mãi trên Mobile.

Read metadata for Mobile promotion configuration, without altering Web rules."""
from app.repositories import inventory_repository
from app.services.inventory_service import current_date
from app.services.product_service import database_operation, list_products
from app.services import promotion_item_service


@database_operation
def enrich(data):
    """Bổ sung tồn kho và hạn sử dụng vào danh sách thuốc khuyến mãi Mobile."""
    today = current_date()
    facts = inventory_repository.promotion_facts({item['MaThuoc'] for item in data['items']}, today)
    return dict(data, as_of=today.isoformat(), items=[dict(item, **{
        key: value for key, value in facts.get(item['MaThuoc'], {}).items() if key != 'MaThuoc'
    }) for item in data['items']])


def products(filters):
    """Lấy danh sách thuốc phục vụ cấu hình chương trình khuyến mãi."""
    return enrich(list_products(filters))


def items(promotion_id, page, per_page):
    """Lấy các thuốc đã chọn trong chương trình và bổ sung thông tin tồn kho."""
    return enrich(promotion_item_service.list_items(promotion_id, page, per_page))
