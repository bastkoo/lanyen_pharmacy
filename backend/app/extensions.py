"""Khai báo các extension dùng chung để các module tái sử dụng mà không tạo phụ thuộc vòng với ứng dụng Flask."""
from flask_sqlalchemy import SQLAlchemy
from flask_migrate import Migrate
from flask_cors import CORS
from flask_jwt_extended import JWTManager

db = SQLAlchemy()
migrate = Migrate()
cors = CORS()
jwt = JWTManager()