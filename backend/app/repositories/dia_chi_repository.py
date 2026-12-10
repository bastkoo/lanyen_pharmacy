"""Đóng gói truy vấn và thao tác lưu trữ cho địa chỉ người dùng."""
from sqlalchemy import select

from app.extensions import db
from app.models.dia_chi import DiaChi


def list_owned(user_id):
    """Lấy các bản ghi thuộc người dùng theo điều kiện truy vấn."""
    return db.session.execute(select(DiaChi).where(DiaChi.MaNguoiDung == user_id)
                              .order_by(DiaChi.MaDiaChi).execution_options(populate_existing=True)).scalars().all()


def create(user_id, data, primary):
    """Tạo dữ liệu địa chỉ người dùng. Thao tác qua phiên SQLAlchemy hiện tại."""
    item = DiaChi(MaNguoiDung=user_id, DiaChiGiao=primary, **data)
    db.session.add(item)
    return item


def update(item, data):
    """Cập nhật dữ liệu địa chỉ người dùng. Thao tác qua phiên SQLAlchemy hiện tại."""
    for key in ('TinhThanh', 'PhuongXa', 'DiaChiCuThe'):
        setattr(item, key, data[key])


def remove(item):
    """Xóa bản ghi địa chỉ người dùng. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.delete(item)
