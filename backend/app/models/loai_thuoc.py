"""Ánh xạ mô hình SQLAlchemy với dữ liệu cho danh mục thuốc."""

from app.extensions import db


class LoaiThuoc(db.Model):
    """Mô hình dữ liệu danh mục thuốc; giữ ánh xạ cột và quan hệ theo schema hiện có."""
    __tablename__ = "LoaiThuoc"

    # Khóa chính
    MaLoaiThuoc = db.Column(
        db.Integer,
        primary_key=True,
        autoincrement=True
    )

    # Tên loại thuốc
    TenLoaiThuoc = db.Column(
        db.String(255),
        nullable=False
    )
