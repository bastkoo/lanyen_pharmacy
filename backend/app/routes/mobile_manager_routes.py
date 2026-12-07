"""Read-only manager JWT endpoints; reuse Web revenue and inventory rules."""
from flask import Blueprint, jsonify, request
from marshmallow import Schema, fields, validate, ValidationError

from app.routes.mobile_auth_routes import mobile_headers
from app.routes.product_routes import product_error
from app.services import mobile_auth_service, dashboard_service, inventory_service
from app.services.auth_service import AuthError
from app.services.product_service import ProductError
from app.schemas.dashboard_schema import DashboardQuerySchema

mobile_manager_bp = Blueprint('mobile_manager', __name__, url_prefix='/api/mobile/manager')


class PageQuery(Schema):
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=5, validate=validate.Range(min=1, max=50))


def query(schema):
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Duplicate query')
        return schema().load(request.args.to_dict())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None


@mobile_manager_bp.before_request
def authenticate():
    if request.method == 'OPTIONS':
        return None
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro != 2:
        raise AuthError('FORBIDDEN', 403)


@mobile_manager_bp.get('/dashboard/revenue')
def revenue():
    return jsonify(code='MANAGER_REVENUE', **dashboard_service.revenue(**query(DashboardQuerySchema)))


@mobile_manager_bp.get('/inventory/low-stock')
def low_stock():
    return jsonify(code='LOW_STOCK_LISTED', **inventory_service.with_product_images(
        inventory_service.summary(**query(PageQuery), low_stock=True)))


@mobile_manager_bp.get('/inventory/expiring')
def expiring():
    return jsonify(code='EXPIRING_BATCHES_LISTED', **inventory_service.with_product_images(
        inventory_service.expiring(**query(PageQuery), days=30, status='expiring')))


@mobile_manager_bp.errorhandler(AuthError)
def auth_error(error):
    return jsonify(code=error.code), error.status


mobile_manager_bp.register_error_handler(ProductError, product_error)
mobile_manager_bp.after_request(mobile_headers)
