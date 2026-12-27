"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho thuốc."""
from flask import jsonify, request
from marshmallow import ValidationError

from app.schemas.product_schema import ProductCreateSchema, ProductQuerySchema, ProductSchema
from app.services import product_service as service


def payload(schema):
    """Đọc đối tượng JSON của yêu cầu, kiểm tra qua schema và chuyển lỗi dữ liệu thành lỗi API."""
    if not request.is_json:
        raise service.ProductError('JSON_REQUIRED', 415)
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        raise service.ProductError('INVALID_REQUEST', 400)
    try:
        return schema().load(body)
    except ValidationError:
        raise service.ProductError('INVALID_REQUEST', 400) from None


def list_products():
    """Lấy danh sách thuốc theo bộ lọc hoặc phân trang được cung cấp."""
    try:
        # Reject repeated parameters rather than silently ignoring one value.
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated parameters')
        filters = ProductQuerySchema().load(request.args.to_dict())
    except ValidationError:
        raise service.ProductError('INVALID_REQUEST', 400) from None
    if 'phan_loai' in filters:
        filters['phan_loai'] = filters['phan_loai'] == 'true'
    return jsonify(code='PRODUCTS_LISTED', **service.list_products(filters))


def get_product(product_id):
    """Gọi service để đọc thuốc và trả phản hồi JSON."""
    return jsonify(code='PRODUCT_FOUND', product=service.get_product(product_id))


def create_product():
    """Gọi service để tạo thuốc và trả phản hồi JSON."""
    return jsonify(code='PRODUCT_CREATED', product=service.create_product(payload(ProductCreateSchema))), 201


def update_product(product_id):
    """Gọi service để sửa thuốc và trả phản hồi JSON."""
    return jsonify(code='PRODUCT_UPDATED', product=service.update_product(product_id, payload(ProductSchema)))


def delete_product(product_id):
    """Gọi service để xóa thuốc và trả phản hồi JSON."""
    service.delete_product(product_id)
    return jsonify(code='PRODUCT_DELETED')


def discontinue_product(product_id):
    """Chỉ ngưng sử dụng thuốc theo mã; không nhận trạng thái tùy ý từ client."""
    return jsonify(code='PRODUCT_DISCONTINUED', product=service.discontinue_product(product_id))


def reactivate_product(product_id):
    """Kích hoạt lại thuốc qua thao tác dành riêng cho Quản lý."""
    return jsonify(code='PRODUCT_REACTIVATED', product=service.reactivate_product(product_id))
