"""Separate employee JWT API; never authenticates with Web cookies."""
from flask import Blueprint, jsonify, request, g
from marshmallow import Schema, fields, validate, ValidationError

from app.routes.mobile_auth_routes import mobile_headers
from app.services import mobile_auth_service, mobile_employee_order_service as service
from app.services.auth_service import AuthError

mobile_employee_order_bp = Blueprint('mobile_employee_orders', __name__,
                                    url_prefix='/api/mobile/employee')


class OrderQuery(Schema):
    search = fields.String(load_default='', validate=[validate.Length(max=100),
        validate.Regexp(r'^[^\x00]*$')])
    status = fields.String(load_default='processing', validate=validate.OneOf(['processing', 'shipping']))
    page = fields.Integer(load_default=1, validate=validate.Range(min=1, max=2147483647))
    per_page = fields.Integer(load_default=20, validate=validate.Range(min=1, max=50))


class OrderUpdate(Schema):
    from_status = fields.Integer(strict=True, required=True, validate=validate.OneOf([0, 1, 2]))
    to_status = fields.Integer(strict=True, required=True, validate=validate.OneOf([2, 3]))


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
    g.mobile_employee_user = user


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


@mobile_employee_order_bp.post('/orders/<int:order_id>/cancel')
def cancel(order_id):
    if request.args or not request.is_json or request.get_json(silent=True) != {}:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(code='EMPLOYEE_ORDER_CANCELLED', order=service.cancel(g.mobile_employee_user, order_id))


@mobile_employee_order_bp.post('/orders/<int:order_id>/status')
def update(order_id):
    if request.args or not request.is_json:
        raise AuthError('INVALID_REQUEST', 400)
    try:
        body = request.get_json(silent=True)
        if not isinstance(body, dict):
            raise ValidationError('Expected object')
        values = OrderUpdate().load(body)
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='EMPLOYEE_ORDER_UPDATED', order=service.update(g.mobile_employee_user, order_id, **values))


@mobile_employee_order_bp.errorhandler(AuthError)
def failure(error):
    return jsonify(code=error.code), error.status


@mobile_employee_order_bp.errorhandler(413)
def too_large(error):
    return jsonify(code='INVALID_REQUEST'), 413


mobile_employee_order_bp.after_request(mobile_headers)
