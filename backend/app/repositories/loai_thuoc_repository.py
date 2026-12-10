"""Đóng gói truy vấn và thao tác lưu trữ cho danh mục thuốc."""
from sqlalchemy import delete, func, select, text

from app.extensions import db
from app.models.loai_thuoc import LoaiThuoc
from app.models.thuoc import Thuoc


def lock_writes():
    # No unique constraint exists. Serialize category writes until commit/rollback.
    # This lock also conflicts with direct INSERT/UPDATE/DELETE on this table.
    """Lấy khóa dùng để tuần tự hóa thao tác ghi danh mục."""
    db.session.execute(text('LOCK TABLE "LoaiThuoc" IN SHARE ROW EXCLUSIVE MODE'))


def find_by_id(category_id):
    """Tìm bản ghi theo mã, áp dụng khóa nếu tham số yêu cầu."""
    return db.session.get(LoaiThuoc, category_id)


def find_duplicate(name, exclude_id=None):
    """Tìm danh mục có tên trùng để kiểm tra trước khi lưu."""
    normalized = func.lower(func.trim(func.regexp_replace(
        LoaiThuoc.TenLoaiThuoc, r'\s+', ' ', 'g')))
    query = select(LoaiThuoc.MaLoaiThuoc).where(normalized == func.lower(name))
    if exclude_id is not None:
        query = query.where(LoaiThuoc.MaLoaiThuoc != exclude_id)
    return db.session.execute(query.limit(1)).scalar_one_or_none() is not None


def list_categories(search, page, per_page):
    """Lấy danh sách danh mục thuốc theo bộ lọc hoặc phân trang được cung cấp."""
    query = select(LoaiThuoc)
    if search:
        query = query.where(LoaiThuoc.TenLoaiThuoc.icontains(search, autoescape=True))
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    items = db.session.execute(query.order_by(LoaiThuoc.MaLoaiThuoc)
                               .offset((page - 1) * per_page).limit(per_page)).scalars().all()
    return items, total


def create(name):
    """Tạo dữ liệu danh mục thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    category = LoaiThuoc(TenLoaiThuoc=name)
    db.session.add(category)
    db.session.flush()
    return category


def update(category, name):
    """Cập nhật dữ liệu danh mục thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    category.TenLoaiThuoc = name
    db.session.flush()
    return category


def has_medicines(category_id):
    """Kiểm tra danh mục đang được thuốc tham chiếu trước khi xóa."""
    return db.session.execute(select(Thuoc.MaThuoc).where(
        Thuoc.MaLoaiThuoc == category_id).limit(1)).scalar_one_or_none() is not None


def remove(category_id):
    # Explicit parent-only DELETE: never invoke ORM cascades.
    """Xóa bản ghi danh mục thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.execute(delete(LoaiThuoc).where(LoaiThuoc.MaLoaiThuoc == category_id))


def commit():
    """Xác nhận các thay đổi đang chờ trong phiên cơ sở dữ liệu."""
    db.session.commit()


def rollback():
    """Hủy các thay đổi chưa xác nhận của phiên cơ sở dữ liệu."""
    db.session.rollback()
