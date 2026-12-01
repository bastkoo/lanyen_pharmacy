"""Separate JWT read API for role 1; never authenticates with Web cookies."""
from flask import Blueprint, jsonify, request
from marshmallow import Schema, fields, validate, ValidationError

from app.routes.mobile_auth_routes import mobile_headers
from app.services import mobile_auth_service, mobile_employee_order_service as service
from app.services.auth_service import AuthError

mobile_employee_order_bp = Blueprint('mobile_employee_orders', __name__,
                                    url_prefix='/api/mobile/employee')


class OrderQuery(Schema):
    status = fields.String(load_default='processing', validate=validate.OneOf(['processing', 'shipping']))
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=20, validate=validate.Range(min=1, max=50))


@mobile_employee_order_bp.before_request
def authenticate():
    request.max_content_length = 16 * 1024
    if request.method == 'OPTIONS':
        return None
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    user = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    if user.VaiTro != 1:
        raise AuthError('FORBIDDEN', 403)


@mobile_employee_order_bp.get('/orders')
def orders():
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Duplicate query')
        values = OrderQuery().load(request.args.to_dict())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='EMPLOYEE_ORDERS_LISTED', **service.list_orders(**values))


@mobile_employee_order_bp.get('/home')
def home():
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_HOME', **service.home())


@mobile_employee_order_bp.get('/orders/<int:order_id>/detail')
def detail(order_id):
    if request.args:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_ORDER_DETAIL', order=service.detail(order_id))


@mobile_employee_order_bp.errorhandler(AuthError)
def failure(error):
    return jsonify(code=error.code), error.status


@mobile_employee_order_bp.errorhandler(413)
def too_large(error):
    return jsonify(code='INVALID_REQUEST'), 413


mobile_employee_order_bp.after_request(mobile_headers)
