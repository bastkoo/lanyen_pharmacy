"""Mobile JWT adapter and Web business rules, isolated from real DB/providers."""
import unittest
from io import BytesIO
from unittest.mock import Mock, patch

import fakeredis
from sqlalchemy.dialects import postgresql

import test_chat as fixtures
from app.services import mobile_auth_service, mobile_checkout_service
from app.repositories.mobile_chat_repository import employee_unread


class MobileChatTests(unittest.TestCase):
    mock = fixtures.ChatTests.mock
    new_thread = fixtures.ChatTests.new_thread
    add_message = fixtures.ChatTests.add_message

    def setUp(self):
        fixtures.ChatTests.setUp(self)
        self.actor.HoTen = 'Khách fixture'
        self.actor.SDT = '0900000000'
        self.app.extensions['otp_redis'] = fakeredis.FakeRedis(decode_responses=True)
        self.mock('app.repositories.mobile_chat_repository.latest_customer_thread', side_effect=lambda _: self.thread)
        self.mock('app.repositories.mobile_chat_repository.employee_unread', return_value=3)
        with self.app.app_context():
            self.tokens = mobile_auth_service.authenticated(self.actor)
        self.headers = {'Authorization': 'Bearer ' + self.tokens['access_token']}

    def post(self, path='/messages', body=None):
        return self.client.post('/api/mobile/chat' + path, json=body if body is not None else {}, headers=self.headers)

    def get(self, path):
        return self.client.get('/api/mobile/chat' + path, headers=self.headers)

    def send(self, **content):
        return self.post('/threads/1/messages' if self.actor.VaiTro == 1 else '/messages',
            dict(request_id='00000000-0000-4000-8000-000000000001', kind='text', **(content or {'text': 'Xin tư vấn'})))

    def test_jwt_only_roles_and_locked_account(self):
        self.assertEqual(self.client.get('/api/mobile/chat/messages').status_code, 401)
        bad = {'Authorization': 'Bearer ' + self.tokens['refresh_token']}
        self.assertEqual(self.client.get('/api/mobile/chat/messages', headers=bad).status_code, 401)
        self.assertEqual(self.get('/threads').status_code, 403)
        self.actor.VaiTro = 1
        self.assertEqual(self.get('/messages').status_code, 403)
        self.assertEqual(self.post('/ai', {'text': 'Xin chào'}).status_code, 403)
        self.actor.VaiTro = 2
        self.assertEqual(self.get('/threads').status_code, 403)
        self.actor.VaiTro = 0
        self.actor.TrangThai = True
        self.assertEqual(self.get('/messages').status_code, 403)

    def test_customer_send_persist_idempotent_and_ownership(self):
        first = self.send()
        self.assertEqual(first.status_code, 200)
        self.assertEqual(self.send().json, first.json)
        self.assertEqual(len(self.messages), 1)
        self.assertEqual(self.send(text='Changed').status_code, 409)
        history = self.get('/messages')
        self.assertEqual(history.json['thread']['id'], '1')
        self.assertEqual(history.json['items'][0]['text'], 'Xin tư vấn')
        self.assertEqual(history.headers['Cache-Control'], 'no-store')
        self.assertNotIn('Set-Cookie', history.headers)
        self.actor.MaNguoiDung = 99
        self.assertEqual(self.post('/offers/1/cart').status_code, 404)

    def test_claim_exclusive_send_and_finish_same_services(self):
        self.send()
        self.actor.VaiTro = 1
        self.actor.MaNguoiDung = 8
        self.assertEqual(self.get('/threads').json['items'][0]['status'], 0)
        self.assertEqual(self.send().json['code'], 'CHAT_NOT_ASSIGNED')
        self.assertEqual(self.post('/threads/1/claim').status_code, 200)
        self.assertEqual(self.send(text='Dược sĩ tư vấn').status_code, 200)
        self.actor.MaNguoiDung = 9
        self.assertEqual(self.get('/threads/1/messages').status_code, 404)
        self.assertEqual(self.post('/threads/1/claim').status_code, 404)
        self.actor.MaNguoiDung = 8
        self.assertEqual(self.get('/threads/unread').json['count'], 3)
        self.assertEqual(self.post('/threads/1/finish').json['thread']['status'], 2)
        self.assertEqual(self.get('/threads/1/messages').status_code, 404)

    def test_ai_adapter_reuses_persistent_ai_service_and_validation(self):
        answer = self.mock('app.services.ai_chat_service.answer', return_value={'messages': [], 'text': 'Xin chào', 'products': []})
        result = self.post('/ai', {'text': 'Xin chào', 'request_id': '00000000-0000-4000-8000-000000000001'})
        self.assertEqual(result.status_code, 200)
        self.assertEqual(answer.call_args.args[0], self.actor)
        self.assertEqual(self.post('/ai', {'text': ' '}).status_code, 400)
        self.assertEqual(self.post('/messages', {'kind': 'text', 'text': 'X'}).status_code, 400)
        self.assertEqual(self.get('/messages?before=1&before=2').status_code, 400)

    def test_image_upload_enforces_assignment_and_multipart_contract(self):
        upload = self.mock('app.services.chat_service.upload_image', return_value={'url': 'https://images.example/chat.png'})
        self.assertEqual(self.post('/images').status_code, 400)
        def image(path):
            return self.client.post('/api/mobile/chat' + path, headers=self.headers,
                data={'image': (BytesIO(b'isolated-fixture'), 'fixture.png')})
        self.assertEqual(image('/images').status_code, 200)
        upload.reset_mock()
        self.actor.VaiTro = 1
        self.actor.MaNguoiDung = 8
        self.assertEqual(image('/threads/1/images').status_code, 409)
        upload.assert_not_called()
        self.assertEqual(self.post('/threads/1/claim').status_code, 200)
        self.assertEqual(image('/threads/1/images').status_code, 200)
        self.actor.MaNguoiDung = 9
        self.assertEqual(image('/threads/1/images').status_code, 404)

    def test_offer_quote_checkout_bound_to_server_offer_and_request(self):
        quote = self.mock('app.services.mobile_checkout_service.quote', return_value={'code': 'CHECKOUT_QUOTED'})
        result = self.post('/offers/22/quote', {'DoiDiem': True})
        self.assertEqual(result.status_code, 200)
        quote.assert_called_with(12, {'DoiDiem': True}, offer_id=22)
        self.assertEqual(self.post('/offers/22/quote', {'DoiDiem': 'true'}).status_code, 400)
        self.assertEqual(self.post('/offers/22/quote', {'price': 1}).status_code, 400)
        create = self.mock('app.services.mobile_checkout_service.create', return_value={'MaDonHang': '1'})
        body = dict(request_id='00000000-0000-4000-8000-000000000001', HinhThucNhanHang='pickup',
                    PhuongThucThanhToan=0, TongThanhToan='1000')
        self.assertEqual(self.post('/offers/22/checkout', body).status_code, 201)
        self.assertEqual(create.call_args.kwargs, {'offer_id': 22})
        self.assertNotIn('MaDonGia', create.call_args.args[1])
        self.assertEqual(self.post('/offers/22/checkout', {**body, 'MaDonGia': [1]}).status_code, 400)

    def test_mobile_offer_fingerprint_cannot_reuse_request_for_other_offer(self):
        create = self.mock('app.services.order_service.create', return_value={})
        body = dict(request_id='00000000-0000-4000-8000-000000000001', HinhThucNhanHang='pickup', TongThanhToan='1000')
        mobile_checkout_service.create(self.actor, body, offer_id=20)
        first = create.call_args.kwargs
        mobile_checkout_service.create(self.actor, body, offer_id=21)
        second = create.call_args.kwargs
        self.assertEqual(first['offer_id'], 20)
        self.assertEqual(first['mobile_request']['id'], second['mobile_request']['id'])
        self.assertNotEqual(first['mobile_request']['hash'], second['mobile_request']['hash'])

    def test_count_sql_scopes_only_pending_and_assigned_pharmacist_chats(self):
        with self.app.app_context():
            session = Mock()
            session.execute.return_value.scalar_one.return_value = 2
            with patch('app.repositories.mobile_chat_repository.db.session', session):
                self.assertEqual(employee_unread(8), 2)
            sql = str(session.execute.call_args.args[0].compile(dialect=postgresql.dialect(), compile_kwargs={'literal_binds': True}))
            for fragment in ('DUOC_SI', '"MaNhanVien" = 8', '"DaDoc" IS false', '"NguoiGui"'):
                self.assertIn(fragment, sql)
            session.commit.assert_not_called()

    def test_customer_send_product_card_with_text(self):
        response = self.post('/messages', {
            'request_id': '00000000-0000-4000-8000-000000000002',
            'kind': 'product',
            'text': 'Tôi cần tư vấn sản phẩm này',
            'items': [{'MaThuoc': 7, 'MaDonGia': 3, 'SoLuong': 1}],
        })
        self.assertEqual(response.status_code, 200)
        message = response.json['message']
        self.assertEqual(message['kind'], 'product')
        self.assertEqual(message['text'], 'Tôi cần tư vấn sản phẩm này')
        self.assertEqual(len(message['items']), 1)
