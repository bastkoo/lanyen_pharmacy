"""Thực hiện nghiệp vụ và phối hợp các thành phần liên quan cho tích lũy và đổi xu."""
from sqlalchemy.exc import SQLAlchemyError

from app.extensions import db
from app.repositories import diem_thuong_repository as points
from app.services.auth_service import AuthError


POINT_VALUE_VND = 10
EARNING_SPEND_VND = 1000


def earned_points(total):
    """Tính số xu được tích lũy từ giá trị thanh toán hợp lệ."""
    return total // EARNING_SPEND_VND


def redemption(total, balance):
    """Kiểm tra và tính giá trị quy đổi xu cho đơn hàng."""
    quantity = min(max(0, balance), total // POINT_VALUE_VND)
    return quantity, quantity * POINT_VALUE_VND


def list_points(user_id, page, per_page):
    """Lấy lịch sử phát sinh xu và số dư của người dùng."""
    try:
        rows, balance, total = points.list_owned(user_id, page, per_page)
        return dict(balance=balance, total=total, page=page, per_page=per_page,
                    pages=(total + per_page - 1) // per_page,
                    items=[dict(MaDiemThuong=row.MaDiemThuong, SoDiem=row.SoDiem,
                                LoaiGiaoDich=row.LoaiGiaoDich, LyDo=row.LyDo,
                                ThoiGianTichDiem=row.ThoiGianTichDiem.isoformat()) for row in rows])
    except SQLAlchemyError:
        db.session.rollback()
        raise AuthError('DATABASE_UNAVAILABLE', 503) from None
