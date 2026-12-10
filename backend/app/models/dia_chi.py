"""Ánh xạ mô hình SQLAlchemy với dữ liệu cho địa chỉ người dùng."""

from app.extensions import db


class DiaChi(db.Model):
    """Mô hình dữ liệu địa chỉ người dùng; giữ ánh xạ cột và quan hệ theo schema hiện có."""
    __tablename__ = "DiaChi"

    # Khóa chính
    MaDiaChi = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Tỉnh / thành phố
    TinhThanh = db.Column(
        db.String(255),
        nullable=False
    )

    # Phường / xã
    PhuongXa = db.Column(
        db.String(255),
        nullable=False
    )

    # Địa chỉ cụ thể
    DiaChiCuThe = db.Column(
        db.String(255),
        nullable=False
    )

    # Khóa ngoại đến NguoiDung
    MaNguoiDung = db.Column(
        db.BigInteger,
        db.ForeignKey("NguoiDung.MaNguoiDung"),
        nullable=False
    )

    # False: Địa chỉ phụ
    # True: Địa chỉ chính
    DiaChiGiao = db.Column(
        db.Boolean,
        nullable=False
    )
