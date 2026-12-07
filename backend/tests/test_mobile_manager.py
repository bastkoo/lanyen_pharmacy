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

    def test_summary_reuses_period_orders_and_current_customer_product_counts(self):
        summary = self.mock('app.services.dashboard_service.summary', return_value={
            'orders': 12, 'customers': 45, 'period': {'days': 7}})
        products = self.mock('app.services.product_service.list_products', return_value={'total': 180})
        result = self.client.get('/api/mobile/manager/dashboard/summary?days=7', headers=self.headers)
        self.assertEqual(result.status_code, 200)
        self.assertEqual(result.json['orders'], 12)
        self.assertEqual(result.json['customers'], 45)
        self.assertEqual(result.json['products'], 180)
        summary.assert_called_once_with(days=7)
        products.assert_called_once_with({'page': 1, 'per_page': 1})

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

    def test_promotion_mutations_require_manager_jwt_and_reuse_web_validation(self):
        create = self.mock('app.services.promotion_service.create_promotion', return_value={
            'MaChuongTrinh': 7, 'TenChuongTrinh': 'Fixture', 'NgayBatDau': '2026-12-01', 'NgayKetThuc': '2026-12-31'})
        path = '/api/mobile/manager/promotions'
        body = {'TenChuongTrinh': 'Fixture', 'NgayBatDau': '2026-12-01', 'NgayKetThuc': '2026-12-31'}
        self.assertEqual(self.client.post(path, json=body).status_code, 401)
        self.user.VaiTro = 1
        self.assertEqual(self.client.post(path, headers=self.headers, json=body).status_code, 403)
        create.assert_not_called()
        self.user.VaiTro = 2
        result = self.client.post(path, headers=self.headers, json=body)
        self.assertEqual(result.status_code, 201)
        self.assertIn('as_of', result.json)
        for invalid in ({**body, 'NgayKetThuc': '2026-11-01'}, {**body, 'owner': 99}, {**body, 'TenChuongTrinh': ''}):
            self.assertEqual(self.client.post(path, headers=self.headers, json=invalid).status_code, 400)
        self.assertEqual(create.call_count, 1)

    def test_promotion_item_discount_types_quantity_and_service(self):
        create = self.mock('app.services.promotion_item_service.create_item', return_value={'MaChuongTrinh': 7, 'MaThuoc': 3})
        path = '/api/mobile/manager/promotions/7/items'
        body = {'MaThuoc': 3, 'LoaiGiamGia': True, 'GiaTriGiam': 20, 'SoLuong': 10}
        result = self.client.post(path, headers=self.headers, json=body)
        self.assertEqual(result.status_code, 201)
        self.assertEqual(create.call_args.args[0], 7)
        self.assertEqual(str(create.call_args.args[1]['GiaTriGiam']), '20.00')
        for invalid in ({**body, 'GiaTriGiam': 101}, {**body, 'GiaTriGiam': 10.5},
                        {**body, 'SoLuong': -1}, {**body, 'LoaiGiamGia': 'true'},
                        {**body, 'GiaTriGiam': '10'}, {**body, 'role': 2}):
            self.assertEqual(self.client.post(path, headers=self.headers, json=invalid).status_code, 400)
        direct = {**body, 'LoaiGiamGia': False, 'GiaTriGiam': 1250.50, 'SoLuong': 0}
        self.assertEqual(self.client.post(path, headers=self.headers, json=direct).status_code, 201)
        self.assertEqual(str(create.call_args.args[1]['GiaTriGiam']), '1250.50')

    def test_promotion_reads_enrich_stock_expiry_without_recalculating_rules(self):
        from app.services import mobile_promotion_service
        facts = self.mock('app.repositories.inventory_repository.promotion_facts', return_value={3: {
            'MaThuoc': 3, 'TenThuoc': 'Fixture', 'HinhAnh': 'https://example.invalid/image.png',
            'TongSoLuongTon': 15, 'TonConHan': 12, 'HanGanNhat': '2027-01-01'}})
        with self.app.app_context():
            value = mobile_promotion_service.enrich({'items': [{'MaThuoc': 3, 'SoLuong': 5}], 'total': 1})
        self.assertEqual(value['items'][0]['TonConHan'], 12)
        self.assertEqual(value['items'][0]['SoLuong'], 5)
        self.assertEqual(value['items'][0]['HanGanNhat'], '2027-01-01')
        self.assertEqual(facts.call_args.args[0], {3})
