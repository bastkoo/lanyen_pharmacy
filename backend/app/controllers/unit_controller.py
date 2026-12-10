"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho đơn vị tính và giá bán."""
from flask import jsonify, request
from marshmallow import ValidationError

from app.schemas.unit_schema import UnitQuerySchema, UnitSchema
from app.services import unit_service as service


def payload():
    """Đọc đối tượng JSON của yêu cầu, kiểm tra qua schema và chuyển lỗi dữ liệu thành lỗi API."""
    if not request.is_json:
        raise service.UnitError('JSON_REQUIRED', 415)
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        raise service.UnitError('INVALID_REQUEST', 400)
    try:
        return UnitSchema().load(body)
    except ValidationError:
        raise service.UnitError('INVALID_REQUEST', 400) from None


def list_units(product_id):
    """Lấy danh sách đơn vị tính và giá bán theo bộ lọc hoặc phân trang được cung cấp."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated parameters')
        filters = UnitQuerySchema().load(request.args.to_dict())
    except ValidationError:
        raise service.UnitError('INVALID_REQUEST', 400) from None
    return jsonify(code='UNITS_LISTED', **service.list_units(product_id, **filters))


def get_unit(product_id, unit_id):
    """Gọi service để đọc đơn vị tính và giá bán và trả phản hồi JSON."""
    return jsonify(code='UNIT_FOUND', unit=service.get_unit(product_id, unit_id))


def create_unit(product_id):
    """Gọi service để tạo đơn vị tính và giá bán và trả phản hồi JSON."""
    return jsonify(code='UNIT_CREATED', unit=service.create_unit(product_id, payload())), 201


def update_unit(product_id, unit_id):
    """Gọi service để sửa đơn vị tính và giá bán và trả phản hồi JSON."""
    return jsonify(code='UNIT_UPDATED', unit=service.update_unit(product_id, unit_id, payload()))


def delete_unit(product_id, unit_id):
    """Gọi service để xóa đơn vị tính và giá bán và trả phản hồi JSON."""
    service.delete_unit(product_id, unit_id)
    return jsonify(code='UNIT_DELETED')
