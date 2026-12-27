"""Khai báo endpoint, kiểm tra yêu cầu và áp dụng cơ chế truy cập cho thuốc."""
from flask import Blueprint, jsonify

from app.controllers import product_controller as controller
from app.services.product_service import ProductError
from app.utils.auth import csrf_protect, require_roles


product_bp = Blueprint('products', __name__, url_prefix='/api/manager/products')
for path, method, view in (
    ('', 'GET', controller.list_products),
    ('/<int:product_id>', 'GET', controller.get_product),
    ('', 'POST', controller.create_product),
    ('/<int:product_id>', 'PUT', controller.update_product),
    ('/<int:product_id>', 'DELETE', controller.delete_product),
    ('/<int:product_id>/discontinue', 'POST', controller.discontinue_product),
    ('/<int:product_id>/reactivate', 'POST', controller.reactivate_product),
):
    if method != 'GET':
        view = csrf_protect(view)
    product_bp.add_url_rule(path, view_func=require_roles(2)(view), methods=[method])


@product_bp.errorhandler(ProductError)
def product_error(error):
    """Chuyển lỗi thuốc hoặc lô thuốc thành phản hồi JSON."""
    return jsonify(code=error.code), error.status


@product_bp.after_request
def no_store(response):
    """Ngăn trình duyệt và proxy lưu cache phản hồi có dữ liệu thay đổi hoặc riêng tư."""
    response.headers['Cache-Control'] = 'no-store'
    response.headers['X-Content-Type-Options'] = 'nosniff'
    return response
