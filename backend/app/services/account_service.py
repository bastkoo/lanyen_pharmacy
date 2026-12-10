"""Service quản lý tài khoản nội bộ: kiểm tra nghiệp vụ và điều phối giao dịch.

Kiểm tra lại quyền người thao tác sau khi lấy khóa, chống trùng SĐT, tự hạ quyền,
tự khóa và mất quản lý hoạt động cuối cùng. Gọi Repository để đọc/ghi và dùng
Schema để trả dữ liệu công khai; không phụ thuộc request hoặc session Flask.
"""

from functools import wraps

from sqlalchemy.exc import IntegrityError, SQLAlchemyError

from app.repositories import account_repository as accounts
from app.repositories import nguoi_dung_repository as users
from app.schemas.account_schema import AccountOutputSchema
from app.services.auth_service import AuthError, check_user


class AccountError(Exception):
    """Lỗi nghiệp vụ với mã API và HTTP status, không chứa chi tiết database."""
    def __init__(self, code, status):
        """Lưu mã lỗi và trạng thái để Routes chuyển thành phản hồi JSON."""
        self.code = code
        self.status = status


def database_operation(view):
    """Bọc thao tác Service để rollback khi lỗi và che thông tin lỗi SQL.

    Unique violation được đổi thành lỗi trùng SĐT; lỗi database khác trả 503.
    Việc commit thành công vẫn do từng nghiệp vụ chủ động thực hiện.
    """
    @wraps(view)
    def wrapped(*args, **kwargs):
        """Gọi nghiệp vụ gốc, chuyển lỗi database và luôn rollback các lỗi đã bắt."""
        try:
            return view(*args, **kwargs)
        except AccountError:
            accounts.rollback()
            raise
        except IntegrityError as error:
            accounts.rollback()
            if getattr(error.orig, 'sqlstate', None) == '23505':
                raise AccountError('ACCOUNT_PHONE_EXISTS', 409) from None
            raise AccountError('DATABASE_UNAVAILABLE', 503) from None
        except SQLAlchemyError:
            accounts.rollback()
            raise AccountError('DATABASE_UNAVAILABLE', 503) from None
    return wrapped


def require_internal(account_id):
    """Lấy tài khoản người dùng, nhân viên hoặc quản lý; báo 404 nếu không tìm thấy."""
    account = accounts.find_internal(account_id)
    if account is None or account.VaiTro not in (0, 1, 2):
        raise AccountError('ACCOUNT_NOT_FOUND', 404)
    return account


def lock_and_recheck_actor(actor_id):
    """Khóa ghi rồi đọc lại người thao tác, bắt buộc là quản lý còn hoạt động.

    Không tin kết quả xác thực cũ vì quyền có thể đổi trong thời gian chờ khóa.
    """
    accounts.lock_writes()
    try:
        actor = check_user(accounts.find_by_id(actor_id))
    except AuthError as error:
        raise AccountError(error.code, error.status) from None
    if actor.VaiTro != 2:
        raise AccountError('FORBIDDEN', 403)


def check_phone(phone, exclude_id=None):
    """Chặn SĐT đã thuộc tài khoản khác; cho phép giữ SĐT của chính bản ghi sửa."""
    existing = users.find_by_phone(phone)
    if existing is not None and existing.MaNguoiDung != exclude_id:
        raise AccountError('ACCOUNT_PHONE_EXISTS', 409)


def protect_last_manager(account):
    """Từ chối khóa/hạ quyền nếu tài khoản là quản lý hoạt động cuối cùng."""
    if account.VaiTro == 2 and not account.TrangThai and accounts.count_active_managers() <= 1:
        raise AccountError('LAST_ACTIVE_MANAGER', 409)


@database_operation
def list_accounts(search, page, per_page, role=None, status=None):
    """Lấy tài khoản theo bộ lọc và đóng gói dữ liệu công khai cùng phân trang."""
    rows, total = accounts.list_accounts(search, page, per_page, role, status)
    return dict(items=AccountOutputSchema(many=True).dump(rows), page=page, per_page=per_page,
                total=total, pages=(total + per_page - 1) // per_page)


@database_operation
def get_account(account_id):
    """Trả hồ sơ công khai của một tài khoản nội bộ, không trả model trực tiếp."""
    return AccountOutputSchema().dump(require_internal(account_id))


@database_operation
def create_account(actor_id, data):
    """Kiểm tra quyền và SĐT, tạo tài khoản rồi commit trước khi trả kết quả."""
    lock_and_recheck_actor(actor_id)
    check_phone(data['SDT'])
    result = AccountOutputSchema().dump(accounts.create(data))
    accounts.commit()
    return result


@database_operation
def update_account(actor_id, account_id, data):
    """Sửa hồ sơ/vai trò sau khi kiểm tra quyền, trùng SĐT và giới hạn hạ quyền.

    Không cho tự hạ quyền; khi hạ quản lý khác thành nhân viên phải bảo đảm
    vẫn còn quản lý hoạt động. Chỉ commit khi mọi kiểm tra đều hợp lệ.
    """
    lock_and_recheck_actor(actor_id)
    account = require_internal(account_id)
    if account_id == actor_id and data['VaiTro'] != 2:
        raise AccountError('CANNOT_DEMOTE_SELF', 409)
    if account.VaiTro == 2 and data['VaiTro'] != 2:
        protect_last_manager(account)
    check_phone(data['SDT'], exclude_id=account_id)
    result = AccountOutputSchema().dump(accounts.update(account, data))
    accounts.commit()
    return result


@database_operation
def set_status(actor_id, account_id, locked):
    """Khóa/mở tài khoản, chặn tự khóa và bảo vệ quản lý hoạt động cuối cùng."""
    lock_and_recheck_actor(actor_id)
    account = require_internal(account_id)
    if locked and account_id == actor_id:
        raise AccountError('CANNOT_LOCK_SELF', 409)
    if locked:
        protect_last_manager(account)
    result = AccountOutputSchema().dump(accounts.set_status(account, locked))
    accounts.commit()
    return result
