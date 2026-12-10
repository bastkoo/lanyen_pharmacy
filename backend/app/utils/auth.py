"""Cung cấp tiện ích dùng chung cho đăng nhập, OTP và phiên người dùng."""
import secrets
from functools import wraps

from flask import current_app, g, jsonify, request, session

from app.services.auth_service import AuthError, current_user


def csrf_token():
    """Lấy hoặc tạo token CSRF gắn với phiên Web hiện tại."""
    if "csrf_token" not in session:
        session["csrf_token"] = secrets.token_urlsafe(32)
    return session["csrf_token"]


def csrf_protect(view):
    """Bọc view bằng kiểm tra nguồn yêu cầu và token CSRF của phiên Web."""
    @wraps(view)
    def wrapped(*args, **kwargs):
        """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của csrf_protect."""
        origin = request.headers.get("Origin")
        allowed = current_app.config["AUTH_ALLOWED_ORIGINS"]
        if origin and origin != request.host_url.rstrip("/") and origin not in allowed:
            return jsonify(code="CSRF_FAILED"), 403
        expected = session.get("csrf_token")
        received = request.headers.get("X-CSRF-Token", "")
        if not expected or not secrets.compare_digest(expected.encode(), received.encode()):
            return jsonify(code="CSRF_FAILED"), 403
        return view(*args, **kwargs)
    return wrapped


def require_roles(*roles):
    """Tạo decorator kiểm tra vai trò và trạng thái từ cơ sở dữ liệu ở mỗi yêu cầu Web được bảo vệ."""
    def decorator(view):
        """Tạo lớp bọc cho view, áp dụng quy tắc của require_roles trước khi thực thi."""
        @wraps(view)
        def wrapped(*args, **kwargs):
            """Thực thi hàm được bọc trong các bước kiểm tra và xử lý lỗi của decorator."""
            try:
                user_id = session.get("user_id")
                if user_id is None:
                    raise AuthError("UNAUTHENTICATED", 401)
                g.current_user = current_user(user_id)
                if roles and g.current_user.VaiTro not in roles:
                    raise AuthError("FORBIDDEN", 403)
            except AuthError as error:
                if error.code == "ACCOUNT_LOCKED" or (
                    error.code == "UNAUTHENTICATED" and session.get("user_id") is not None
                ):
                    session.clear()
                return jsonify(code=error.code, csrf_token=csrf_token()), error.status
            return view(*args, **kwargs)
        return wrapped
    return decorator
