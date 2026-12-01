"""Read-only Mobile queries; the Web employee ordering remains unchanged."""
from sqlalchemy import select, func

from app.extensions import db
from app.models.don_hang import DonHang
from app.models.nguoi_dung import NguoiDung


def list_orders(states, page, per_page):
    query = select(DonHang, NguoiDung).join(
        NguoiDung, NguoiDung.MaNguoiDung == DonHang.MaNguoiMua).where(
        DonHang.TrangThaiDonHang.in_(states))
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    rows = db.session.execute(query.order_by(DonHang.NgayDat.desc(), DonHang.MaDonHang.desc())
        .offset((page - 1) * per_page).limit(per_page)).all()
    return rows, total
