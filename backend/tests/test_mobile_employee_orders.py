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

    def test_counter_routes_reuse_web_services_and_validate_jwt(self):
        customer = self.mock('app.services.counter_order_service.customer', return_value={
            'exists': True, 'SDT': '+84900000000', 'HoTen': 'Fixture', 'SoXu': '25'})
        path = '/api/mobile/employee/counter'
        self.assertEqual(self.client.get(path + '/customer?phone=0900000000').status_code, 401)
        for role in (0, 2):
            self.user.VaiTro = role
            self.assertEqual(self.client.get(path + '/customer?phone=0900000000', headers=self.headers).status_code, 403)
        customer.assert_not_called()
        self.user.VaiTro = 1
        result = self.client.get(path + '/customer?phone=0900000000', headers=self.headers)
        self.assertEqual(result.status_code, 200)
        self.assertEqual(result.json['SoXu'], '25')
        self.assertEqual(result.headers['Cache-Control'], 'no-store')
        create = self.mock('app.services.counter_order_service.create', return_value={'MaDonHang': '9'})
        body = {'SDT': '0900000000', 'HoTen': 'Fixture', 'items': [
            {'MaThuoc': 1, 'MaDonGia': 2, 'SoLuong': 1}], 'DoiDiem': False,
            'PhuongThucThanhToan': 0, 'TongThanhToan': '10000',
            'request_id': '12345678-1234-4234-8234-123456789abc'}
        result = self.client.post(path, headers=self.headers, json=body)
        self.assertEqual(result.status_code, 200)
        self.assertEqual(result.json['code'], 'COUNTER_CREATED')
        self.assertEqual(create.call_args.args[0], self.user)
        for extra in ({'VaiTro': 1}, {'TrangThaiDonHang': 3}, {'owner': 7}):
            self.assertEqual(self.client.post(path, headers=self.headers, json={**body, **extra}).status_code, 400)
        self.assertEqual(create.call_count, 1)

    def test_counter_complete_and_errors_use_existing_business_logic(self):
        complete = self.mock('app.services.counter_order_service.complete', return_value={'MaDonHang': '9', 'TrangThaiDonHang': 3})
        path = '/api/mobile/employee/counter/9/complete'
        self.assertEqual(self.client.post(path, headers=self.headers, json={}).status_code, 200)
        complete.assert_called_once_with(self.user, 9)
        self.assertEqual(self.client.post(path, headers=self.headers, json={'paid': True}).status_code, 400)
        complete.side_effect = AuthError('PAYMENT_PENDING', 409)
        result = self.client.post(path, headers=self.headers, json={})
        self.assertEqual(result.status_code, 409)
        self.assertEqual(result.json['code'], 'PAYMENT_PENDING')

    def test_counter_payment_ticket_uses_real_owner_without_client_override(self):
        self.mock('app.services.counter_order_service.detail', return_value={})
        order = NS(KenhDatHang=True, MaNguoiMua=7, MaDonHang=9, TongThanhToan=25000)
        self.mock('app.repositories.don_hang_repository.find', return_value=order)
        ticket = self.mock('app.services.mobile_checkout_service.payment_ticket', return_value='fixture-ticket')
        path = '/api/mobile/employee/counter/9/payment'
        result = self.client.post(path, headers=self.headers, json={})
        self.assertEqual(result.status_code, 200)
        ticket.assert_called_once_with(7, 9)
        self.assertEqual(result.json['path'], 'mobile/checkout/payment')
        self.assertEqual(self.client.post(path, headers=self.headers, json={'owner': 99}).status_code, 400)
        order.KenhDatHang = False
        self.assertEqual(self.client.post(path, headers=self.headers, json={}).status_code, 404)

    def test_queries_reject_duplicate_unknown_and_invalid_values(self):
        listing = self.mock('app.services.mobile_employee_order_service.list_orders')
        for query in ('status=all', 'status=1', 'page=0', 'page=x', 'per_page=51',
                      'status=processing&status=shipping', 'owner=7', 'role=1', 'page=1&page=2'):
            self.assertEqual(self.client.get('/api/mobile/employee/orders?' + query, headers=self.headers).status_code, 400, query)
        for path in ('home?page=1', 'orders/8/detail?owner=7'):
            self.assertEqual(self.client.get('/api/mobile/employee/' + path, headers=self.headers).status_code, 400)
        listing.assert_not_called()

    def test_return_filters_use_only_delivered_or_returned_states(self):
        listing = self.mock('app.repositories.mobile_employee_order_repository.list_orders',
                            return_value=([], 0))
        for status, state in [('delivered', 3), ('returns', 5)]:
            response = self.client.get('/api/mobile/employee/orders?status=' + status,
                                       headers=self.headers)
            self.assertEqual(response.status_code, 200)
            self.assertEqual(response.json['status'], status)
            listing.assert_called_with((state,), 1, 20)

    def test_return_routes_reuse_service_with_jwt_actor(self):
        from uuid import UUID
        detail = self.mock('app.services.employee_return_service.detail', return_value={'items': []})
        submit = self.mock('app.services.employee_return_service.submit',
                           return_value={'order': {'items': []}, 'receipt': {}})
        path = '/api/mobile/employee/orders/8/returns'
        response = self.client.get(path, headers=self.headers)
        self.assertEqual(response.json['code'], 'EMPLOYEE_RETURN_DETAIL')
        detail.assert_called_once_with(8)
        self.assertEqual(response.headers['Cache-Control'], 'no-store')
        body = {'MaChiTiet': '9007199254740993', 'SoLuong': 1, 'DaTra': 2,
                'request_id': '12345678-1234-4234-8234-123456789abc'}
        response = self.client.post(path, headers=self.headers, json=body)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json['code'], 'EMPLOYEE_RETURNED')
        submit.assert_called_once_with(self.user, 8, **{**body, 'request_id': UUID(body['request_id'])})
        self.assertNotIn('Set-Cookie', response.headers)

    def test_returns_reject_web_cookie_wrong_roles_and_invalid_payloads(self):
        submit = self.mock('app.services.employee_return_service.submit')
        path = '/api/mobile/employee/orders/8/returns'
        body = {'MaChiTiet': '9', 'SoLuong': 1, 'DaTra': 0,
                'request_id': '12345678-1234-4234-8234-123456789abc'}
        with self.client.session_transaction() as cookie:
            cookie['user_id'] = 42
        self.assertEqual(self.client.post(path, json=body).status_code, 401)
        for role in (0, 2):
            self.user.VaiTro = role
            self.assertEqual(self.client.post(path, headers=self.headers, json=body).status_code, 403)
            self.assertEqual(self.client.get(path, headers=self.headers).status_code, 403)
        self.user.VaiTro = 1
        for invalid in ([], {}, {**body, 'SoLuong': True}, {**body, 'SoLuong': 0},
                        {**body, 'DaTra': -1}, {**body, 'request_id': 'invalid'},
                        {**body, 'actor': 99}, {**body, 'amount': '1'}):
            self.assertEqual(self.client.post(path, headers=self.headers, json=invalid).status_code, 400)
        self.assertEqual(self.client.get(path + '?owner=7', headers=self.headers).status_code, 400)
        self.assertEqual(self.client.post(path + '?owner=7', headers=self.headers, json=body).status_code, 400)
        submit.assert_not_called()

    def test_return_conflict_preserves_service_error(self):
        self.mock('app.services.employee_return_service.submit',
                  side_effect=AuthError('RETURN_QUANTITY_CHANGED', 409))
        result = self.client.post('/api/mobile/employee/orders/8/returns', headers=self.headers,
            json={'MaChiTiet': '9', 'SoLuong': 1, 'DaTra': 0,
                  'request_id': '12345678-1234-4234-8234-123456789abc'})
        self.assertEqual(result.status_code, 409)
        self.assertEqual(result.json, {'code': 'RETURN_QUANTITY_CHANGED'})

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

    def prepare_write(self, state=1, method=0, pickup=False):
        self.order.MaDonHang = 45
        self.order.TrangThaiDonHang = state
        self.order.PhuongThucThanhToan = method
        self.order.MoiTruongThanhToan = 'sandbox' if method == 1 else None
        self.order.MaNhanVien = None
        self.order.GhiChu = 'Người nhận: Khach · 0900000000\n' + (
            'Nhận tại nhà thuốc: Lan Yen' if pickup else 'Giao tận nơi: Dia chi')
        self.find = self.mock('app.services.employee_order_service.orders.find', return_value=self.order)
        self.lock = self.mock('app.services.employee_order_service.carts.lock_user', return_value=self.customer)
        self.mock('app.services.mobile_employee_order_service.overdue', return_value=False)
        self.award = self.mock('app.services.employee_order_service.points.award')
        self.commit = self.mock('app.extensions.db.session.commit')
        self.rollback = self.mock('app.extensions.db.session.rollback')
        self.mock('app.services.employee_order_service.detail', side_effect=lambda order_id: {
            **service.summary(self.order, self.customer), 'items': []})

    def transition(self, source, target):
        return self.client.post('/api/mobile/employee/orders/45/status', headers=self.headers,
                                json={'from_status': source, 'to_status': target})

    def test_mobile_pickup_zero_delivers_and_delivery_zero_cannot_change(self):
        self.prepare_write(state=0, method=1, pickup=False)
        self.assertEqual(self.transition(0, 3).json['code'], 'INVALID_TRANSITION')
        self.assertEqual(self.transition(0, 2).json['code'], 'INVALID_TRANSITION')
        self.commit.assert_not_called()
        self.order.GhiChu = 'Người nhận: Khach · 0900000000\nNhận tại nhà thuốc: Lan Yen'
        result = self.transition(0, 3)
        self.assertEqual(result.status_code, 200)
        self.assertEqual((self.order.TrangThaiDonHang, self.order.TrangThaiThanhToan), (3, 1))
        self.assertEqual(self.order.MaNhanVien, 42)
        self.award.assert_called_once()
        self.lock.assert_called_with(7)
        self.find.assert_any_call(45, lock=True)
        self.assertEqual(self.transition(0, 3).json['code'], 'ORDER_STATE_CHANGED')
        self.award.assert_called_once()

    def test_cod_shipping_preserves_unpaid_then_delivery_confirms_payment_once(self):
        self.prepare_write()
        self.assertEqual(self.transition(1, 2).status_code, 200)
        self.assertEqual(self.order.TrangThaiThanhToan, 0)
        self.award.assert_not_called()
        self.assertEqual(self.transition(2, 3).status_code, 200)
        self.assertEqual(self.order.TrangThaiThanhToan, 1)
        self.award.assert_called_once()
        self.assertEqual(self.transition(2, 3).json['code'], 'ORDER_STATE_CHANGED')
        self.award.assert_called_once()

    def test_qr_delivery_marks_paid_and_errors_roll_back_without_raw_details(self):
        self.prepare_write(state=2, method=1)
        self.award.side_effect = SQLAlchemyError('private financial details')
        result = self.transition(2, 3)
        self.assertEqual(result.status_code, 503)
        self.assertEqual(result.json, {'code': 'DATABASE_UNAVAILABLE'})
        self.commit.assert_not_called()
        self.rollback.assert_called()

    def test_cancel_reuses_web_refund_stock_quota_and_points_exactly_once(self):
        self.prepare_write()
        self.order.DoiDiem = True
        self.order.DuLieuHoanTra = {'version': 1, 'points': 20,
            'batches': [{'MaThuoc': 7, 'MaLo': '5', 'SoLuong': 3}],
            'promotions': [{'MaChuongTrinh': 6, 'MaThuoc': 7, 'SoLuong': 2}]}
        batch = NS(SoLuongNhap=10, SoLuongTon=7)
        quota = NS(SoLuong=5)
        self.mock('app.services.order_service.batches.find_by_id', return_value=batch)
        self.mock('app.services.order_service.promotion_items.find_by_id', return_value=quota)
        refund = self.mock('app.services.order_service.points.refund')
        result = self.client.post('/api/mobile/employee/orders/45/cancel', json={}, headers=self.headers)
        self.assertEqual(result.status_code, 200)
        self.assertEqual((batch.SoLuongTon, quota.SoLuong), (10, 7))
        self.assertEqual(refund.call_args.args[:3], (7, 20, 45))
        self.assertEqual((self.order.TrangThaiDonHang, self.order.MaNhanVien), (4, 42))
        repeated = self.client.post('/api/mobile/employee/orders/45/cancel', json={}, headers=self.headers)
        self.assertEqual(repeated.status_code, 409)
        self.assertEqual((batch.SoLuongTon, quota.SoLuong), (10, 7))
        refund.assert_called_once()

    def test_mutations_validate_payload_and_recheck_current_employee_role(self):
        self.prepare_write()
        for payload in ({'from_status': True, 'to_status': 2}, {'from_status': 1.0, 'to_status': 2},
                        {'from_status': 1, 'to_status': 2, 'TrangThaiThanhToan': 1},
                        {'from_status': 1, 'to_status': 4}):
            self.assertEqual(self.client.post('/api/mobile/employee/orders/45/status', json=payload,
                                              headers=self.headers).status_code, 400)
        self.assertEqual(self.client.post('/api/mobile/employee/orders/45/cancel', json={'owner': 7},
                                          headers=self.headers).status_code, 400)
        for role in (0, 2):
            self.user.VaiTro = role
            self.assertEqual(self.transition(1, 2).status_code, 403)
            self.assertEqual(self.client.post('/api/mobile/employee/orders/45/cancel', json={}, headers=self.headers).status_code, 403)
        self.commit.assert_not_called()

    def test_search_uses_name_phone_variants_and_escaped_bound_parameters(self):
        listing = self.mock('app.repositories.mobile_employee_order_repository.list_orders', return_value=([], 0))
        for term in ('Nguyễn An', '0901234567', '#123'):
            response = self.client.get('/api/mobile/employee/orders', query_string={'search': term}, headers=self.headers)
            self.assertEqual(response.status_code, 200)
            listing.assert_called_with((0, 1), 1, 20, term)
        for term in ('x' * 101, 'abc\x00def'):
            self.assertEqual(self.client.get('/api/mobile/employee/orders', query_string={'search': term},
                                             headers=self.headers).status_code, 400)
        with self.app.app_context():
            for term in ('Nguyễn%', '090-123', '#123'):
                session = Mock()
                session.execute.side_effect = [Mock(scalar_one=Mock(return_value=0)), Mock(all=Mock(return_value=[]))]
                with patch('app.repositories.mobile_employee_order_repository.db.session', session):
                    real_list_orders((0, 1), 1, 20, term)
                query = session.execute.call_args_list[1].args[0].compile(dialect=postgresql.dialect())
                self.assertIn('HoTen', str(query))
                self.assertNotIn(term, str(query))
                if term == '090-123':
                    self.assertIn('+8490123', query.params.values())


if __name__ == '__main__':
    unittest.main()
