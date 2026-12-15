import test from 'node:test';
import assert from 'node:assert/strict';
import { validatePromotion, validatePromotionItem, promotionStatus, sortPromotions, formatPromotionDiscount, summarizePromotionStock, formatNearExpiryText } from '../../frontend/js/utils/promotion-validation.js';
globalThis.location = { protocol: 'http:', hostname: 'localhost' };
const api = await import('../../frontend/js/api/promotions.js');

test('promotion dates, name lengths and inclusive Vietnam calendar status', () => {
    const value = { TenChuongTrinh: '  Khuyến mãi  ', NgayBatDau: '2026-11-15', NgayKetThuc: '2026-11-15' };
    assert.deepEqual(validatePromotion(value).errors, {}); assert.equal(validatePromotion(value).data.TenChuongTrinh, 'Khuyến mãi');
    assert.equal(promotionStatus(value, '2026-11-14'), 'upcoming'); assert.equal(promotionStatus(value, '2026-11-15'), 'active'); assert.equal(promotionStatus(value, '2026-11-16'), 'ended');
    for (const name of ['', ' \t', 'a\0b', 'a'.repeat(256), null]) assert.ok(validatePromotion({ ...value, TenChuongTrinh: name }).errors.TenChuongTrinh);
    assert.equal(validatePromotion({ ...value, TenChuongTrinh: '💊'.repeat(255) }).errors.TenChuongTrinh, undefined);
    for (const date of ['2026-02-29', '2026-11-31', '2026-1-01']) assert.ok(validatePromotion({ ...value, NgayBatDau: date }).errors.NgayBatDau);
    assert.ok(validatePromotion({ ...value, NgayKetThuc: '2026-11-14' }).errors.NgayKetThuc);
});
test('item validation matches both discounts, exact decimals, create positive and edit zero quantity', () => {
    const value = { MaThuoc: '3', LoaiGiamGia: 'true', GiaTriGiam: '10', SoLuong: '100', MaChuongTrinh: 999 };
    assert.deepEqual(validatePromotionItem(value).data, { MaThuoc: 3, LoaiGiamGia: true, GiaTriGiam: 10, SoLuong: 100 });
    for (const price of ['0', '101', '10.5', '1e2', '', '-1', '10.00']) assert.ok(validatePromotionItem({ ...value, GiaTriGiam: price }).errors.GiaTriGiam);
    for (const price of ['0', '1.25', '9999999999.99']) assert.equal(validatePromotionItem({ ...value, LoaiGiamGia: 'false', GiaTriGiam: price }).errors.GiaTriGiam, undefined);
    for (const price of ['1.005', '10000000000', '1,25', '-1', 'NaN', 'Infinity']) assert.ok(validatePromotionItem({ ...value, LoaiGiamGia: 'false', GiaTriGiam: price }).errors.GiaTriGiam);
    for (const quantity of ['0', '-1', '1.5', '1e2', '2147483648', true]) assert.ok(validatePromotionItem({ ...value, SoLuong: quantity }).errors.SoLuong);
    assert.equal(validatePromotionItem({ ...value, SoLuong: '0' }, { create: false, quantityEditable: true }).data.SoLuong, 0);
    assert.deepEqual(Object.keys(validatePromotionItem(value, { create: false, quantityEditable: true }).data).sort(), ['LoaiGiamGia', 'GiaTriGiam', 'SoLuong'].sort());
});
test('discount display uses real Decimal response and never computes a final selling price', () => {
    assert.equal(formatPromotionDiscount({ LoaiGiamGia: true, GiaTriGiam: '15.00' }), '15%');
    assert.match(formatPromotionDiscount({ LoaiGiamGia: false, GiaTriGiam: '1000.25' }), /1\.000,25/);
    assert.match(formatPromotionDiscount({ LoaiGiamGia: false, GiaTriGiam: '0.00' }), /0/);
    assert.throws(() => formatPromotionDiscount({ LoaiGiamGia: true, GiaTriGiam: '1.50' }));
});
test('ten promotion APIs preserve exact composite paths and shared session/CSRF', async () => {
    const calls = []; globalThis.fetch = async (url, options) => { calls.push({ url, options }); return { ok: true, text: async () => JSON.stringify({ csrf_token: 'promotions-csrf' }) }; };
    await api.getPromotions({ page: 2, per_page: 100 }); await api.getPromotion(7);
    const program = { TenChuongTrinh: 'KM', NgayBatDau: '2026-01-01', NgayKetThuc: '2026-01-01' };
    await api.createPromotion(program); await api.updatePromotion(7, program); await api.deletePromotion(7);
    await api.getPromotionItems(7, { page: 1, per_page: 100 }); await api.getPromotionItem(7, 3);
    await api.createPromotionItem(7, { MaThuoc: 3, LoaiGiamGia: false, GiaTriGiam: 1000.25, SoLuong: 10 }); await api.updatePromotionItem(7, 3, { LoaiGiamGia: true, GiaTriGiam: 15, SoLuong: 20 }); await api.deletePromotionItem(7, 3);
    const manager = calls.filter(call => call.url.includes('/manager/')); assert.equal(manager.length, 10);
    assert.ok(manager[0].url.endsWith('/promotions?page=2&per_page=100')); assert.ok(manager[6].url.endsWith('/promotions/7/items/3'));
    for (const call of calls) assert.equal(call.options.credentials, 'include');
    for (const call of manager.filter(call => call.options.method !== 'GET')) assert.equal(call.options.headers['X-CSRF-Token'], 'promotions-csrf');
    assert.deepEqual(JSON.parse(manager[8].options.body), { LoaiGiamGia: true, GiaTriGiam: 15, SoLuong: 20 });
});
test('promotion stock summary aggregates usable stock and prioritizes batches expiring within 5 months (150 days)', () => {
    const asOf = '2026-12-15';
    const batches = [
        { MaThuoc: 1, TenThuoc: 'Thuốc xa hạn', MaVach: '001', SoLuongTon: 80, HanSuDung: '2027-10-01' },
        { MaThuoc: 2, TenThuoc: 'Thuốc cận hạn 45 ngày', MaVach: '002', SoLuongTon: 30, HanSuDung: '2027-01-29' },
        { MaThuoc: 2, TenThuoc: 'Thuốc cận hạn 45 ngày', MaVach: '002', SoLuongTon: 120, HanSuDung: '2028-01-01' },
        { MaThuoc: 3, TenThuoc: 'Thuốc 2 lô cận hạn', MaVach: '003', SoLuongTon: 10, HanSuDung: '2027-01-04' },
        { MaThuoc: 3, TenThuoc: 'Thuốc 2 lô cận hạn', MaVach: '003', SoLuongTon: 25, HanSuDung: '2027-03-15' },
        { MaThuoc: 4, TenThuoc: 'Thuốc hết hạn hôm nay', MaVach: '004', SoLuongTon: 5, HanSuDung: '2026-12-15' },
        { MaThuoc: 5, TenThuoc: 'Thuốc đã hết hạn', MaVach: '005', SoLuongTon: 99, HanSuDung: '2026-12-14' }
    ];
    const { map, priorityIds } = summarizePromotionStock(batches, asOf, 150);
    assert.deepEqual(priorityIds, [4, 3, 2]);
    assert.equal(map.get(1).usableStock, 80);
    assert.equal(map.get(1).expiringTotal, 0);
    assert.equal(formatNearExpiryText(map.get(1)), '');
    assert.equal(map.get(2).usableStock, 150);
    assert.equal(map.get(2).expiringTotal, 30);
    assert.equal(formatNearExpiryText(map.get(2)), 'Có 30 sản phẩm còn 45 ngày hết hạn');
    assert.equal(map.get(3).usableStock, 35);
    assert.equal(map.get(3).expiringTotal, 35);
    assert.equal(formatNearExpiryText(map.get(3)), 'Có 10 sản phẩm còn 20 ngày hết hạn (tổng 35 sắp hết hạn trong 5 tháng)');
    assert.equal(formatNearExpiryText(map.get(4)), 'Có 5 sản phẩm hết hạn hôm nay');
    assert.equal(map.has(5), false);
});
test('sortPromotions prioritizes active -> upcoming -> ended with larger dates first', () => {
    const today = '2026-12-15';
    const list = [
        { MaChuongTrinh: 1, TenChuongTrinh: 'Ended old', NgayBatDau: '2026-01-29', NgayKetThuc: '2026-02-10' },
        { MaChuongTrinh: 2, TenChuongTrinh: 'Upcoming 2027', NgayBatDau: '2027-01-01', NgayKetThuc: '2027-01-20' },
        { MaChuongTrinh: 3, TenChuongTrinh: 'Active older start', NgayBatDau: '2026-12-01', NgayKetThuc: '2026-12-31' },
        { MaChuongTrinh: 4, TenChuongTrinh: 'Ended newer', NgayBatDau: '2026-12-01', NgayKetThuc: '2026-12-14' },
        { MaChuongTrinh: 5, TenChuongTrinh: 'Upcoming 2026', NgayBatDau: '2026-12-16', NgayKetThuc: '2026-12-25' },
        { MaChuongTrinh: 6, TenChuongTrinh: 'Active newer start', NgayBatDau: '2026-12-10', NgayKetThuc: '2026-12-18' }
    ];
    assert.deepEqual(sortPromotions(list, today).map(item => item.MaChuongTrinh), [6, 3, 2, 5, 4, 1]);
});
