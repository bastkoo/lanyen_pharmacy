"""Đóng gói truy vấn và thao tác lưu trữ cho chương trình khuyến mãi."""
from sqlalchemy import case, delete, func, select

from app.extensions import db
from app.models.chuong_trinh_khuyen_mai import ChuongTrinhKhuyenMai
from app.models.chi_tiet_khuyen_mai import ChiTietKhuyenMai


def find_by_id(promotion_id, for_update=False):
    """Tìm bản ghi theo mã, áp dụng khóa nếu tham số yêu cầu."""
    query = select(ChuongTrinhKhuyenMai).where(
        ChuongTrinhKhuyenMai.MaChuongTrinh == promotion_id)
    if for_update:
        query = query.with_for_update()
    return db.session.execute(query).scalar_one_or_none()


def list_promotions(page, per_page, today=None):
    """Lấy danh sách chương trình khuyến mãi theo bộ lọc."""
    query = select(ChuongTrinhKhuyenMai)
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    order = (ChuongTrinhKhuyenMai.MaChuongTrinh,)
    if today is not None:
        # Mobile: chưa kết thúc xếp chung theo khoảng cách ngày bắt đầu đến hôm nay.
        ended = ChuongTrinhKhuyenMai.NgayKetThuc < today
        order = (
            case((ended, 1), else_=0),
            case((ended, None), else_=func.abs(ChuongTrinhKhuyenMai.NgayBatDau - today)),
            case((ended, ChuongTrinhKhuyenMai.NgayKetThuc), else_=None).desc(),
            ChuongTrinhKhuyenMai.NgayBatDau.desc(),
            ChuongTrinhKhuyenMai.MaChuongTrinh.desc(),
        )
    items = db.session.execute(query.order_by(*order)
                               .offset((page - 1) * per_page).limit(per_page)).scalars().all()
    return items, total


def list_public(today, page, per_page):
    """Truy vấn các chương trình khuyến mãi công khai theo bộ lọc."""
    query = select(ChuongTrinhKhuyenMai).where(ChuongTrinhKhuyenMai.NgayKetThuc >= today)
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    records = db.session.execute(query.order_by(ChuongTrinhKhuyenMai.NgayBatDau,
        ChuongTrinhKhuyenMai.NgayKetThuc, ChuongTrinhKhuyenMai.MaChuongTrinh)
        .offset((page - 1) * per_page).limit(per_page)).scalars().all()
    return records, total


def create(data):
    """Tạo dữ liệu chương trình khuyến mãi. Thao tác qua phiên SQLAlchemy hiện tại."""
    promotion = ChuongTrinhKhuyenMai(**data)
    db.session.add(promotion)
    db.session.flush()
    return promotion


def update(promotion, data):
    """Cập nhật dữ liệu chương trình khuyến mãi. Thao tác qua phiên SQLAlchemy hiện tại."""
    for key in ('TenChuongTrinh', 'NgayBatDau', 'NgayKetThuc'):
        setattr(promotion, key, data[key])
    db.session.flush()
    return promotion


def has_details(promotion_id):
    """Kiểm tra chương trình còn chứa thuốc khuyến mãi hay không."""
    return db.session.execute(select(select(ChiTietKhuyenMai.MaChuongTrinh).where(
        ChiTietKhuyenMai.MaChuongTrinh == promotion_id).exists())).scalar_one()


def remove(promotion_id):
    # Parent-only DELETE; never cascade to promotion details or medicines.
    """Xóa bản ghi chương trình khuyến mãi. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.execute(delete(ChuongTrinhKhuyenMai).where(
        ChuongTrinhKhuyenMai.MaChuongTrinh == promotion_id))


def commit():
    """Xác nhận các thay đổi đang chờ trong phiên cơ sở dữ liệu."""
    db.session.commit()


def rollback():
    """Hủy các thay đổi chưa xác nhận của phiên cơ sở dữ liệu."""
    db.session.rollback()
