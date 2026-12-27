"""Đóng gói truy vấn và thao tác lưu trữ cho thuốc."""
from sqlalchemy import case, delete, func, or_, select

from app.extensions import db
from app.models.thuoc import Thuoc
from app.models.loai_thuoc import LoaiThuoc
from app.models.chi_tiet_don_hang import ChiTietDonHang
from app.models.chi_tiet_khuyen_mai import ChiTietKhuyenMai
from app.models.don_vi_gia_thuoc import DonViGiaThuoc
from app.models.gio_thuoc import GioThuoc
from app.models.lo_thuoc import LoThuoc


SORT_COLUMNS = {name: getattr(Thuoc, name) for name in (
    'MaThuoc', 'TenThuoc', 'MaDuoc', 'MaVach', 'SoDangKy', 'MaLoaiThuoc', 'NguongTonKho', 'PhanLoai')}
REFERENCE_MODELS = (ChiTietDonHang, ChiTietKhuyenMai, DonViGiaThuoc, GioThuoc, LoThuoc)


def find_by_id(product_id, for_update=False):
    """Tìm bản ghi theo mã, áp dụng khóa nếu tham số yêu cầu."""
    query = select(Thuoc).where(Thuoc.MaThuoc == product_id)
    if for_update:
        query = query.with_for_update().execution_options(populate_existing=True)
    return db.session.execute(query).scalar_one_or_none()


def search_ai_context(terms, today):
    """Tìm thuốc làm ngữ cảnh AI, chỉ chọn thuốc có lô còn hạn đủ tồn cho một đơn vị bán."""
    if not terms:
        return []
    names = [Thuoc.TenThuoc.icontains(term, autoescape=True) for term in terms]
    descriptions = [Thuoc.MoTa.icontains(term, autoescape=True) for term in terms]
    score = sum(case((match, 4), else_=0) for match in names)
    score += sum(case((match, 1), else_=0) for match in descriptions)
    stock = select(func.coalesce(func.sum(LoThuoc.SoLuongTon), 0)).where(
        LoThuoc.MaThuoc == Thuoc.MaThuoc, LoThuoc.SoLuongTon > 0,
        LoThuoc.HanSuDung >= today).correlate(Thuoc).scalar_subquery()
    available = select(DonViGiaThuoc.MaDonGia).where(DonViGiaThuoc.MaThuoc == Thuoc.MaThuoc,
        DonViGiaThuoc.SoLuongQuyDoi > 0, DonViGiaThuoc.GiaBan >= 0,
        DonViGiaThuoc.SoLuongQuyDoi <= stock).correlate(Thuoc).exists()
    query = select(Thuoc).where(Thuoc.NgungSuDung.is_(False), or_(*names, *descriptions),
                                available).order_by(score.desc(), Thuoc.MaThuoc).limit(8)
    return db.session.execute(query).scalars().all()


def list_products(search='', category_id=None, phan_loai=None, page=1, per_page=20,
                  sort_by='MaThuoc', sort_order='asc', ke_don=None, extended_search=False, active_only=False):
    """Lấy danh sách thuốc theo bộ lọc hoặc phân trang được cung cấp."""
    query = select(Thuoc)
    if active_only:
        query = query.where(Thuoc.NgungSuDung.is_(False))
    if search:
        columns = [Thuoc.TenThuoc, Thuoc.MaDuoc, Thuoc.MaVach, Thuoc.SoDangKy]
        if extended_search:
            columns.extend([Thuoc.MoTa, Thuoc.QuyCachDongGoi, Thuoc.DangBaoChe,
                            Thuoc.NhaSanXuat, Thuoc.NuocSanXuat])
        matches = [column.icontains(search, autoescape=True) for column in columns]
        if extended_search:
            # EXISTS tránh nhân bản sản phẩm và giữ chính xác count/phân trang.
            matches.append(select(LoaiThuoc.MaLoaiThuoc).where(
                LoaiThuoc.MaLoaiThuoc == Thuoc.MaLoaiThuoc,
                LoaiThuoc.TenLoaiThuoc.icontains(search, autoescape=True)
            ).correlate(Thuoc).exists())
        query = query.where(or_(*matches))
    if category_id is not None:
        query = query.where(Thuoc.MaLoaiThuoc == category_id)
    if phan_loai is not None:
        query = query.where(Thuoc.PhanLoai == phan_loai)
    if ke_don is not None:
        query = query.where(Thuoc.KeDon == ke_don)
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    column = SORT_COLUMNS[sort_by]
    ordering = column.desc() if sort_order == 'desc' else column.asc()
    query = query.order_by(ordering, Thuoc.MaThuoc.asc()).offset((page - 1) * per_page).limit(per_page)
    return db.session.execute(query).scalars().all(), total


def create(data):
    """Tạo dữ liệu thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    product = Thuoc(**data)
    db.session.add(product)
    db.session.flush()
    return product


def update(product, data):
    """Cập nhật dữ liệu thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    for key, value in data.items():
        setattr(product, key, value)
    db.session.flush()
    return product


def has_references(product_id):
    """Kiểm tra bản ghi có được dữ liệu khác tham chiếu trước khi xóa."""
    return db.session.execute(select(or_(*(
        select(model.MaThuoc).where(model.MaThuoc == product_id).exists()
        for model in REFERENCE_MODELS)))).scalar_one()


def remove(product_id):
    # Delete only the parent row; rely on existing FK restrictions, never cascade.
    """Xóa bản ghi thuốc. Thao tác qua phiên SQLAlchemy hiện tại."""
    db.session.execute(delete(Thuoc).where(Thuoc.MaThuoc == product_id))


def commit():
    """Xác nhận các thay đổi đang chờ trong phiên cơ sở dữ liệu."""
    db.session.commit()


def rollback():
    """Hủy các thay đổi chưa xác nhận của phiên cơ sở dữ liệu."""
    db.session.rollback()
