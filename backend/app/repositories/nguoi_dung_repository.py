"""Đóng gói truy vấn và thao tác lưu trữ cho người dùng."""
from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert

from app.extensions import db
from app.models.nguoi_dung import NguoiDung


def find_by_phone(phone):
    """Tìm tài khoản theo số điện thoại đã chuẩn hóa."""
    return db.session.execute(select(NguoiDung).where(NguoiDung.SDT == phone)).scalar_one_or_none()


def find_by_id(user_id):
    """Tìm bản ghi theo mã, áp dụng khóa nếu tham số yêu cầu."""
    return db.session.get(NguoiDung, user_id)


def lock_by_id(user_id):
    """Lấy và khóa người dùng theo mã trong giao dịch hiện tại."""
    return db.session.execute(select(NguoiDung).where(NguoiDung.MaNguoiDung == user_id)
                              .with_for_update().execution_options(populate_existing=True)).scalar_one_or_none()


def update_profile(user, name, avatar):
    """Kiểm tra và cập nhật thông tin hồ sơ người dùng."""
    user.HoTen = name
    user.AnhDaiDien = avatar


def create_customer(phone, name, *, commit=True):
    # PostgreSQL waits for a concurrent insert then ignores only the SDT conflict.
    # Other constraint failures propagate to the service and roll back.
    """Tạo bản ghi khách hàng với thông tin đã được kiểm tra."""
    statement = insert(NguoiDung).values(
        SDT=phone, HoTen=name, VaiTro=0, TrangThai=False
    ).on_conflict_do_nothing(index_elements=[NguoiDung.SDT])
    db.session.execute(statement)
    user = find_by_phone(phone)
    if commit:
        db.session.commit()
    return user
