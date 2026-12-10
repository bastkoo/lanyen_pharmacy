/** Giao tiếp Backend cho đơn hàng khách hàng. */
import { APP_CONFIG } from '../config/app.js';
import { ApiError, withAuthenticatedSession } from './auth.js';
import { parseJsonIntegers } from '../utils/json-integers.js';
import { withSessionRequest } from '../utils/session-requests.js';

/** request: Gửi yêu cầu API, đọc kết quả và chuyển lỗi cho bên gọi. */
async function request(path, method = 'GET', body, token) {
    const controller = new AbortController(), timer = setTimeout(/** Callback: Thực hiện tác vụ sau thời gian chờ. */ () => controller.abort(), 20000);
    let response, data;
    try {
        response = await fetch(`${APP_CONFIG.API_BASE_URL}/orders${path}`, {
            method, credentials: 'include', cache: 'no-store', signal: controller.signal,
            headers: method === 'GET' ? {} : { 'Content-Type': 'application/json', 'X-CSRF-Token': token },
            ...(body === undefined ? {} : { body: JSON.stringify(body) })
        });
        data = parseJsonIntegers(await response.text());
    } catch { throw new ApiError('CONNECTION_FAILED'); }
    finally { clearTimeout(timer); }
    if (!response.ok) throw new ApiError(data.code || 'REQUEST_FAILED', response.status);
    return data;
}
/** createOrder: Gửi yêu cầu tạo đơn hàng. */
export const createOrder = (values, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request('', 'POST', values, token));
/** cancelOrder: Gửi yêu cầu hủy đơn của khách hàng. */
export const cancelOrder = (id, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/${encodeURIComponent(id)}/cancel`, 'POST', {}, token));
/** getOrder: Gọi API lấy đơn hàng. */
export const getOrder = id => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/${encodeURIComponent(id)}`));
/** getOrderDetail: Gọi API lấy chi tiết đơn hàng. */
export const getOrderDetail = id => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/${encodeURIComponent(id)}/detail`));
/** getReorderOptions: Gọi API lấy thuốc có thể chọn mua lại. */
export const getReorderOptions = id => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/${encodeURIComponent(id)}/reorder`));
/** reorderOrder: Thêm các thuốc chọn mua lại từ đơn cũ vào giỏ. */
export const reorderOrder = (id, lineIds, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/${encodeURIComponent(id)}/reorder`, 'POST', { MaChiTiet: lineIds }, token));
/** quoteReorder: Lấy báo giá các dòng thuốc chọn mua lại. */
export const quoteReorder = (id, lineIds, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/${encodeURIComponent(id)}/reorder/quote`, 'POST', { MaChiTiet: lineIds }, token));
/** checkoutReorder: Tạo đơn mới từ lựa chọn mua lại. */
export const checkoutReorder = (id, values, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/${encodeURIComponent(id)}/reorder/checkout`, 'POST', values, token));
/** getOrders: Gọi API lấy danh sách đơn hàng. */
export const getOrders = (status = 'all', page = 1) => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`?${new URLSearchParams({ status, page: String(page), per_page: '10' })}`));
/** initializePayment: Yêu cầu Backend khởi tạo thanh toán cho đơn. */
export const initializePayment = (id, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/${encodeURIComponent(id)}/payment`, 'POST', undefined, token));
