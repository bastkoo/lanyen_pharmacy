"""Tiếp nhận dữ liệu HTTP, gọi service và định dạng phản hồi cho tư vấn với dược sĩ."""
from flask import g, request, jsonify
from marshmallow import ValidationError

from app.schemas.chat_schema import ChatQuerySchema, ChatQueueSchema, ChatSendSchema, ChatReadSchema
from app.services import chat_service as service
from app.services.auth_service import AuthError
from app.utils.image_validator import ImageError
from app.schemas.order_schema import OfferCheckoutSchema
from app.services import order_service
from app.schemas.chat_schema import AiChatSchema
from app.services import ai_chat_service
from app.services.product_service import ProductError


def respond(callback, schema=None, query=False):
    """Đóng gói kết quả xử lý tin nhắn thành phản hồi HTTP."""
    try:
        if query:
            if any(len(values) != 1 for _, values in request.args.lists()):
                raise ValidationError('Duplicate parameter.')
            values = schema().load(request.args.to_dict())
        elif schema:
            if request.args or not request.is_json or not isinstance(request.get_json(silent=True), dict):
                raise ValidationError('Object required.')
            values = schema().load(request.get_json())
        else:
            if request.args or (request.get_data() and request.get_json(silent=True) != {}):
                raise ValidationError('Empty request required.')
            values = {}
        return jsonify(code='CHAT_OK', **(callback(values) or {}))
    except ValidationError:
        return jsonify(code='INVALID_REQUEST'), 400
    except (AuthError, ImageError, ProductError) as error:
        return jsonify(code=error.code), error.status


def ai_answer():
    """Tiếp nhận câu hỏi và trả lời bằng trợ lý AI."""
    return respond(lambda values: ai_chat_service.answer(g.current_user, **values), AiChatSchema)


def ai_history():
    """Trả lịch sử hội thoại AI của người dùng."""
    return respond(lambda values: ai_chat_service.history(g.current_user, **values), ChatQuerySchema, query=True)


def history(thread_id=None):
    """Lấy lịch sử tin nhắn trong phạm vi người dùng hoặc hội thoại được phép."""
    return respond(lambda values: service.history(g.current_user, thread_id, **values), ChatQuerySchema, query=True)


def queue():
    """Lấy danh sách hội thoại đang chờ hoặc do dược sĩ phụ trách."""
    return respond(lambda values: service.queue(g.current_user, **values), ChatQueueSchema, query=True)


def pending_count():
    """Đếm các mục đang chờ nhân viên tiếp nhận hoặc xử lý."""
    return respond(lambda _: service.pending_count())


def unread():
    """Lấy thông tin tin nhắn chưa đọc trong phạm vi được phép."""
    return respond(lambda _: service.unread(g.current_user))


def send(thread_id=None):
    """Kiểm tra và lưu tin nhắn trong hội thoại được phép truy cập."""
    return respond(lambda values: dict(message=service.send(g.current_user, values, thread_id)), ChatSendSchema)


def read(thread_id=None):
    """Tiếp nhận yêu cầu đánh dấu tin nhắn đã đọc theo schema và quyền người dùng."""
    return respond(lambda values: service.read(g.current_user, thread_id=thread_id, **values), ChatReadSchema)


def claim(thread_id):
    """Gán hội thoại chờ tư vấn cho dược sĩ đang tiếp nhận."""
    return respond(lambda _: dict(thread=service.claim(g.current_user, thread_id)))


def finish(thread_id):
    """Kết thúc hội thoại dược sĩ theo quyền và trạng thái hiện tại."""
    return respond(lambda _: dict(thread=service.claim(g.current_user, thread_id, finish=True)))


def purchase(message_id):
    """Xử lý yêu cầu mua thuốc từ nội dung tư vấn."""
    return respond(lambda _: service.purchase(g.current_user, message_id))


def offer_quote(message_id):
    """Tính trước giá trị đơn từ đề xuất của dược sĩ."""
    if request.args:
        return jsonify(code='INVALID_REQUEST'), 400
    try:
        return jsonify(service.quote_offer(g.current_user, message_id))
    except AuthError as error:
        return jsonify(code=error.code), error.status


def offer_checkout(message_id):
    """Tạo đơn từ các thuốc trong đề xuất tư vấn hợp lệ."""
    try:
        if request.args or not request.is_json or not isinstance(request.get_json(silent=True), dict):
            raise ValidationError('Object required.')
        data = OfferCheckoutSchema().load(request.get_json())
        return jsonify(code='ORDER_CREATED', order=order_service.create(g.current_user, data, offer_id=message_id)), 201
    except ValidationError:
        return jsonify(code='INVALID_REQUEST'), 400
    except AuthError as error:
        return jsonify(code=error.code), error.status


def upload(thread_id=None):
    """Tiếp nhận tệp ảnh và chuyển sang quy trình kiểm tra, tải lên."""
    try:
        if request.args or request.mimetype != 'multipart/form-data' or request.form or set(request.files) != {'image'} or len(request.files.getlist('image')) != 1:
            raise ImageError('IMAGE_REQUIRED', 400)
        return jsonify(code='CHAT_OK', data=service.upload(g.current_user, request.files['image'], thread_id))
    except (AuthError, ImageError) as error:
        return jsonify(code=error.code), error.status
