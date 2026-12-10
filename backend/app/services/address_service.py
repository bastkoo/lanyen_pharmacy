"""Thực hiện nghiệp vụ và phối hợp các thành phần liên quan cho địa chỉ nhận hàng."""
from functools import wraps

from sqlalchemy.exc import IntegrityError, SQLAlchemyError

from app.extensions import db
from app.repositories import dia_chi_repository as addresses
from app.repositories import nguoi_dung_repository as users
from app.schemas.address_schema import AddressOutputSchema
from app.services.auth_service import AuthError, check_user


class AddressError(Exception):
    """Lỗi nghiệp vụ mang mã lỗi và trạng thái HTTP để trả về an toàn."""
    def __init__(self, code, status):
        """Khởi tạo lỗi với mã nghiệp vụ và trạng thái HTTP để tầng gọi xử lý."""
        self.code, self.status = code, status


def operation(view):
    """Bọc thao tác nghiệp vụ bằng xử lý giao dịch và lỗi an toàn."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của operation."""
        try:
            return view(*args, **kwargs)
        except (AddressError, AuthError):
            db.session.rollback()
            raise
        except IntegrityError as error:
            db.session.rollback()
            code = 'ADDRESS_IN_USE' if getattr(error.orig, 'sqlstate', None) == '23503' else 'DATABASE_UNAVAILABLE'
            raise AddressError(code, 409 if code == 'ADDRESS_IN_USE' else 503) from None
        except SQLAlchemyError:
            db.session.rollback()
            raise AddressError('DATABASE_UNAVAILABLE', 503) from None
    return wrapped


def locked_rows(user_id):
    # Lock the owner even for an empty address book; all writes share this lock.
    """Lấy và khóa các địa chỉ thuộc người dùng trong giao dịch."""
    check_user(users.lock_by_id(user_id))
    return addresses.list_owned(user_id)


def owned(rows, address_id):
    """Tìm địa chỉ thuộc người dùng; từ chối khi không có quyền sở hữu."""
    item = next((row for row in rows if row.MaDiaChi == address_id), None)
    if item is None:
        raise AddressError('ADDRESS_NOT_FOUND', 404)
    return item


def select_primary(rows, chosen=None):
    """Cập nhật địa chỉ mặc định trong tập địa chỉ đã khóa."""
    if rows:
        chosen = chosen or next((row for row in rows if row.DiaChiGiao), rows[0])
        for row in rows:
            row.DiaChiGiao = row is chosen


@operation
def list_addresses(user_id):
    """Lấy danh sách địa chỉ nhận hàng của người dùng."""
    rows = addresses.list_owned(user_id)
    return AddressOutputSchema(many=True).dump(sorted(rows, key=lambda row: (not row.DiaChiGiao, row.MaDiaChi)))


@operation
def create_address(user_id, data):
    """Kiểm tra điều kiện nghiệp vụ, tạo và lưu địa chỉ."""
    rows = locked_rows(user_id)
    select_primary(rows)
    item = addresses.create(user_id, data, primary=not rows)
    db.session.flush()
    result = AddressOutputSchema().dump(item)
    db.session.commit()
    return result


@operation
def update_address(user_id, address_id, data):
    """Kiểm tra bản ghi cùng dữ liệu thay đổi rồi lưu địa chỉ."""
    rows = locked_rows(user_id)
    item = owned(rows, address_id)
    addresses.update(item, data)
    select_primary(rows)
    result = AddressOutputSchema().dump(item)
    db.session.commit()
    return result


@operation
def make_primary(user_id, address_id):
    """Đặt địa chỉ được chọn làm địa chỉ nhận hàng mặc định."""
    rows = locked_rows(user_id)
    item = owned(rows, address_id)
    select_primary(rows, item)
    db.session.commit()


@operation
def delete_address(user_id, address_id):
    """Kiểm tra điều kiện được phép trước khi xóa địa chỉ."""
    rows = locked_rows(user_id)
    item = owned(rows, address_id)
    remaining = [row for row in rows if row is not item]
    # MaDiaChi order is creation order; the oldest remaining address is promoted.
    select_primary(remaining, remaining[0] if item.DiaChiGiao and remaining else None)
    addresses.remove(item)
    db.session.commit()
