"""Manager JWT adapters use fixtures only; existing setup forbids real DB access."""
import unittest
from app.services import mobile_auth_service
from tests import test_mobile_employee_orders as fixtures


class MobileManagerTests(unittest.TestCase):
    mock = fixtures.MobileEmployeeOrderTests.mock

    def setUp(self):
        fixtures.MobileEmployeeOrderTests.setUp(self)
        self.user.VaiTro = 2
        with self.app.app_context():
            self.tokens = mobile_auth_service.authenticated(self.user)
        self.headers['Authorization'] = 'Bearer ' + self.tokens['access_token']

    def test_jwt_only_current_manager_and_locked_account(self):
        revenue = self.mock('app.services.dashboard_service.revenue', return_value={})
        path = '/api/mobile/manager/dashboard/revenue'
        with self.client.session_transaction() as cookie:
            cookie['user_id'] = 42
        self.assertEqual(self.client.get(path).status_code, 401)
        for role in (0, 1):
            self.user.VaiTro = role
            self.assertEqual(self.client.get(path, headers=self.headers).status_code, 403)
        self.user.VaiTro = 2
        self.user.TrangThai = True
        self.assertEqual(self.client.get(path, headers=self.headers).status_code, 403)
        revenue.assert_not_called()

    def test_revenue_periods_and_safe_headers_reuse_web(self):
        revenue = self.mock('app.services.dashboard_service.revenue', return_value={'total': '9007199254740993', 'items': []})
        for days in (7, 30, 90):
            result = self.client.get('/api/mobile/manager/dashboard/revenue?days=' + str(days), headers=self.headers)
            self.assertEqual(result.status_code, 200)
            self.assertEqual(result.json['total'], '9007199254740993')
            revenue.assert_called_with(days=days)
            self.assertEqual(result.headers['Cache-Control'], 'no-store')
            self.assertNotIn('Set-Cookie', result.headers)

    def test_inventory_preview_pagination_and_expiry_window(self):
        low = self.mock('app.services.inventory_service.summary', return_value={'items': [], 'total': 0})
        expiry = self.mock('app.services.inventory_service.expiring', return_value={'items': [], 'total': 0})
        self.assertEqual(self.client.get('/api/mobile/manager/inventory/low-stock', headers=self.headers).status_code, 200)
        low.assert_called_once_with(page=1, per_page=5, low_stock=True)
        self.assertEqual(self.client.get('/api/mobile/manager/inventory/expiring?page=2&per_page=20', headers=self.headers).status_code, 200)
        expiry.assert_called_once_with(page=2, per_page=20, days=30, status='expiring')

    def test_unknown_duplicate_invalid_queries_and_mutations_rejected(self):
        revenue = self.mock('app.services.dashboard_service.revenue')
        for query in ('days=8', 'days=7&days=30', 'owner=1', 'role=2'):
            result = self.client.get('/api/mobile/manager/dashboard/revenue?' + query, headers=self.headers)
            self.assertEqual(result.status_code, 400)
        revenue.assert_not_called()
        for query in ('page=0', 'per_page=51', 'page=1&page=2', 'days=365', 'status=expired'):
            self.assertEqual(self.client.get('/api/mobile/manager/inventory/expiring?' + query, headers=self.headers).status_code, 400)
        for path in ('dashboard/revenue', 'inventory/low-stock', 'inventory/expiring'):
            self.assertEqual(self.client.post('/api/mobile/manager/' + path, headers=self.headers, json={}).status_code, 405)

    def test_mobile_stock_enriches_images_in_one_bulk_read(self):
        self.mock('app.services.inventory_service.summary', return_value={
            'items': [{'MaThuoc': 7}, {'MaThuoc': 9}], 'total': 2})
        images = self.mock('app.repositories.inventory_repository.product_images',
                           return_value={7: 'https://example.invalid/medicine.png'})
        result = self.client.get('/api/mobile/manager/inventory/low-stock', headers=self.headers)
        self.assertEqual(result.status_code, 200)
        images.assert_called_once_with({7, 9})
        self.assertEqual(result.json['items'][0]['HinhAnh'], 'https://example.invalid/medicine.png')
        self.assertIsNone(result.json['items'][1]['HinhAnh'])
