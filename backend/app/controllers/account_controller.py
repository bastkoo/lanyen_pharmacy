"""Controller quản lý tài khoản Web: đọc request, kiểm tra dữ liệu và trả JSON.

Nhận người thao tác từ cơ chế xác thực của Routes; chuyển dữ liệu đã qua Schema
cho account_service xử lý nghiệp vụ. Không truy vấn database trực tiếp tại đây.
"""

from flask import g, jsonify, request
from marshmallow import ValidationError

from app.schemas.account_schema import AccountCreateSchema, AccountQuerySchema, AccountSchema, AccountStatusSchema
from app.services import account_service as service


def payload(schema):
    """Đọc JSON dạng object và chuẩn hóa bằng Schema; đổi lỗi nhập liệu thành mã API."""
    if not request.is_json:
        raise service.AccountError('JSON_REQUIRED', 415)
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        raise service.AccountError('INVALID_REQUEST', 400)
    try:
        return schema().load(body)
    except ValidationError:
        raise service.AccountError('INVALID_REQUEST', 400) from None


def list_accounts():
    """Kiểm tra bộ lọc/phân trang, từ chối query lặp và trả danh sách tài khoản.

    Chuyển status từ chuỗi 'true'/'false' sang boolean trước khi gọi Service.
    """
    try:
        if any(len(values) != 1 for _, values in request.args.lists()):
            raise ValidationError('Repeated query')
        filters = AccountQuerySchema().load(request.args.to_dict())
    except ValidationError:
        raise service.AccountError('INVALID_REQUEST', 400) from None
    if 'status' in filters:
        filters['status'] = filters['status'] == 'true'
    return jsonify(code='ACCOUNTS_LISTED', **service.list_accounts(**filters))


def get_account(account_id):
    """Trả thông tin công khai của tài khoản thuộc phạm vi quản lý theo mã."""
    return jsonify(code='ACCOUNT_FOUND', account=service.get_account(account_id))


def create_account():
    """Tạo tài khoản từ JSON hợp lệ, truyền mã người thao tác và trả HTTP 201."""
    return jsonify(code='ACCOUNT_CREATED', account=service.create_account(g.current_user.MaNguoiDung, payload(AccountCreateSchema))), 201


def update_account(account_id):
    """Cập nhật thông tin tài khoản; để Service kiểm tra quyền và các ràng buộc."""
    return jsonify(code='ACCOUNT_UPDATED', account=service.update_account(g.current_user.MaNguoiDung, account_id, payload(AccountSchema)))


def set_status(account_id):
    """Đọc trạng thái khóa/mở khóa hợp lệ và gửi yêu cầu thay đổi tới Service."""
    data = payload(AccountStatusSchema)
    return jsonify(code='ACCOUNT_STATUS_UPDATED', account=service.set_status(g.current_user.MaNguoiDung, account_id, data['TrangThai']))
