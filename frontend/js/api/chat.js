/** Giao tiếp Backend cho hội thoại tư vấn dược sĩ. */
import { APP_CONFIG } from '../config/app.js';
import { ApiError, withAuthenticatedSession } from './auth.js';
import { withSessionRequest } from '../utils/session-requests.js';
import { parseJsonIntegers } from '../utils/json-integers.js';

/** request: Gửi yêu cầu API, đọc kết quả và chuyển lỗi cho bên gọi. */
async function request(path, method = 'GET', body, token) {
    const controller = new AbortController(), timer = setTimeout(/** Callback: Thực hiện tác vụ sau thời gian chờ. */ () => controller.abort(), body instanceof FormData ? 45000 : 25000);
    try {
        const multipart = body instanceof FormData;
        const response = await fetch(`${APP_CONFIG.API_BASE_URL}/chat${path}`, { method, credentials: 'include', cache: 'no-store', signal: controller.signal,
            headers: method === 'GET' ? {} : { ...(!multipart ? { 'Content-Type': 'application/json' } : {}), 'X-CSRF-Token': token },
            ...(body === undefined ? {} : { body: multipart ? body : JSON.stringify(body) }) });
        const data = parseJsonIntegers(await response.text());
        if (!response.ok) throw new ApiError(data.code || 'REQUEST_FAILED', response.status);
        return data;
    } catch (error) { if (error instanceof ApiError) throw error; throw new ApiError('CONNECTION_FAILED'); }
    finally { clearTimeout(timer); }
}
/** readChat: Đọc API hội thoại theo đường dẫn và tham số. */
export const readChat = path => withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => request(path));
/** quoteChatOffer: Lấy báo giá các thuốc trong đề xuất của dược sĩ. */
export const quoteChatOffer = id => readChat(`/offers/${encodeURIComponent(id)}/quote`);
/** checkoutChatOffer: Tạo đơn từ đề xuất tư vấn hợp lệ. */
export const checkoutChatOffer = (id, values, owner) => writeChat(`/offers/${encodeURIComponent(id)}/checkout`, values, owner);
/** writeChat: Gửi thay đổi hội thoại theo phương thức HTTP tương ứng. */
export const writeChat = (path, body, owner) => withAuthenticatedSession(owner, /** Callback: Thực hiện thao tác sau khi đối chiếu phiên và chủ tài khoản. */ token => request(path, 'POST', body, token));
/** uploadChatImage: Tải ảnh đính kèm hội thoại bằng FormData. */
export const uploadChatImage = (path, file, owner) => { const form = new FormData(); form.append('image', file); return writeChat(path, form, owner); };
