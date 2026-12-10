"""Đóng gói truy vấn và thao tác lưu trữ cho giỏ thuốc."""
from sqlalchemy import select

from app.extensions import db
from app.models.gio_thuoc import GioThuoc
from app.models.nguoi_dung import NguoiDung
from app.models.thuoc import Thuoc
from app.models.don_vi_gia_thuoc import DonViGiaThuoc


def lock_user(user_id):
    # Serialize cart mutations even when no cart row exists yet.
    """Khóa người dùng để tránh cập nhật giỏ đồng thời."""
    return db.session.execute(select(NguoiDung).where(
        NguoiDung.MaNguoiDung == user_id).with_for_update()).scalar_one_or_none()


def list_items(user_id):
    """Lấy danh sách thuốc trong chương trình khuyến mãi theo bộ lọc hoặc phân trang được cung cấp."""
    return db.session.execute(select(GioThuoc).where(
        GioThuoc.MaNguoiDung == user_id).order_by(GioThuoc.MaGio)).scalars().all()


def catalog_details(pairs):
    """Truy vấn thông tin thuốc và đơn vị bán của các dòng giỏ."""
    if not pairs:
        return {}
    unit_ids = [pair[1] for pair in pairs]
    rows = db.session.execute(select(Thuoc, DonViGiaThuoc).join(
        DonViGiaThuoc, Thuoc.MaThuoc == DonViGiaThuoc.MaThuoc).where(
            DonViGiaThuoc.MaDonGia.in_(unit_ids))).all()
    return {(product.MaThuoc, unit.MaDonGia): (product, unit) for product, unit in rows}


def create(user_id, product_id, unit_id, quantity):
    """Tạo dữ liệu giỏ thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    item = GioThuoc(MaNguoiDung=user_id, MaThuoc=product_id,
                    MaDonGia=unit_id, SoLuong=quantity)
    db.session.add(item)
    return item


def remove(item):
    """Xóa bản ghi giỏ thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.delete(item)
