"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho danh mục thuốc công khai."""
from flask import jsonify, request
from marshmallow import ValidationError

from app.schemas.public_catalog_schema import PublicCategoryQuerySchema, PublicProductQuerySchema
from app.services import category_service, product_service
from app.schemas.public_catalog_schema import PublicPromotionQuerySchema
from app.schemas.public_catalog_schema import PublicProductDetailQuerySchema
from app.services import public_promotion_service


def query(schema):
    """Đọc và kiểm tra các tham số truy vấn theo schema."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated parameters')
        return schema().load(request.args.to_dict())
    except ValidationError:
        raise product_service.ProductError('INVALID_REQUEST', 400) from None


def list_categories():
    """Lấy danh sách danh mục thuốc theo bộ lọc hoặc phân trang được cung cấp."""
    filters = query(PublicCategoryQuerySchema)
    return jsonify(code='CATEGORIES_LISTED', **category_service.list_categories(**filters))


def list_products():
    """Lấy danh sách thuốc theo bộ lọc hoặc phân trang được cung cấp."""
    filters = query(PublicProductQuerySchema)
    if 'ke_don' in filters:
        filters['ke_don'] = filters['ke_don'] == 'true'
    return jsonify(code='PRODUCTS_LISTED', **product_service.list_public_products(filters))


def list_mobile_products():
    """Trả danh sách thuốc công khai theo cấu trúc dành cho Mobile."""
    filters = query(PublicProductQuerySchema)
    if 'ke_don' in filters:
        filters['ke_don'] = filters['ke_don'] == 'true'
    return jsonify(code='PRODUCTS_LISTED',
                   **product_service.list_public_products(filters, extended_search=True))


def list_promotions():
    """Lấy danh sách chương trình khuyến mãi theo bộ lọc."""
    return jsonify(code='PROMOTIONS_LISTED', **public_promotion_service.list_programs(**query(PublicPromotionQuerySchema)))


def promotion_products(promotion_id):
    """Trả danh sách thuốc có thể chọn khi cấu hình khuyến mãi."""
    return jsonify(code='PROMOTION_PRODUCTS_LISTED',
                   **public_promotion_service.list_products(promotion_id, **query(PublicPromotionQuerySchema)))


def product_detail(product_id):
    """Trả thông tin chi tiết thuốc công khai."""
    return jsonify(code='PRODUCT_FOUND', product=product_service.get_public_product(
        product_id, **query(PublicProductDetailQuerySchema)))
