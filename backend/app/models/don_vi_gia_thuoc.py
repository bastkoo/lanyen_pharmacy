"""Ánh xạ mô hình SQLAlchemy với dữ liệu cho đơn vị tính và giá bán thuốc."""

from app.extensions import db


class DonViGiaThuoc(db.Model):
    """Mô hình dữ liệu đơn vị tính và giá bán thuốc; giữ ánh xạ cột và quan hệ theo schema hiện có."""
    __tablename__ = "DonVi_GiaThuoc"

    # Khóa chính
    MaDonGia = db.Column(
        db.Integer,
        primary_key=True,
        autoincrement=True
    )

    # Khóa ngoại đến Thuoc
    MaThuoc = db.Column(
        db.Integer,
        db.ForeignKey("Thuoc.MaThuoc"),
        nullable=False
    )

    # Đơn vị tính: Hộp, Vỉ, Viên, Gói...
    DonViTinh = db.Column(
        db.String(50),
        nullable=False
    )

    # Giá bán cho đơn vị này
    GiaBan = db.Column(
        db.Integer,
        nullable=False
    )

    # Số lượng đơn vị nhỏ nhất để quy đổi
    SoLuongQuyDoi = db.Column(
        db.Integer,
        nullable=False
    )
