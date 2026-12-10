"""API hội thoại Mobile dùng JWT, tái sử dụng service tư vấn hiện có.

JWT adapter for the existing Web chat services; no cookie authentication."""
from flask import Blueprint, g, jsonify, request
from marshmallow import fields, ValidationError
from werkzeug.exceptions import RequestEntityTooLarge

from app.controllers import chat_controller as controller
from app.routes.mobile_auth_routes import mobile_headers
from app.schemas.order_schema import OfferCheckoutSchema
from app.services import mobile_auth_service, mobile_checkout_service
from app.services import mobile_chat_service
from app.services.auth_service import AuthError
from app.utils.image_validator import MAX_IMAGE_BYTES

mobile_chat_bp = Blueprint('mobile_chat', __name__, url_prefix='/api/mobile/chat')


@mobile_chat_bp.before_request
def authenticate():
    """Xác thực yêu cầu và thiết lập người dùng trong ngữ cảnh xử lý."""
    request.max_content_length = MAX_IMAGE_BYTES + 64 * 1024 if request.path.endswith('/images') else 64 * 1024
    request.max_form_memory_size = 256 * 1024
    request.max_form_parts = 2
    if request.method == 'OPTIONS':
        return
    header = request.headers.get('Authorization', '')
    if not header.startswith('Bearer ') or not header[7:].strip():
        raise AuthError('UNAUTHENTICATED', 401)
    actor = mobile_auth_service.active_user(mobile_auth_service.decode(header[7:].strip(), 'access'))
    employee = request.path.startswith('/api/mobile/chat/threads')
    if actor.VaiTro != (1 if employee else 0):
        raise AuthError('FORBIDDEN', 403)
    g.current_user = actor


def route(path, name, method='GET'):
    """Đăng ký đường dẫn và phương thức HTTP cho controller hội thoại Mobile."""
    mobile_chat_bp.add_url_rule(path, endpoint=name + '_' + path,
                               view_func=getattr(controller, name), methods=[method])


route('/ai', 'ai_answer', 'POST')
route('/ai/messages', 'ai_history')
route('/messages', 'send', 'POST')
route('/unread', 'unread')
route('/read', 'read', 'POST')
route('/images', 'upload', 'POST')
route('/offers/<int:message_id>/cart', 'purchase', 'POST')
route('/threads', 'queue')
route('/threads/<int:thread_id>/messages', 'history')
route('/threads/<int:thread_id>/messages', 'send', 'POST')
route('/threads/<int:thread_id>/read', 'read', 'POST')
route('/threads/<int:thread_id>/claim', 'claim', 'POST')
route('/threads/<int:thread_id>/finish', 'finish', 'POST')
route('/threads/<int:thread_id>/images', 'upload', 'POST')


@mobile_chat_bp.get('/messages')
def history():
    """Lấy lịch sử tin nhắn trong phạm vi người dùng hoặc hội thoại được phép."""
    return controller.respond(lambda values: mobile_chat_service.history(g.current_user, **values), controller.ChatQuerySchema, query=True)


@mobile_chat_bp.get('/threads/unread')
def unread():
    """Lấy thông tin tin nhắn chưa đọc trong phạm vi được phép."""
    return controller.respond(lambda _: mobile_chat_service.unread(g.current_user))


class OfferCreateSchema(OfferCheckoutSchema):
    """Schema OfferCreateSchema: định nghĩa các trường và ràng buộc dữ liệu cho tư vấn với dược sĩ cho Mobile."""
    request_id = fields.UUID(required=True)


@mobile_chat_bp.post('/offers/<int:message_id>/quote')
def offer_quote(message_id):
    """Tính trước giá trị đơn từ đề xuất của dược sĩ."""
    def quote(values):
        """Tính giá trị dự kiến theo lựa chọn thuốc và quy tắc giá hiện hành."""
        return mobile_checkout_service.quote(g.current_user.MaNguoiDung, values, offer_id=message_id)
    # Quote's code is CHECKOUT_QUOTED, identical to the normal Mobile checkout.
    data = request.get_json(silent=True)
    if request.args or not request.is_json or not isinstance(data, dict) or set(data) - {'DoiDiem'} or type(data.get('DoiDiem', False)) is not bool:
        raise AuthError('INVALID_REQUEST', 400)
    return jsonify(quote(dict(DoiDiem=data.get('DoiDiem', False))))


@mobile_chat_bp.post('/offers/<int:message_id>/checkout')
def offer_checkout(message_id):
    """Tạo đơn từ các thuốc trong đề xuất tư vấn hợp lệ."""
    if request.args or not request.is_json or not isinstance(request.get_json(silent=True), dict):
        raise AuthError('INVALID_REQUEST', 400)
    try:
        data = OfferCreateSchema().load(request.get_json())
    except ValidationError:
        raise AuthError('INVALID_REQUEST', 400) from None
    return jsonify(code='ORDER_CREATED', order=mobile_checkout_service.create(g.current_user, data, offer_id=message_id)), 201


@mobile_chat_bp.errorhandler(AuthError)
def failure(error):
    """Chuẩn hóa lỗi thành phản hồi JSON cho API tương ứng."""
    return jsonify(code=error.code), error.status


@mobile_chat_bp.errorhandler(RequestEntityTooLarge)
def too_large(error):
    """Trả lỗi HTTP 413 khi yêu cầu vượt giới hạn kích thước."""
    return jsonify(code='IMAGE_TOO_LARGE' if request.path.endswith('/images') else 'INVALID_REQUEST'), 413


mobile_chat_bp.after_request(mobile_headers)
