"""Truy vấn đơn hàng cho Mobile, dùng các điều kiện lọc của nghiệp vụ nhân viên hiện có.

Read-only Mobile queries; the Web employee ordering remains unchanged."""
from sqlalchemy import select, func, cast, String, or_

from app.extensions import db
from app.models.don_hang import DonHang
from app.models.nguoi_dung import NguoiDung


def list_orders(states, page, per_page, search=''):
    """Lấy danh sách đơn hàng theo bộ lọc và phạm vi truy cập."""
    query = select(DonHang, NguoiDung).join(
        NguoiDung, NguoiDung.MaNguoiDung == DonHang.MaNguoiMua).where(
        DonHang.TrangThaiDonHang.in_(states))
    search = ' '.join(search.strip().split())
    if search:
        # Literal contains: %, _ and other characters are never SQL wildcards.
        predicates = [NguoiDung.HoTen.icontains(search, autoescape=True)]
        number = search.lstrip('#').replace(' ', '').replace('-', '')
        if number.lstrip('+').isdigit():
            predicates.append(cast(DonHang.MaDonHang, String).contains(number, autoescape=True))
            predicates.append(NguoiDung.SDT.contains(number, autoescape=True))
            if number.startswith('0'):
                predicates.append(NguoiDung.SDT.contains('+84' + number[1:], autoescape=True))
            elif number.startswith('+84'):
                predicates.append(NguoiDung.SDT.contains('0' + number[3:], autoescape=True))
        query = query.where(or_(*predicates))
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    rows = db.session.execute(query.order_by(DonHang.NgayDat.desc(), DonHang.MaDonHang.desc())
        .offset((page - 1) * per_page).limit(per_page)).all()
    return rows, total
