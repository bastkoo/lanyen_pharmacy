"""Ánh xạ mô hình SQLAlchemy với dữ liệu cho nội dung tin nhắn."""

from app.extensions import db


class NoiDungTinNhan(db.Model):
    """Mô hình dữ liệu nội dung tin nhắn; giữ ánh xạ cột và quan hệ theo schema hiện có."""
    __tablename__ = "NoiDungTinNhan"
    LoaiNguoiGui = db.Column(db.String(16), nullable=False)
    DaDoc = db.Column(db.Boolean, nullable=False, default=False, server_default=db.false())

    # Khóa chính
    MaNoiDung = db.Column(
        db.BigInteger,
        primary_key=True,
        autoincrement=True
    )

    # Khóa ngoại đến TinNhan
    MaTinNhan = db.Column(
        db.BigInteger,
        db.ForeignKey("TinNhan.MaTinNhan"),
        nullable=False
    )

    # Người gửi nội dung - khóa ngoại đến NguoiDung
    NguoiGui = db.Column(
        db.BigInteger,
        db.ForeignKey("NguoiDung.MaNguoiDung"),
        nullable=True
    )

    # Nội dung tin nhắn
    NoiDung = db.Column(
        db.Text,
        nullable=False
    )

    # Thời gian gửi
    ThoiGianGui = db.Column(
        db.DateTime,
        nullable=False
    )
