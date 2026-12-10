"""Repository tài khoản: truy vấn và ghi model NguoiDung bằng SQLAlchemy.

Tập trung thao tác database, phân trang và khóa ghi phục vụ account_service.
Service quyết định khi nào commit/rollback; các hàm tạo/sửa chỉ flush để lấy
kết quả trong giao dịch, không tự xác thực người dùng hoặc tạo phản hồi HTTP.
"""

from sqlalchemy import func, or_, select, text

from app.extensions import db
from app.models.nguoi_dung import NguoiDung


def lock_writes():
    """Tuần tự hóa việc ghi tài khoản bằng khóa bảng trong giao dịch hiện tại."""
    # Kết thúc giao dịch đọc của bước xác thực để không dùng lại snapshot cũ
    # khi chờ khóa, kể cả khi database dùng mức cô lập repeatable read.
    db.session.rollback()
    # Giữ khóa đến commit/rollback, ngăn ghi đồng thời làm sai kiểm tra quyền
    # hoặc số quản lý còn hoạt động; không thay đổi cấu trúc bảng.
    db.session.execute(text('LOCK TABLE "NguoiDung" IN SHARE ROW EXCLUSIVE MODE'))


def find_by_id(account_id):
    """Tìm tài khoản theo mã và nạp lại dữ liệu mới nhất vào identity map."""
    # Người thao tác có thể đã được nạp trước lúc chờ khóa; cần đọc lại
    # vai trò và trạng thái thay vì dùng object cũ trong session SQLAlchemy.
    return db.session.execute(select(NguoiDung).where(NguoiDung.MaNguoiDung == account_id)
                              .execution_options(populate_existing=True)).scalar_one_or_none()


def find_internal(account_id):
    """Tìm người dùng, nhân viên hoặc quản lý theo mã."""
    return db.session.execute(select(NguoiDung).where(
        NguoiDung.MaNguoiDung == account_id, NguoiDung.VaiTro.in_((0, 1, 2)))
        .execution_options(populate_existing=True)).scalar_one_or_none()


def list_accounts(search, page, per_page, role=None, status=None):
    """Lọc tài khoản người dùng, nhân viên và quản lý và trả (danh sách trang hiện tại, tổng số phù hợp).

    Tìm theo họ tên hoặc SĐT; thứ tự mã tăng dần giúp phân trang ổn định.
    """
    query = select(NguoiDung).where(NguoiDung.VaiTro.in_((0, 1, 2)))
    if search:
        # Quy đổi cách nhập SĐT về dạng đối chiếu với dữ liệu đăng nhập,
        # chỉ phục vụ tìm kiếm, không cập nhật số điện thoại đã lưu.
        phone_term = search
        for char in ' ().-':
            phone_term = phone_term.replace(char, '')
        if phone_term.startswith('0'):
            phone_term = '+84' + phone_term[1:]
        query = query.where(or_(NguoiDung.HoTen.icontains(search, autoescape=True),
                               NguoiDung.SDT.icontains(phone_term or search, autoescape=True)))
    if role is not None:
        query = query.where(NguoiDung.VaiTro == role)
    if status is not None:
        query = query.where(NguoiDung.TrangThai.is_(status))
    total = db.session.execute(select(func.count()).select_from(query.subquery())).scalar_one()
    rows = db.session.execute(query.order_by(NguoiDung.MaNguoiDung)
                              .offset((page - 1) * per_page).limit(per_page)).scalars().all()
    return rows, total


def count_active_managers():
    """Đếm quản lý chưa khóa để Service bảo vệ quản lý hoạt động cuối cùng."""
    return db.session.execute(select(func.count()).select_from(NguoiDung).where(
        NguoiDung.VaiTro == 2, NguoiDung.TrangThai.is_(False))).scalar_one()


def create(data):
    """Thêm tài khoản ở trạng thái hoạt động, flush và trả model chưa commit."""
    account = NguoiDung(**data, TrangThai=False)
    db.session.add(account)
    db.session.flush()
    return account


def update(account, data):
    """Chỉ cập nhật các trường hồ sơ/vai trò được phép; giữ mã và trạng thái."""
    for key in ('HoTen', 'SDT', 'VaiTro', 'Email', 'AnhDaiDien'):
        if key in data:
            setattr(account, key, data[key])
    db.session.flush()
    return account


def set_status(account, locked):
    """Gán trạng thái khóa/mở khóa, flush và trả model để Service hoàn tất giao dịch."""
    account.TrangThai = locked
    db.session.flush()
    return account


def commit():
    """Xác nhận toàn bộ thay đổi của giao dịch và giải phóng khóa database."""
    db.session.commit()


def rollback():
    """Hủy thay đổi chưa commit và giải phóng khóa khi thao tác không hoàn tất."""
    db.session.rollback()
