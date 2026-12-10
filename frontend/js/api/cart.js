/** Giao tiếp Backend cho giỏ thuốc. */
import { APP_CONFIG } from '../config/app.js';
import { ApiError } from './auth.js';
import { parseJsonIntegers } from '../utils/json-integers.js';
import { withSessionRequest } from '../utils/session-requests.js';

let token = '';
/** request: Gửi yêu cầu API, đọc kết quả và chuyển lỗi cho bên gọi. */
async function request(path = '', method = 'GET', body) {
    const controller = new AbortController();
    const timeout = setTimeout(/** Callback: Thực hiện tác vụ sau thời gian chờ. */ () => controller.abort(), 20000);
    let response, data;
    try {
        response = await fetch(`${APP_CONFIG.API_BASE_URL}/cart${path}`, {
            method, credentials: 'include', cache: 'no-store', signal: controller.signal,
            headers: method === 'GET' ? {} : { 'Content-Type': 'application/json', 'X-CSRF-Token': token },
            ...(body === undefined ? {} : { body: JSON.stringify(body) })
        });
        data = parseJsonIntegers(await response.text());
    } catch { throw new ApiError('CONNECTION_FAILED'); }
    finally { clearTimeout(timeout); }
    if (typeof data.csrf_token === 'string') token = data.csrf_token;
    if (!response.ok) throw new ApiError(data.code || 'REQUEST_FAILED', response.status);
    return data;
}
/** getCart: Gọi API lấy giỏ thuốc. */
export const getCart = () => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request());
/** addCartItem: Gửi yêu cầu thêm dòng thuốc trong giỏ. */
export function addCartItem(productId, unitId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        await request();
        return request('/items', 'POST', { MaThuoc: productId, MaDonGia: unitId });
    });
}
/** removeCartItem: Gửi yêu cầu xóa dòng thuốc trong giỏ. */
export function removeCartItem(unitId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        await request();
        return request(`/items/${unitId}`, 'DELETE');
    });
}
/** updateCartItem: Gửi yêu cầu sửa dòng thuốc trong giỏ. */
export function updateCartItem(unitId, destinationId, quantity) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        await request();
        return request(`/items/${unitId}`, 'PUT', { MaDonGia: destinationId, SoLuong: quantity });
    });
}
/** quoteCart: Gửi lựa chọn giỏ để Backend tính giá trước thanh toán. */
export function quoteCart(unitIds) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        await request();
        return request('/quote', 'POST', { MaDonGia: unitIds });
    });
}
