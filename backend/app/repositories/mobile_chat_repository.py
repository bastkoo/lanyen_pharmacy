"""Đóng gói truy vấn và thao tác lưu trữ cho tư vấn với dược sĩ cho Mobile."""
from sqlalchemy import select, func, or_

from app.extensions import db
from app.models.tin_nhan import TinNhan
from app.models.noi_dung_tin_nhan import NoiDungTinNhan as Message


def latest_customer_thread(user_id):
    """Tìm hội thoại dược sĩ gần nhất của khách hàng."""
    return db.session.execute(select(TinNhan).where(TinNhan.NguoiGui == user_id,
        TinNhan.LoaiHoiThoai == 'DUOC_SI').order_by(TinNhan.MaTinNhan.desc()).limit(1)).scalar_one_or_none()


def employee_unread(actor_id):
    """Đếm tin nhắn chưa đọc trong phạm vi hội thoại của nhân viên."""
    return db.session.execute(select(func.count()).select_from(Message).join(TinNhan,
        TinNhan.MaTinNhan == Message.MaTinNhan).where(
        TinNhan.LoaiHoiThoai == 'DUOC_SI', Message.NguoiGui == TinNhan.NguoiGui, Message.DaDoc.is_(False),
        or_((TinNhan.TrangThai == 0) & TinNhan.MaNhanVien.is_(None),
            (TinNhan.TrangThai == 1) & (TinNhan.MaNhanVien == actor_id)))).scalar_one()
