"""Giỏ JWT: kiểm tra chủ giỏ, CORS và tái sử dụng nghiệp vụ, không ghi DB thật."""
import unittest
import time
from types import SimpleNamespace as NS
from unittest.mock import patch

import fakeredis
from sqlalchemy.exc import SQLAlchemyError
from app import create_app
from app.services import mobile_auth_service
from app.services.otp_service import AuthError


class MobileCartTests(unittest.TestCase):
    def setUp(self):
        self.app = create_app({
            'TESTING': True, 'SECRET_KEY': 'mobile-cart-test-' * 3,
            'SQLALCHEMY_DATABASE_URI': 'postgresql+psycopg://unused:unused@localhost/unused',
            'APP_ENV': 'development', 'OTP_DEV_ENABLED': True, 'SESSION_COOKIE_SECURE': False,
            'AUTH_ALLOWED_ORIGINS': ['https://shop.example'],
            'MOBILE_AUTH_ALLOWED_ORIGINS': ['http://127.0.0.1:5510'],
        })
        self.app.extensions['otp_redis'] = fakeredis.FakeRedis(decode_responses=True)
        self.user = NS(MaNguoiDung=42, HoTen='An', VaiTro=0, TrangThai=False,
                       SDT='+84901234567', Email=None, AnhDaiDien=None)
        self.mock('sqlalchemy.engine.Engine.connect', side_effect=AssertionError('Real DB forbidden'))
        self.mock('app.services.cart_service.db.session.flush')
        self.commit = self.mock('app.services.cart_service.db.session.commit')
        self.mock('app.services.cart_service.products.find_by_id', return_value=NS(NgungSuDung=False))
        self.mock('app.services.auth_service.users.find_by_id', return_value=self.user)
        with self.app.app_context():
            self.tokens = mobile_auth_service.authenticated(self.user)
        self.client = self.app.test_client()
        self.headers = {'Authorization': 'Bearer ' + self.tokens['access_token'], 'Origin': 'http://127.0.0.1:5510'}

    def mock(self, path, **kwargs):
        patcher = patch(path, **kwargs)
        result = patcher.start()
        self.addCleanup(patcher.stop)
        return result

    def test_get_uses_jwt_owner_not_cookie_and_does_not_write_session(self):
        with self.client.session_transaction() as cookie:
            cookie['user_id'] = 999
        self.mock('app.services.cart_service.owner', side_effect=AssertionError('Web owner forbidden'))
        items = self.mock('app.services.cart_service.carts.list_items', return_value=[])
        self.mock('app.services.cart_service.carts.catalog_details', return_value={})
        response = self.client.get('/api/mobile/cart', headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertTrue(response.json['authenticated'])
        self.assertEqual(response.json['items'], [])
        items.assert_called_once_with(42)
        self.assertNotIn('Set-Cookie', response.headers)
        self.assertEqual(response.headers['Access-Control-Allow-Origin'], 'http://127.0.0.1:5510')

    def test_add_delegates_stock_consultation_and_owner_to_existing_service(self):
        add = self.mock('app.services.cart_service.add_database')
        response = self.client.post('/api/mobile/cart/items', headers=self.headers, json={'MaThuoc': 7, 'MaDonGia': 8})
        self.assertEqual(response.json, {'code': 'CART_ITEM_ADDED'})
        add.assert_called_once_with(42, [(7, 8, 1)], check_stock=True)
        self.assertNotIn('Set-Cookie', response.headers)

    def test_rejects_invalid_payload_foreign_owner_and_service_errors(self):
        add = self.mock('app.services.cart_service.add_database')
        for body in ({'MaThuoc': 7}, {'MaThuoc': 7, 'MaDonGia': 8, 'MaNguoiDung': 999},
                     {'MaThuoc': 7, 'MaDonGia': True}, {'MaThuoc': 7, 'MaDonGia': 0}):
            self.assertEqual(self.client.post('/api/mobile/cart/items', headers=self.headers, json=body).status_code, 400)
        add.assert_not_called()
        self.mock('app.services.cart_service.db.session.rollback')
        for code in ('OUT_OF_STOCK', 'CONSULTATION_REQUIRED'):
            add.side_effect = AuthError(code, 409)
            result = self.client.post('/api/mobile/cart/items', headers=self.headers, json={'MaThuoc': 7, 'MaDonGia': 8})
            self.assertEqual(result.status_code, 409)
            self.assertEqual(result.json['code'], code)

    def test_bearer_customer_required_and_preflight_does_not_authenticate(self):
        add = self.mock('app.services.cart_service.add_database')
        self.assertEqual(self.client.get('/api/mobile/cart').status_code, 401)
        self.assertEqual(self.client.get('/api/mobile/cart', headers={'Authorization': 'Bearer invalid'}).status_code, 401)
        self.assertEqual(self.client.get('/api/mobile/cart', headers={'Authorization': 'Bearer ' + self.tokens['refresh_token']}).status_code, 401)
        self.user.VaiTro = 3
        self.assertEqual(self.client.post('/api/mobile/cart/items', headers=self.headers, json={'MaThuoc': 7, 'MaDonGia': 8}).status_code, 403)
        add.assert_not_called()
        response = self.client.options('/api/mobile/cart/items', headers={'Origin': 'http://127.0.0.1:5510',
            'Access-Control-Request-Method': 'POST', 'Access-Control-Request-Headers': 'Authorization, Content-Type'})
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.headers['Access-Control-Allow-Headers'], 'Content-Type, Authorization')

    def batch(self):
        return {'merge_id': 'a' * 32, 'created_at': int(time.time()),
                'items': [{'MaThuoc': 7, 'MaDonGia': 8, 'SoLuong': 3}]}

    def test_guest_quote_ignores_web_cookie_is_read_only_and_uses_points_rule(self):
        with self.client.session_transaction() as cookie:
            cookie['user_id'] = 999
        self.mock('app.services.cart_service.owner', side_effect=AssertionError('Web session forbidden'))
        self.mock('app.services.cart_service.carts.list_items', side_effect=AssertionError('Guest cannot read account cart'))
        self.mock('app.services.cart_service.db.session.commit', side_effect=AssertionError('Quote cannot write'))
        product = NS(TenThuoc='Vitamin', PhanLoai=False, QuyCachDongGoi='Hộp 10 vỉ', HinhAnh='')
        unit = NS(MaThuoc=7, MaDonGia=8, DonViTinh='Hộp', GiaBan=2000, SoLuongQuyDoi=1)
        self.mock('app.services.cart_service.carts.catalog_details', return_value={(7, 8): (product, unit)})
        self.mock('app.services.cart_service.units.public_units', return_value=[unit])
        self.mock('app.services.cart_service.usable_stock', return_value={7: 10})
        self.mock('app.services.cart_service.promotion_items.active_for_products', return_value=[])
        response = self.client.post('/api/mobile/cart/quote', json={'items': self.batch()['items']}, headers={'Origin': 'http://127.0.0.1:5510'})
        self.assertEqual(response.status_code, 200)
        self.assertFalse(response.json['authenticated'])
        self.assertEqual(response.json['total'], '6000')
        self.assertEqual(response.json['estimated_points'], '6')
        self.assertNotIn('Set-Cookie', response.headers)
        detail = NS(MaChuongTrinh=1, MaThuoc=7, SoLuong=2, LoaiGiamGia=True, GiaTriGiam=10)
        program = NS(MaChuongTrinh=1, TenChuongTrinh='Ưu đãi kiểm thử')
        self.mock('app.services.cart_service.promotion_items.active_for_products', return_value=[(detail, program)])
        response = self.client.post('/api/mobile/cart/quote', json={'items': self.batch()['items']})
        self.assertEqual(response.json['total'], '5600')
        self.assertEqual(response.json['estimated_points'], '5')
        self.assertEqual(response.json['items'][0]['SoLuongKhuyenMai'], 2)
        product.PhanLoai = True
        response = self.client.post('/api/mobile/cart/quote', json={'items': self.batch()['items']})
        self.assertIsNone(response.json['items'][0]['GiaBan'])
        self.assertIsNone(response.json['items'][0]['ThanhTien'])

        # Cùng sản phẩm đã có trong giỏ tài khoản phải có giá, kể cả PhanLoai=true.
        self.mock('app.services.cart_service.carts.list_items', return_value=[
            NS(MaThuoc=7, MaDonGia=8, SoLuong=3),
        ])
        for response in (
            self.client.get('/api/mobile/cart', headers=self.headers),
            self.client.post('/api/mobile/cart/quote', headers=self.headers,
                             json={'items': self.batch()['items']}),
        ):
            self.assertEqual(response.status_code, 200)
            self.assertEqual(response.json['total'], '5600')
            self.assertEqual(response.json['estimated_points'], '5')
            self.assertTrue(response.json['items'][0]['PhanLoai'])
            self.assertEqual(response.json['items'][0]['GiaBan'], '1800')
            self.assertEqual(response.json['items'][0]['ThanhTien'], '5600')
            self.assertEqual(response.json['items'][0]['DonViGia'][0]['GiaBan'], 2000)

    def test_account_quote_uses_saved_quantities_and_jwt_owner(self):
        read = self.mock('app.services.cart_service.get_cart', return_value={'code': 'CART_LISTED'})
        response = self.client.post('/api/mobile/cart/quote', headers=self.headers, json={'items': self.batch()['items']})
        self.assertEqual(response.status_code, 200)
        read.assert_called_once_with(selected_ids={8}, owner_id=42, mobile=True)

    def test_service_edit_and_remove_use_explicit_owner_without_web_session(self):
        from app.services import cart_service
        source = NS(MaThuoc=7, MaDonGia=8, SoLuong=1)
        self.mock('app.services.cart_service.owner', side_effect=AssertionError('Web session forbidden'))
        self.mock('app.services.cart_service.carts.lock_user', return_value=self.user)
        owned = self.mock('app.services.cart_service.carts.list_items', return_value=[source])
        self.mock('app.services.cart_service.units.find_by_id', return_value=NS(GiaBan=2000, SoLuongQuyDoi=1))
        self.mock('app.services.cart_service.usable_stock', return_value={7: 10})
        authorize = self.mock('app.services.consultation_service.require_authorization')
        self.mock('app.services.cart_service.db.session.commit')
        remove = self.mock('app.services.cart_service.carts.remove')
        with self.app.app_context():
            cart_service.update_item(8, 8, 3, owner_id=42)
            self.assertEqual(source.SoLuong, 3)
            owned.assert_called_with(42)
            authorize.assert_called_once_with(42, [(7, 8)])
            cart_service.remove_item(8, owner_id=42)
            remove.assert_called_once_with(source)
            owned.return_value = []
            cart_service.remove_item(8, owner_id=43)
            owned.assert_called_with(43)
            self.assertEqual(remove.call_count, 1)

    def test_update_delete_require_jwt_and_cannot_accept_an_owner(self):
        update = self.mock('app.services.cart_service.update_item', return_value={'code': 'CART_ITEM_UPDATED'})
        remove = self.mock('app.services.cart_service.remove_item', return_value={'code': 'CART_ITEM_REMOVED'})
        data = {'MaDonGia': 8, 'DonViMoi': 9, 'SoLuong': 2}
        self.assertEqual(self.client.post('/api/mobile/cart/items/update', json=data).status_code, 401)
        self.assertEqual(self.client.post('/api/mobile/cart/items/update', headers=self.headers, json={**data, 'MaNguoiDung': 999}).status_code, 400)
        self.assertEqual(self.client.post('/api/mobile/cart/items/update', headers=self.headers, json={**data, 'SoLuong': 0}).status_code, 400)
        self.assertEqual(self.client.post('/api/mobile/cart/items/update', headers=self.headers, json=data).status_code, 200)
        update.assert_called_once_with(8, 9, 2, owner_id=42)
        self.assertEqual(self.client.post('/api/mobile/cart/items/remove', headers=self.headers, json={'MaDonGia': 8}).status_code, 200)
        remove.assert_called_once_with(8, owner_id=42)

    def test_merge_is_authenticated_and_repeated_receipt_does_not_add_twice(self):
        add = self.mock('app.services.cart_service.add_database')
        data = self.batch()
        self.assertEqual(self.client.post('/api/mobile/cart/merge', json=data).status_code, 401)
        for _ in range(2):
            response = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
            self.assertEqual(response.json, {'code': 'CART_MERGED'})
        add.assert_called_once_with(42, [(7, 8, 3)], check_stock=True, commit=False)
        self.commit.assert_called_once()
        self.assertNotIn('Set-Cookie', response.headers)
        self.assertEqual(response.headers['Access-Control-Allow-Origin'], 'http://127.0.0.1:5510')

    def test_pending_receipt_or_changed_payload_never_replays_write(self):
        add = self.mock('app.services.cart_service.add_database')
        data = self.batch()
        response = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
        self.assertEqual(response.status_code, 200)
        data['items'][0]['SoLuong'] = 9
        self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data).json['code'], 'CART_MERGE_PENDING')
        key = 'mobile:cart-merge:42:' + data['merge_id']
        self.app.extensions['otp_redis'].set(key, 'pending:unknown')
        self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data).status_code, 409)
        self.assertEqual(add.call_count, 1)

    def test_merge_validates_quantities_expiry_and_foreign_owner(self):
        add = self.mock('app.services.cart_service.add_database')
        data = self.batch()
        for changes in ({'owner': 999}, {'merge_id': 'invalid'}, {'items': []},
                        {'items': [{'MaThuoc': 7, 'MaDonGia': 8, 'SoLuong': -1}]}):
            self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json={**data, **changes}).status_code, 400)
        data['created_at'] -= 8 * 86400
        self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data).json['code'], 'CART_MERGE_EXPIRED')
        add.assert_not_called()

    def test_rejected_stock_rolls_back_before_retry(self):
        add = self.mock('app.services.cart_service.add_database', side_effect=AuthError('OUT_OF_STOCK', 409))
        rollback = self.mock('app.services.cart_service.db.session.rollback')
        data = self.batch()
        response = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
        self.assertEqual(response.json['code'], 'OUT_OF_STOCK')
        self.assertTrue(rollback.called)
        self.assertIsNone(self.app.extensions['otp_redis'].get('mobile:cart-merge:42:' + data['merge_id']))
        add.side_effect = None
        self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data).status_code, 200)

    def test_database_failure_before_commit_can_retry_same_batch(self):
        add = self.mock('app.services.cart_service.add_database')
        flush = self.mock('app.services.cart_service.db.session.flush',
                          side_effect=SQLAlchemyError('isolated pre-commit failure'))
        rollback = self.mock('app.services.cart_service.db.session.rollback')
        data = self.batch()
        key = 'mobile:cart-merge:42:' + data['merge_id']
        result = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
        self.assertEqual(result.json['code'], 'DATABASE_UNAVAILABLE')
        self.assertTrue(rollback.called)
        self.commit.assert_not_called()
        self.assertIsNone(self.app.extensions['otp_redis'].get(key))
        flush.side_effect = None
        result = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
        self.assertEqual(result.json['code'], 'CART_MERGED')
        self.commit.assert_called_once()
        self.assertEqual(add.call_count, 2)
        self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers,
                                          json=data).json['code'], 'CART_MERGED')
        self.assertEqual(add.call_count, 2)

    def test_uncertain_commit_keeps_pending_and_never_replays_write(self):
        add = self.mock('app.services.cart_service.add_database')
        self.mock('app.services.cart_service.db.session.rollback')
        self.commit.side_effect = SQLAlchemyError('isolated uncertain commit')
        data = self.batch()
        result = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
        self.assertEqual(result.json['code'], 'DATABASE_UNAVAILABLE')
        self.commit.side_effect = None
        result = self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data)
        self.assertEqual(result.json['code'], 'CART_MERGE_PENDING')
        add.assert_called_once()

    def test_failure_to_save_receipt_after_commit_does_not_allow_double_add(self):
        from redis import RedisError
        cache = self.app.extensions['otp_redis']
        real_set = cache.set
        def fail_done(key, value, **kwargs):
            if value.startswith('done:'):
                raise RedisError('isolated receipt failure')
            return real_set(key, value, **kwargs)
        add = self.mock('app.services.cart_service.add_database')
        data = self.batch()
        with patch.object(cache, 'set', side_effect=fail_done):
            self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data).json['code'], 'CART_MERGE_PENDING')
        self.assertEqual(self.client.post('/api/mobile/cart/merge', headers=self.headers, json=data).json['code'], 'CART_MERGE_PENDING')
        add.assert_called_once()


if __name__ == '__main__':
    unittest.main()
