"""Ánh xạ mô hình SQLAlchemy với dữ liệu cho chương trình khuyến mãi."""

from app.extensions import db


class ChuongTrinhKhuyenMai(db.Model):
    """Mô hình dữ liệu chương trình khuyến mãi; giữ ánh xạ cột và quan hệ theo schema hiện có."""
    __tablename__ = "ChuongTrinhKhuyenMai"

    # Khóa chính
    MaChuongTrinh = db.Column(
        db.Integer,
        primary_key=True,
        autoincrement=True
    )

    # Tên chương trình khuyến mãi
    TenChuongTrinh = db.Column(
        db.String(255),
        nullable=False
    )

    # Ngày bắt đầu
    NgayBatDau = db.Column(
        db.Date,
        nullable=False
    )

    # Ngày kết thúc
    NgayKetThuc = db.Column(
        db.Date,
        nullable=False
    )
