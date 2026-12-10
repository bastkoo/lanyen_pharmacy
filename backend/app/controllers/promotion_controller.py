"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho chương trình khuyến mãi."""
from flask import jsonify, request
from marshmallow import ValidationError

from app.schemas.promotion_schema import PromotionSchema
from app.schemas.unit_schema import UnitQuerySchema
from app.services import promotion_service as service


def payload(schema=PromotionSchema):
    """Đọc đối tượng JSON của yêu cầu, kiểm tra qua schema và chuyển lỗi dữ liệu thành lỗi API."""
    if not request.is_json:
        raise service.PromotionError('JSON_REQUIRED', 415)
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        raise service.PromotionError('INVALID_REQUEST', 400)
    try:
        return schema().load(body)
    except ValidationError:
        raise service.PromotionError('INVALID_REQUEST', 400) from None


def query_payload():
    """Tạo decorator kiểm tra tham số truy vấn trước khi gọi view."""
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated parameters')
        query = UnitQuerySchema().load(request.args.to_dict())
    except ValidationError:
        raise service.PromotionError('INVALID_REQUEST', 400) from None
    return query


def list_promotions():
    """Lấy danh sách chương trình khuyến mãi theo bộ lọc."""
    return jsonify(code='PROMOTIONS_LISTED', **service.list_promotions(**query_payload()))


def get_promotion(promotion_id):
    """Gọi service để đọc chương trình khuyến mãi và trả phản hồi JSON."""
    return jsonify(code='PROMOTION_FOUND', promotion=service.get_promotion(promotion_id))


def create_promotion():
    """Gọi service để tạo chương trình khuyến mãi và trả phản hồi JSON."""
    return jsonify(code='PROMOTION_CREATED', promotion=service.create_promotion(payload())), 201


def update_promotion(promotion_id):
    """Gọi service để sửa chương trình khuyến mãi và trả phản hồi JSON."""
    return jsonify(code='PROMOTION_UPDATED', promotion=service.update_promotion(promotion_id, payload()))


def delete_promotion(promotion_id):
    """Gọi service để xóa chương trình khuyến mãi và trả phản hồi JSON."""
    service.delete_promotion(promotion_id)
    return jsonify(code='PROMOTION_DELETED')
