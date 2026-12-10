"""Đóng gói truy vấn và thao tác lưu trữ cho tồn kho và hạn sử dụng."""
from sqlalchemy import case, func, select

from app.extensions import db
from app.models.lo_thuoc import LoThuoc
from app.models.thuoc import Thuoc


def usable_totals(product_ids, today):
    """Truy vấn tổng tồn của các lô thuốc còn đủ điều kiện sử dụng."""
    if not product_ids:
        return {}
    rows = db.session.execute(select(LoThuoc.MaThuoc, func.sum(LoThuoc.SoLuongTon)).where(
        LoThuoc.MaThuoc.in_(product_ids), LoThuoc.SoLuongTon > 0,
        LoThuoc.HanSuDung >= today).group_by(LoThuoc.MaThuoc)).all()
    return dict(rows)


def product_images(product_ids):
    """Lấy hình ảnh theo danh sách mã thuốc."""
    if not product_ids:
        return {}
    return dict(db.session.execute(select(Thuoc.MaThuoc, Thuoc.HinhAnh)
                .where(Thuoc.MaThuoc.in_(product_ids))).all())


def promotion_facts(product_ids, today):
    """Tổng hợp tồn kho và hạn dùng của thuốc cho màn hình khuyến mãi."""
    if not product_ids:
        return {}
    valid = (LoThuoc.HanSuDung >= today) & (LoThuoc.SoLuongTon > 0)
    rows = db.session.execute(select(Thuoc.MaThuoc, Thuoc.TenThuoc, Thuoc.HinhAnh,
        func.coalesce(func.sum(LoThuoc.SoLuongTon), 0).label('TongSoLuongTon'),
        func.coalesce(func.sum(case((valid, LoThuoc.SoLuongTon), else_=0)), 0).label('TonConHan'),
        func.min(case((valid, LoThuoc.HanSuDung), else_=None)).label('HanGanNhat'))
        .outerjoin(LoThuoc, Thuoc.MaThuoc == LoThuoc.MaThuoc)
        .where(Thuoc.MaThuoc.in_(product_ids))
        .group_by(Thuoc.MaThuoc, Thuoc.TenThuoc, Thuoc.HinhAnh)).mappings().all()
    return {row['MaThuoc']: dict(row, HanGanNhat=row['HanGanNhat'].isoformat() if row['HanGanNhat'] else None) for row in rows}


def lock_usable_batches_fifo(product_ids, today):
    """Khóa các lô còn sử dụng được theo thứ tự xuất kho FIFO."""
    if not product_ids:
        return []
    # MaLo is the existing insertion sequence; NgaySanXuat is not an entry date.
    # Stable lock order across products prevents competing orders overselling.
    return db.session.execute(select(LoThuoc).where(
        LoThuoc.MaThuoc.in_(sorted(product_ids)), LoThuoc.SoLuongTon > 0,
        LoThuoc.HanSuDung >= today).order_by(LoThuoc.MaThuoc, LoThuoc.MaLo)
        .with_for_update().execution_options(populate_existing=True)).scalars().all()


def paginate(query, page, per_page, mappings=True):
    """Áp dụng phân trang cho truy vấn tồn kho theo điều kiện nhận được."""
    total = db.session.execute(select(func.count()).select_from(query.order_by(None).subquery())).scalar_one()
    result = db.session.execute(query.offset((page - 1) * per_page).limit(per_page))
    items = result.mappings().all() if mappings else result.scalars().all()
    return items, total


def summary(page, per_page, low_stock=False):
    # Aggregate before joining: prices/units must never multiply inventory rows.
    """Tổng hợp dữ liệu tóm tắt phục vụ màn hình tương ứng."""
    totals = select(LoThuoc.MaThuoc, func.sum(LoThuoc.SoLuongTon).label('total')) \
        .group_by(LoThuoc.MaThuoc).subquery()
    total = func.coalesce(totals.c.total, 0)
    warning = total <= Thuoc.NguongTonKho
    query = select(Thuoc.MaThuoc, Thuoc.TenThuoc, Thuoc.MaVach, total.label('TongSoLuongTon'),
                   Thuoc.NguongTonKho, warning.label('TonKhoThap')) \
        .outerjoin(totals, totals.c.MaThuoc == Thuoc.MaThuoc).order_by(Thuoc.MaThuoc)
    if low_stock:
        query = query.where(warning)
    return paginate(query, page, per_page)


def expiring(today, until, status, page, per_page):
    """Lấy các lô thuốc sắp hết hạn theo điều kiện truy vấn."""
    query = select(*LoThuoc.__table__.columns, Thuoc.TenThuoc, Thuoc.MaVach) \
        .join(Thuoc, Thuoc.MaThuoc == LoThuoc.MaThuoc).where(LoThuoc.SoLuongTon > 0)
    if status == 'expired':
        query = query.where(LoThuoc.HanSuDung < today)
    else:
        query = query.where(LoThuoc.HanSuDung >= today, LoThuoc.HanSuDung <= until)
    query = query.order_by(LoThuoc.HanSuDung, LoThuoc.MaLo)
    return paginate(query, page, per_page)
