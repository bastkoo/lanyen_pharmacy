"""Thực hiện nghiệp vụ và phối hợp các thành phần liên quan cho tư vấn với dược sĩ cho Mobile."""
from app.extensions import db
from app.repositories import mobile_chat_repository as repository
from app.services import chat_service
from app.services.cart_service import operation


@operation
def history(actor, before=None):
    """Lấy lịch sử tin nhắn trong phạm vi người dùng hoặc hội thoại được phép."""
    value = chat_service.history(actor, before=before)
    thread = repository.latest_customer_thread(actor.MaNguoiDung)
    value['thread'] = chat_service.summary(thread) if thread else None
    db.session.rollback()
    return value


@operation
def unread(actor):
    """Lấy thông tin tin nhắn chưa đọc trong phạm vi được phép."""
    count = repository.employee_unread(actor.MaNguoiDung)
    db.session.rollback()
    return dict(count=count)
