"""JWT employee reads and SQL contract; real DB and workers are forbidden."""
import unittest
from datetime import datetime
from types import SimpleNamespace as NS
from unittest.mock import patch, Mock

import fakeredis
from sqlalchemy.dialects import postgresql
from sqlalchemy.exc import SQLAlchemyError

from app import create_app
from app.services import mobile_auth_service, mobile_employee_order_service as service
from app.services.auth_service import AuthError
from app.repositories import mobile_employee_order_repository as repository
from app.repositories.mobile_employee_order_repository import list_orders as real_list_orders


class MobileEmployeeOrderTests(unittest.TestCase):
    def mock(self, target, **kwargs):
        context = patch(target, **kwargs)
        self.addCleanup(context.stop)
        return context.start()

    def setUp(self):
        self.app = create_app({'TESTING': True, 'SECRET_KEY': 'mobile-employee-fixture-' * 3,
            'SQLALCHEMY_DATABASE_URI': 'postgresql+psycopg://unused:unused@localhost/unused',
            'APP_ENV': 'development', 'OTP_DEV_ENABLED': False, 'SESSION_COOKIE_SECURE': False,
            'AUTH_ALLOWED_ORIGINS': [], 'MOBILE_AUTH_ALLOWED_ORIGINS': ['http://127.0.0.1:5510']})
        self.app.extensions['otp_redis'] = fakeredis.FakeRedis(decode_responses=True)
        self.mock('sqlalchemy.engine.Engine.connect', side_effect=AssertionError('Real DB forbidden'))
        self.user = NS(MaNguoiDung=42, HoTen='Nhan vien fixture', SDT='0900000000',
                       VaiTro=1, TrangThai=False)
        self.mock('app.services.auth_service.users.find_by_id', return_value=self.user)
        with self.app.app_context():
            self.tokens = mobile_auth_service.authenticated(self.user)
        self.headers = {'Authorization': 'Bearer ' + self.tokens['access_token'],
                        'Origin': 'http://127.0.0.1:5510'}
        self.client = self.app.test_client()
        self.order = NS(MaDonHang=9007199254740993, MaNguoiMua=7, TongTien=300000,
            TienGiamGia=10000, TongThanhToan=290000, TrangThaiDonHang=1, TrangThaiThanhToan=0,
            PhuongThucThanhToan=0, NgayDat=datetime(2026, 12, 1, 10), KenhDatHang=False,
            GhiChu='Người nhận: Khach fixture · 0900000001\nGiao tận nơi: Dia chi fixture\nGhi chu',
            DoiDiem=False)
        self.customer = NS(HoTen='Khach fixture', SDT='0900000001')

    def test_jwt_only_current_role_and_locked_user(self):
        listing = self.mock('app.services.mobile_employee_order_service.home', return_value={'items': [], 'pending_count': 0})
        with self.client.session_transaction() as cookie:
            cookie['user_id'] = 42
        self.assertEqual(self.client.get('/api/mobile/employee/home').status_code, 401)
        for role in (0, 2):
            self.user.VaiTro = role
            self.assertEqual(self.client.get('/api/mobile/employee/home', headers=self.headers).status_code, 403)
        self.user.VaiTro = 1
        self.user.TrangThai = True
        self.assertEqual(self.client.get('/api/mobile/employee/home', headers=self.headers).status_code, 403)
        listing.assert_not_called()
        self.user.TrangThai = False
        bad = {**self.headers, 'Authorization': 'Bearer ' + self.tokens['refresh_token']}
        self.assertEqual(self.client.get('/api/mobile/employee/home', headers=bad).status_code, 401)

    def test_listing_and_home_are_read_only_with_exact_precision(self):
        listing = self.mock('app.repositories.mobile_employee_order_repository.list_orders',
                            return_value=([(self.order, self.customer)], 23))
        result = self.client.get('/api/mobile/employee/orders?status=processing&page=2&per_page=10', headers=self.headers)
        self.assertEqual(result.status_code, 200)
        listing.assert_called_with((0, 1), 2, 10)
        self.assertEqual(result.json['pages'], 3)
        self.assertEqual(result.json['items'][0]['MaDonHang'], '9007199254740993')
        self.assertEqual(result.json['items'][0]['TongThanhToan'], '290000')
        self.assertTrue(result.json['items'][0]['NgayDat'].endswith('+07:00'))
        self.assertEqual(result.json['items'][0]['KhachHang']['HoTen'], 'Khach fixture')
        self.assertEqual(result.headers['Cache-Control'], 'no-store')
        self.assertNotIn('Set-Cookie', result.headers)
        self.assertEqual(result.headers['Access-Control-Allow-Origin'], 'http://127.0.0.1:5510')
        self.client.get('/api/mobile/employee/orders?status=shipping', headers=self.headers)
        listing.assert_called_with((2,), 1, 20)
        self.client.get('/api/mobile/employee/home', headers=self.headers)
        listing.assert_called_with((1,), 1, 5)
        for method in ('post', 'put', 'delete'):
            self.assertEqual(getattr(self.client, method)('/api/mobile/employee/orders', headers=self.headers).status_code, 405)

    def test_queries_reject_duplicate_unknown_and_invalid_values(self):
        listing = self.mock('app.services.mobile_employee_order_service.list_orders')
        for query in ('status=all', 'status=1', 'page=0', 'page=x', 'per_page=51',
                      'status=processing&status=shipping', 'owner=7', 'role=1', 'page=1&page=2'):
            self.assertEqual(self.client.get('/api/mobile/employee/orders?' + query, headers=self.headers).status_code, 400, query)
        for path in ('home?page=1', 'orders/8/detail?owner=7'):
            self.assertEqual(self.client.get('/api/mobile/employee/' + path, headers=self.headers).status_code, 400)
        listing.assert_not_called()

    def test_detail_preserves_saved_items_images_and_safe_errors(self):
        with self.app.app_context():
            payload = {**service.summary(self.order, self.customer), 'CanPrint': True,
                'items': [{'HinhAnh': 'https://images.example/product.png', 'DonGia': '120000'}]}
        detail = self.mock('app.services.employee_order_service.detail', return_value=payload)
        result = self.client.get('/api/mobile/employee/orders/8/detail', headers=self.headers)
        self.assertEqual(result.status_code, 200)
        detail.assert_called_with(8)
        self.assertEqual(result.json['order']['items'][0]['HinhAnh'], 'https://images.example/product.png')
        self.assertNotIn('CanPrint', result.json['order'])
        detail.side_effect = AuthError('ORDER_NOT_FOUND', 404)
        self.assertEqual(self.client.get('/api/mobile/employee/orders/9/detail', headers=self.headers).status_code, 404)

    def test_database_failure_safe_and_sql_uses_states_latest_pagination(self):
        self.mock('app.repositories.mobile_employee_order_repository.list_orders', side_effect=SQLAlchemyError('private-database-data'))
        self.mock('app.services.cart_service.db.session.rollback')
        result = self.client.get('/api/mobile/employee/orders', headers=self.headers)
        self.assertEqual(result.status_code, 503)
        self.assertEqual(result.json, {'code': 'DATABASE_UNAVAILABLE'})
        with self.app.app_context():
            session = Mock()
            session.execute.side_effect = [Mock(scalar_one=Mock(return_value=3)), Mock(all=Mock(return_value=[]))]
            with patch('app.repositories.mobile_employee_order_repository.db.session', session):
                real_list_orders((0, 1), 2, 10)
            statement = session.execute.call_args_list[1].args[0]
            sql = str(statement.compile(dialect=postgresql.dialect(), compile_kwargs={'literal_binds': True}))
            self.assertIn('"TrangThaiDonHang" IN (0, 1)', sql)
            self.assertIn('"NgayDat" DESC', sql)
            self.assertIn('"MaDonHang" DESC', sql)
            self.assertIn('LIMIT 10 OFFSET 10', sql)
            self.assertNotIn('FOR UPDATE', sql)
            session.commit.assert_not_called()
            session.add.assert_not_called()


if __name__ == '__main__':
    unittest.main()
