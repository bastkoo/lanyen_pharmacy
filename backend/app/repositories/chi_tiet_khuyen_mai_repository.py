"""Đóng gói truy vấn và thao tác lưu trữ cho chi tiết thuốc khuyến mãi."""
from sqlalchemy import delete, func, select

from app.extensions import db
from app.models.chi_tiet_khuyen_mai import ChiTietKhuyenMai
from app.models.thuoc import Thuoc
from app.models.chuong_trinh_khuyen_mai import ChuongTrinhKhuyenMai


def scoped_query(promotion_id, product_id):
    """Tạo truy vấn chi tiết khuyến mãi trong phạm vi chương trình được chỉ định."""
    return select(ChiTietKhuyenMai).where(
        ChiTietKhuyenMai.MaChuongTrinh == promotion_id,
        ChiTietKhuyenMai.MaThuoc == product_id)


def find_by_id(promotion_id, product_id, for_update=False):
    """Tìm bản ghi theo mã, áp dụng khóa nếu tham số yêu cầu."""
    query = scoped_query(promotion_id, product_id)
    if for_update:
        query = query.with_for_update().execution_options(populate_existing=True)
    return db.session.execute(query).scalar_one_or_none()


def list_items(promotion_id, page, per_page):
    """Lấy danh sách thuốc trong chương trình khuyến mãi theo bộ lọc hoặc phân trang được cung cấp."""
    query = select(ChiTietKhuyenMai).where(ChiTietKhuyenMai.MaChuongTrinh == promotion_id)
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    items = db.session.execute(query.order_by(ChiTietKhuyenMai.MaThuoc)
                               .offset((page - 1) * per_page).limit(per_page)).scalars().all()
    return items, total


def public_products(promotion_id, page, per_page):
    """Truy vấn thuốc công khai thuộc chương trình khuyến mãi."""
    query = select(Thuoc, ChiTietKhuyenMai).join(ChiTietKhuyenMai,
        ChiTietKhuyenMai.MaThuoc == Thuoc.MaThuoc).where(
            ChiTietKhuyenMai.MaChuongTrinh == promotion_id)
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    records = db.session.execute(query.order_by(Thuoc.TenThuoc, Thuoc.MaThuoc)
        .offset((page - 1) * per_page).limit(per_page)).all()
    return records, total


def active_for_products(product_ids, today, for_update=False):
    """Truy vấn khuyến mãi còn hiệu lực cho các thuốc được chỉ định."""
    if not product_ids:
        return []
    query = (select(ChiTietKhuyenMai, ChuongTrinhKhuyenMai).join(
        ChuongTrinhKhuyenMai, ChuongTrinhKhuyenMai.MaChuongTrinh == ChiTietKhuyenMai.MaChuongTrinh).where(
        ChiTietKhuyenMai.MaThuoc.in_(product_ids), ChiTietKhuyenMai.SoLuong > 0,
        ChuongTrinhKhuyenMai.NgayBatDau <= today, ChuongTrinhKhuyenMai.NgayKetThuc >= today)
        .order_by(ChuongTrinhKhuyenMai.NgayBatDau, ChuongTrinhKhuyenMai.MaChuongTrinh,
                  ChiTietKhuyenMai.MaThuoc))
    if for_update:
        query = query.with_for_update(of=ChiTietKhuyenMai).execution_options(populate_existing=True)
    return db.session.execute(query).all()


def create(promotion_id, data):
    """Tạo dữ liệu chi tiết thuốc khuyến mãi. Thao tác qua phiên SQLAlchemy hiện tại."""
    item = ChiTietKhuyenMai(MaChuongTrinh=promotion_id, **data)
    db.session.add(item)
    db.session.flush()
    return item


def update(item, data):
    """Cập nhật dữ liệu chi tiết thuốc khuyến mãi. Thao tác qua phiên SQLAlchemy hiện tại."""
    for key in ('LoaiGiamGia', 'GiaTriGiam', 'SoLuong'):
        if key in data:
            setattr(item, key, data[key])
    db.session.flush()
    return item


def remove(promotion_id, product_id):
    # Only the composite-key detail row; no parent/medicine/price cascade.
    """Xóa bản ghi chi tiết thuốc khuyến mãi. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.execute(delete(ChiTietKhuyenMai).where(
        ChiTietKhuyenMai.MaChuongTrinh == promotion_id,
        ChiTietKhuyenMai.MaThuoc == product_id))
