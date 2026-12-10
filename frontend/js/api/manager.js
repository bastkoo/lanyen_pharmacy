/** Giao tiếp Backend cho khung quản lý và thống kê nhà thuốc. */
import { APP_CONFIG } from '../config/app.js';
import { ApiError, getCsrfToken } from './auth.js';
import { parseJsonIntegers } from '../utils/json-integers.js';


/** requestManager: Gửi yêu cầu API quản lý theo phiên và phương thức HTTP tương ứng. */
export async function requestManager(path, { signal, method = 'GET', body, timeout = 20000 } = {}) {
    const controller = new AbortController();
    /** abort: Hủy yêu cầu đang chạy khi không còn cần kết quả. */
    const abort = () => controller.abort();
    if (signal?.aborted) throw new ApiError('REQUEST_ABORTED');
    signal?.addEventListener('abort', abort, { once: true });
    const timer = setTimeout(abort, timeout);
    try {
        const headers = {};
        if (method !== 'GET') headers['X-CSRF-Token'] = await getCsrfToken();
        if (signal?.aborted) throw new ApiError('REQUEST_ABORTED');
        const multipart = body instanceof FormData;
        if (body !== undefined && !multipart) headers['Content-Type'] = 'application/json';
        const response = await fetch(`${APP_CONFIG.API_BASE_URL}/manager/${path}`, {
            method, credentials: 'include', cache: 'no-store', signal: controller.signal, headers,
            ...(body === undefined ? {} : { body: multipart ? body : JSON.stringify(body) })
        });
        const data = parseJsonIntegers(await response.text());
        if (!data || typeof data !== 'object' || Array.isArray(data)) throw new ApiError('INVALID_RESPONSE');
        if (!response.ok) throw new ApiError(data.code || 'REQUEST_FAILED', response.status);
        return data;
    } catch (error) {
        if (signal?.aborted) throw new ApiError('REQUEST_ABORTED');
        if (error instanceof ApiError) throw error;
        throw new ApiError('CONNECTION_FAILED');
    } finally {
        clearTimeout(timer);
        signal?.removeEventListener('abort', abort);
    }
}

/** getManagerData: Đọc dữ liệu quản lý với tín hiệu hủy và thời gian chờ. */
export const getManagerData = (path, options) => requestManager(path, { ...options, method: 'GET' });

/** getDashboardSummary: Gọi API lấy chỉ số tổng quan dashboard. */
export const getDashboardSummary = (days, options) => getManagerData(`dashboard/summary?${new URLSearchParams({ days })}`, options);
/** getRecentOrders: Gọi API lấy danh sách đơn gần đây. */
export const getRecentOrders = (days, options) => getManagerData(`dashboard/recent-orders?${new URLSearchParams({ days, limit: 15 })}`, options);
/** getRevenue: Gọi API lấy doanh thu theo kỳ. */
export const getRevenue = (days, options) => getManagerData(`dashboard/revenue?${new URLSearchParams({ days })}`, options);
/** getProductCount: Gọi API lấy tổng số thuốc. */
export const getProductCount = options => getManagerData('products?page=1&per_page=1', options);
/** getLowStock: Gọi API lấy thuốc tồn kho thấp. */
export const getLowStock = options => getManagerData('inventory/low-stock?page=1&per_page=5', options);
/** getExpiringBatches: Gọi API lấy lô sắp hết hạn. */
export const getExpiringBatches = options => getManagerData('inventory/expiring?status=expiring&days=30&page=1&per_page=5', options);
