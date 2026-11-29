"""Account endpoints use JWT ownership and isolated service fixtures only."""
import io
import unittest
from types import SimpleNamespace as NS
from unittest.mock import patch

import fakeredis
from app import create_app
from app.services import mobile_auth_service
from app.services.address_service import AddressError


class MobileAccountTests(unittest.TestCase):
    def setUp(self):
        self.app = create_app({
            'TESTING': True, 'SECRET_KEY': 'account-fixture-secret-' * 3,
            'SQLALCHEMY_DATABASE_URI': 'postgresql+psycopg://unused:unused@localhost/unused',
            'APP_ENV': 'development', 'SESSION_COOKIE_SECURE': False,
            'MOBILE_AUTH_ALLOWED_ORIGINS': ['http://127.0.0.1:5510'],
        })
        self.app.extensions['otp_redis'] = fakeredis.FakeRedis(decode_responses=True)
        self.user = NS(MaNguoiDung=42, HoTen='An', SDT='+84901234567',
                       VaiTro=0, TrangThai=False, Email=None, AnhDaiDien=None)
        self.mock('sqlalchemy.engine.Engine.connect', side_effect=AssertionError('Real DB forbidden'))
        self.mock('app.services.auth_service.users.find_by_id', return_value=self.user)
        with self.app.app_context():
            token = mobile_auth_service.authenticated(self.user)['access_token']
        self.headers = {'Authorization': 'Bearer ' + token, 'Origin': 'http://127.0.0.1:5510'}
        self.client = self.app.test_client()
        self.values = {'TinhThanh': 'Hue', 'PhuongXa': 'Vi Da', 'DiaChiCuThe': '126 Van An'}

    def mock(self, path, **kwargs):
        p = patch(path, **kwargs)
        self.addCleanup(p.stop)
        return p.start()

    def test_all_personal_roles_read_jwt_owner_without_cookie(self):
        points = self.mock('app.services.points_service.list_points', return_value={'balance': 9007199254740993})
        with self.client.session_transaction() as cookie:
            cookie['user_id'] = 999
        for role in (0, 1, 2):
            self.user.VaiTro = role
            result = self.client.get('/api/mobile/account', headers=self.headers)
            self.assertEqual(result.status_code, 200)
            self.assertEqual(result.json['balance'], '9007199254740993')
            self.assertEqual(result.json['user']['MaNguoiDung'], 42)
            self.assertEqual(result.headers['Cache-Control'], 'no-store')
            self.assertNotIn('Set-Cookie', result.headers)
            points.assert_called_with(42, 1, 1)
        self.assertEqual(self.client.get('/api/mobile/account').status_code, 401)
        self.assertEqual(self.client.get('/api/mobile/account?owner=999', headers=self.headers).status_code, 400)
        self.user.VaiTro = 3
        self.assertEqual(self.client.get('/api/mobile/account', headers=self.headers).status_code, 403)

    def test_profile_only_accepts_name_avatar_and_uses_jwt_owner(self):
        save = self.mock('app.services.auth_service.update_profile', return_value={'MaNguoiDung': 42, 'HoTen': 'New'})
        for role in (0, 1, 2):
            self.user.VaiTro = role
            result = self.client.post('/api/mobile/account/profile', headers=self.headers,
                                      json={'HoTen': ' New ', 'AnhDaiDien': None})
            self.assertEqual(result.status_code, 200)
            save.assert_called_with(42, {'HoTen': 'New', 'AnhDaiDien': None})
        for injected in ({'VaiTro': 2}, {'MaNguoiDung': 999}, {'SDT': '+84999999999'}):
            result = self.client.post('/api/mobile/account/profile', headers=self.headers,
                                      json={'HoTen': 'New', 'AnhDaiDien': None, **injected})
            self.assertEqual(result.status_code, 400)

    def test_address_crud_passes_owner_and_rejects_injected_owner(self):
        listing = self.mock('app.services.address_service.list_addresses', return_value=[{'MaDiaChi': 9007199254740993}])
        create = self.mock('app.services.address_service.create_address', return_value={})
        update = self.mock('app.services.address_service.update_address', return_value={})
        delete = self.mock('app.services.address_service.delete_address')
        primary = self.mock('app.services.address_service.make_primary')
        for role in (0, 1, 2):
            self.user.VaiTro = role
            result = self.client.get('/api/mobile/account/addresses', headers=self.headers)
            self.assertEqual(result.status_code, 200)
            self.assertEqual(result.json['items'][0]['MaDiaChi'], '9007199254740993')
            listing.assert_called_with(42)
            self.assertEqual(self.client.post('/api/mobile/account/addresses', headers=self.headers, json=self.values).status_code, 200)
            create.assert_called_with(42, self.values)
            self.assertEqual(self.client.post('/api/mobile/account/addresses/17/update', headers=self.headers, json=self.values).status_code, 200)
            update.assert_called_with(42, 17, self.values)
            for suffix, operation in (('delete', delete), ('primary', primary)):
                self.assertEqual(self.client.post('/api/mobile/account/addresses/17/' + suffix, headers=self.headers, json={}).status_code, 200)
                operation.assert_called_with(42, 17)
        self.assertEqual(self.client.post('/api/mobile/account/addresses', headers=self.headers,
                                         json={**self.values, 'MaNguoiDung': 999}).status_code, 400)
        update.side_effect = AddressError('ADDRESS_NOT_FOUND', 404)
        self.assertEqual(self.client.post('/api/mobile/account/addresses/99/update', headers=self.headers, json=self.values).status_code, 404)

    def test_avatar_multipart_reuses_uploader_and_rejects_extra_fields(self):
        upload = self.mock('app.controllers.upload_controller.upload_avatar_image', return_value={'url': 'https://images.example/avatar.png'})
        result = self.client.post('/api/mobile/account/avatar', headers=self.headers,
            data={'image': (io.BytesIO(b'isolated upload fixture'), 'avatar.png')})
        self.assertEqual(result.status_code, 200)
        self.assertEqual(result.json['code'], 'UPLOAD_SUCCESS')
        self.assertEqual(upload.call_count, 1)
        self.assertEqual(self.client.post('/api/mobile/account/avatar', headers=self.headers, json={}).status_code, 400)
        self.assertEqual(self.client.post('/api/mobile/account/avatar', headers=self.headers,
            data={'owner': '999', 'image': (io.BytesIO(b'fixture'), 'avatar.png')}).status_code, 400)
        self.assertEqual(upload.call_count, 1)

    def test_staff_personal_cart_checkout_rewards_keep_owner(self):
        cart = self.mock('app.services.cart_service.get_cart', return_value={'items': []})
        addresses = self.mock('app.services.address_service.list_addresses', return_value=[])
        rewards = self.mock('app.services.mobile_rewards_service.read', return_value={})
        for role in (1, 2):
            self.user.VaiTro = role
            self.assertEqual(self.client.get('/api/mobile/cart', headers=self.headers).status_code, 200)
            cart.assert_called_with(owner_id=42, mobile=True)
            self.assertEqual(self.client.get('/api/mobile/checkout/addresses', headers=self.headers).status_code, 200)
            addresses.assert_called_with(42)
            self.assertEqual(self.client.get('/api/mobile/rewards', headers=self.headers).status_code, 200)
            rewards.assert_called_with(42, 1)
