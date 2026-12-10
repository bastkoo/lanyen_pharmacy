"""Đóng gói truy vấn và thao tác lưu trữ cho đơn vị tính và giá bán thuốc."""
from sqlalchemy import delete, func, or_, select

from app.extensions import db
from app.models.don_vi_gia_thuoc import DonViGiaThuoc
from app.models.gio_thuoc import GioThuoc
from app.models.chi_tiet_don_hang import ChiTietDonHang


REFERENCE_MODELS = (GioThuoc, ChiTietDonHang)


def public_units(product_ids):
    """Truy vấn các đơn vị bán được phép hiển thị công khai."""
    if not product_ids:
        return []
    return db.session.execute(select(DonViGiaThuoc).where(
        DonViGiaThuoc.MaThuoc.in_(product_ids)).order_by(
            DonViGiaThuoc.GiaBan.desc(), DonViGiaThuoc.MaDonGia)).scalars().all()


def find_by_id(product_id, unit_id, for_update=False):
    """Tìm bản ghi theo mã, áp dụng khóa nếu tham số yêu cầu."""
    query = select(DonViGiaThuoc).where(
        DonViGiaThuoc.MaThuoc == product_id, DonViGiaThuoc.MaDonGia == unit_id)
    if for_update:
        query = query.with_for_update().execution_options(populate_existing=True)
    return db.session.execute(query).scalar_one_or_none()


def list_units(product_id, page, per_page):
    """Lấy danh sách đơn vị tính và giá bán theo bộ lọc hoặc phân trang được cung cấp."""
    query = select(DonViGiaThuoc).where(DonViGiaThuoc.MaThuoc == product_id)
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    items = db.session.execute(query.order_by(DonViGiaThuoc.MaDonGia)
                               .offset((page - 1) * per_page).limit(per_page)).scalars().all()
    return items, total


def create(product_id, data):
    """Tạo dữ liệu đơn vị tính và giá bán thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    unit = DonViGiaThuoc(MaThuoc=product_id, **data)
    db.session.add(unit)
    db.session.flush()
    return unit


def update(unit, data):
    """Cập nhật dữ liệu đơn vị tính và giá bán thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    for key, value in data.items():
        setattr(unit, key, value)
    db.session.flush()
    return unit


def has_references(unit_id):
    """Kiểm tra bản ghi có được dữ liệu khác tham chiếu trước khi xóa."""
    return db.session.execute(select(or_(*(
        select(model.MaDonGia).where(model.MaDonGia == unit_id).exists()
        for model in REFERENCE_MODELS)))).scalar_one()


def remove(product_id, unit_id):
    # Parent-only DELETE, scoped to the product; never cascade related records.
    """Xóa bản ghi đơn vị tính và giá bán thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.execute(delete(DonViGiaThuoc).where(
        DonViGiaThuoc.MaThuoc == product_id, DonViGiaThuoc.MaDonGia == unit_id))


def commit():
    """Xác nhận các thay đổi đang chờ trong phiên cơ sở dữ liệu."""
    db.session.commit()


def rollback():
    """Hủy các thay đổi chưa xác nhận của phiên cơ sở dữ liệu."""
    db.session.rollback()
