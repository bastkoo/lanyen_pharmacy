/** Giao tiếp Backend cho xử lý đơn hàng, đổi trả và bán tại quầy. */
import { APP_CONFIG } from '../config/app.js';
import { ApiError, withAuthenticatedSession } from './auth.js';
import { parseJsonIntegers } from '../utils/json-integers.js';
import { withSessionRequest } from '../utils/session-requests.js';

/** request: Gửi yêu cầu API, đọc kết quả và chuyển lỗi cho bên gọi. */
async function request(path, method = 'GET', body, token) {
    const controller = new AbortController(), timer = setTimeout(/** Callback: Thực hiện tác vụ sau thời gian chờ. */ () => controller.abort(), 20000);
    let response, data;
    try {
        response = await fetch(`${APP_CONFIG.API_BASE_URL}/employee/orders${path}`, {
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
/** listEmployeeOrders: Lấy danh sách đơn nhân viên được phép xử lý theo bộ lọc. */
export const listEmployeeOrders = (status, search, page) => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`?${new URLSearchParams({ status, search, page: String(page), per_page: '20' })}`));
/** getEmployeeOrder: Gọi API lấy chi tiết đơn cho nhân viên. */
export const getEmployeeOrder = id => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/${encodeURIComponent(id)}`));
/** getEmployeePendingCount: Gọi API lấy số đơn chờ xử lý. */
export const getEmployeePendingCount = () => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request('/pending-count'));
/** listReturnOrders: Lấy các đơn đã giao hoặc đổi trả theo bộ lọc. */
export const listReturnOrders = (search, page) => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/returns?${new URLSearchParams({ search, page: String(page), per_page: '20' })}`));
/** getReturnOrder: Gọi API lấy chi tiết đổi trả. */
export const getReturnOrder = id => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/${encodeURIComponent(id)}/returns`));
/** submitReturn: Gửi yêu cầu trả thuốc theo dòng, số lượng và mã yêu cầu. */
export const submitReturn = (id, values, owner) => withAuthenticatedSession(owner,
    /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */
    token => request(`/${encodeURIComponent(id)}/returns`, 'POST', values, token));
/** getCompletedEmployeeOrders: Gọi API lấy đơn đã hoàn thành. */
export const getCompletedEmployeeOrders = (search = '', page = 1) => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/completed?${new URLSearchParams({ search, page: String(page), per_page: '20' })}`));
/** getCounterCustomer: Gọi API lấy khách hàng tại quầy. */
export const getCounterCustomer = phone => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/counter/customer?${new URLSearchParams({ phone })}`));
/** getCounterProducts: Gọi API lấy thuốc bán tại quầy. */
export const getCounterProducts = filters => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/counter/products?${new URLSearchParams(Object.entries(filters).filter(/** Callback: Giữ các phần tử đáp ứng điều kiện. */ ([, value]) => value !== '' && value !== undefined))}`));
/** getPendingCounterOrders: Gọi API lấy đơn tại quầy chưa xong. */
export const getPendingCounterOrders = () => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request('/counter/pending'));
/** getCounterOrder: Gọi API lấy đơn bán tại quầy. */
export const getCounterOrder = id => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(`/counter/${encodeURIComponent(id)}`));
/** quoteCounterOrder: Lấy báo giá lựa chọn thuốc và xu tại quầy. */
export const quoteCounterOrder = (values, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request('/counter/quote', 'POST', values, token));
/** createCounterOrder: Gửi yêu cầu tạo đơn bán tại quầy. */
export const createCounterOrder = (values, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request('/counter', 'POST', values, token));
/** completeCounterOrder: Yêu cầu hoàn tất đơn tại quầy đủ điều kiện. */
export const completeCounterOrder = (id, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/counter/${encodeURIComponent(id)}/complete`, 'POST', {}, token));
/** payCounterOrder: Khởi tạo thanh toán SePay cho đơn tại quầy. */
export const payCounterOrder = (id, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(`/counter/${encodeURIComponent(id)}/payment`, 'POST', {}, token));
/** updateEmployeeOrder: Gửi yêu cầu sửa chi tiết đơn cho nhân viên. */
export const updateEmployeeOrder = (id, from, to, owner) => withAuthenticatedSession(owner,
    /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */
    token => request(`/${encodeURIComponent(id)}/status`, 'POST', { from_status: from, to_status: to }, token));
/** cancelEmployeeOrder: Gửi yêu cầu hủy đơn từ màn hình nhân viên. */
export const cancelEmployeeOrder = (id, owner) => withAuthenticatedSession(owner,
    /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */
    token => request(`/${encodeURIComponent(id)}/cancel`, 'POST', {}, token));
