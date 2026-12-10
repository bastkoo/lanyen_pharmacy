"""Thực hiện nghiệp vụ và phối hợp các thành phần liên quan cho thuốc trong chương trình khuyến mãi."""
from functools import wraps

from sqlalchemy.exc import IntegrityError, SQLAlchemyError

from app.repositories import chi_tiet_khuyen_mai_repository as items
from app.repositories import chuong_trinh_khuyen_mai_repository as promotions
from app.repositories import thuoc_repository as products
from app.schemas.promotion_item_schema import PromotionItemSchema
from app.services.promotion_service import PromotionError, require_promotion


def database_operation(view):
    """Bọc thao tác dữ liệu để rollback và chuyển lỗi cơ sở dữ liệu an toàn."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của database_operation."""
        try:
            return view(*args, **kwargs)
        except PromotionError:
            promotions.rollback()
            raise
        except IntegrityError as error:
            promotions.rollback()
            state = getattr(error.orig, 'sqlstate', None)
            if state == '23505' and view.__name__ == 'create_item':
                raise PromotionError('PROMOTION_ITEM_EXISTS', 409) from None
            if state == '23503':
                raise PromotionError('FOREIGN_KEY_CONFLICT', 409) from None
            raise PromotionError('DATABASE_UNAVAILABLE', 503) from None
        except SQLAlchemyError:
            promotions.rollback()
            raise PromotionError('DATABASE_UNAVAILABLE', 503) from None
    return wrapped


def require_item(promotion_id, product_id, for_update=False):
    """Tìm thuốc khuyến mãi trong chương trình và báo lỗi khi không tồn tại."""
    item = items.find_by_id(promotion_id, product_id, for_update=for_update)
    if item is None or item.MaChuongTrinh != promotion_id or item.MaThuoc != product_id:
        raise PromotionError('PROMOTION_ITEM_NOT_FOUND', 404)
    return item


@database_operation
def list_items(promotion_id, page, per_page):
    """Lấy danh sách thuốc trong chương trình khuyến mãi theo bộ lọc hoặc phân trang được cung cấp."""
    require_promotion(promotion_id)
    records, total = items.list_items(promotion_id, page, per_page)
    return dict(items=PromotionItemSchema(many=True).dump(records), page=page, per_page=per_page,
                total=total, pages=(total + per_page - 1) // per_page)


@database_operation
def get_item(promotion_id, product_id):
    """Kiểm tra bản ghi và trả chi tiết thuốc trong chương trình khuyến mãi."""
    require_promotion(promotion_id)
    return PromotionItemSchema().dump(require_item(promotion_id, product_id))


@database_operation
def create_item(promotion_id, data):
    """Kiểm tra điều kiện nghiệp vụ, tạo và lưu thuốc trong chương trình khuyến mãi."""
    require_promotion(promotion_id)
    if products.find_by_id(data['MaThuoc']) is None:
        raise PromotionError('PRODUCT_NOT_FOUND', 404)
    if items.find_by_id(promotion_id, data['MaThuoc']) is not None:
        raise PromotionError('PROMOTION_ITEM_EXISTS', 409)
    result = PromotionItemSchema().dump(items.create(promotion_id, data))
    promotions.commit()
    return result


@database_operation
def update_item(promotion_id, product_id, data):
    """Kiểm tra bản ghi cùng dữ liệu thay đổi rồi lưu thuốc trong chương trình khuyến mãi."""
    require_promotion(promotion_id)
    item = require_item(promotion_id, product_id, for_update=True)
    result = PromotionItemSchema().dump(items.update(item, data))
    promotions.commit()
    return result


@database_operation
def delete_item(promotion_id, product_id):
    """Kiểm tra điều kiện được phép trước khi xóa thuốc trong chương trình khuyến mãi."""
    require_promotion(promotion_id)
    require_item(promotion_id, product_id, for_update=True)
    items.remove(promotion_id, product_id)
    promotions.commit()
