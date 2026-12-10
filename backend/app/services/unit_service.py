"""Thực hiện nghiệp vụ và phối hợp các thành phần liên quan cho đơn vị tính và giá bán."""
from functools import wraps

from sqlalchemy.exc import IntegrityError, SQLAlchemyError

from app.repositories import don_vi_gia_thuoc_repository as units
from app.repositories import thuoc_repository as products
from app.schemas.unit_schema import UnitSchema


class UnitError(Exception):
    """Lỗi nghiệp vụ mang mã lỗi và trạng thái HTTP để trả về an toàn."""
    def __init__(self, code, status):
        """Khởi tạo lỗi với mã nghiệp vụ và trạng thái HTTP để tầng gọi xử lý."""
        self.code = code
        self.status = status


def database_operation(view):
    """Bọc thao tác dữ liệu để rollback và chuyển lỗi cơ sở dữ liệu an toàn."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của database_operation."""
        try:
            return view(*args, **kwargs)
        except UnitError:
            units.rollback()
            raise
        except IntegrityError as error:
            units.rollback()
            if getattr(error.orig, 'sqlstate', None) == '23503':
                code = 'UNIT_IN_USE' if view.__name__ == 'delete_unit' else 'FOREIGN_KEY_CONFLICT'
                raise UnitError(code, 409) from None
            raise UnitError('DATABASE_UNAVAILABLE', 503) from None
        except SQLAlchemyError:
            units.rollback()
            raise UnitError('DATABASE_UNAVAILABLE', 503) from None
    return wrapped


def require_product(product_id):
    """Tìm thuốc và báo lỗi khi mã thuốc không tồn tại."""
    if products.find_by_id(product_id) is None:
        raise UnitError('PRODUCT_NOT_FOUND', 404)


def require_unit(product_id, unit_id, for_update=False):
    """Tìm và kiểm tra đơn vị bán thuộc thuốc được chỉ định."""
    unit = units.find_by_id(product_id, unit_id, for_update=for_update)
    if unit is None or unit.MaThuoc != product_id:
        raise UnitError('UNIT_NOT_FOUND', 404)
    return unit


@database_operation
def list_units(product_id, page, per_page):
    """Lấy danh sách đơn vị tính và giá bán theo bộ lọc hoặc phân trang được cung cấp."""
    require_product(product_id)
    items, total = units.list_units(product_id, page, per_page)
    return {'items': UnitSchema(many=True).dump(items), 'page': page, 'per_page': per_page,
            'total': total, 'pages': (total + per_page - 1) // per_page}


@database_operation
def get_unit(product_id, unit_id):
    """Kiểm tra bản ghi và trả chi tiết đơn vị tính và giá bán."""
    require_product(product_id)
    return UnitSchema().dump(require_unit(product_id, unit_id))


@database_operation
def create_unit(product_id, data):
    """Kiểm tra điều kiện nghiệp vụ, tạo và lưu đơn vị tính và giá bán."""
    require_product(product_id)
    result = UnitSchema().dump(units.create(product_id, data))
    units.commit()
    return result


@database_operation
def update_unit(product_id, unit_id, data):
    """Kiểm tra bản ghi cùng dữ liệu thay đổi rồi lưu đơn vị tính và giá bán."""
    require_product(product_id)
    unit = require_unit(product_id, unit_id, for_update=True)
    result = UnitSchema().dump(units.update(unit, data))
    units.commit()
    return result


@database_operation
def delete_unit(product_id, unit_id):
    """Kiểm tra điều kiện được phép trước khi xóa đơn vị tính và giá bán."""
    require_product(product_id)
    require_unit(product_id, unit_id, for_update=True)
    if units.has_references(unit_id):
        raise UnitError('UNIT_IN_USE', 409)
    units.remove(product_id, unit_id)
    units.commit()
