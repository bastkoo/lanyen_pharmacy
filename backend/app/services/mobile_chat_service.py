from app.extensions import db
from app.repositories import mobile_chat_repository as repository
from app.services import chat_service
from app.services.cart_service import operation


@operation
def history(actor, before=None):
    value = chat_service.history(actor, before=before)
    thread = repository.latest_customer_thread(actor.MaNguoiDung)
    value['thread'] = chat_service.summary(thread) if thread else None
    db.session.rollback()
    return value


@operation
def unread(actor):
    count = repository.employee_unread(actor.MaNguoiDung)
    db.session.rollback()
    return dict(count=count)
