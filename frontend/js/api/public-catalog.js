/** Giao tiếp Backend cho danh mục thuốc công khai. */
import { APP_CONFIG } from '../config/app.js';
import { ApiError } from './auth.js';

/** readCatalog: Đọc danh mục công khai và chuẩn hóa lỗi yêu cầu. */
async function readCatalog(path, filters, { signal } = {}) {
    const controller = new AbortController(), abort = /** abort: Hủy yêu cầu đang chạy khi không còn cần kết quả. */ () => controller.abort();
    if (signal?.aborted) throw new ApiError('REQUEST_ABORTED');
    signal?.addEventListener('abort', abort, { once: true });
    const timer = setTimeout(abort, 20000);
    const query = new URLSearchParams();
    for (const [key, value] of Object.entries(filters)) if (value !== '' && value !== undefined) query.set(key, value);
    try {
        const response = await fetch(`${APP_CONFIG.API_BASE_URL}/${path}?${query}`, {
            method: 'GET', credentials: 'omit', cache: 'no-store', signal: controller.signal
        });
        const data = JSON.parse(await response.text());
        if (!data || typeof data !== 'object' || Array.isArray(data)) throw new ApiError('INVALID_RESPONSE');
        if (!response.ok) throw new ApiError(data.code || 'REQUEST_FAILED', response.status);
        return data;
    } catch (error) {
        if (signal?.aborted) throw new ApiError('REQUEST_ABORTED');
        if (error instanceof ApiError) throw error;
        throw new ApiError('CONNECTION_FAILED');
    } finally {
        clearTimeout(timer); signal?.removeEventListener('abort', abort);
    }
}

/** getPublicCategories: Gọi API lấy danh mục công khai. */
export const getPublicCategories = (filters, options) => readCatalog('categories', filters, options);
/** getPublicProducts: Gọi API lấy danh sách thuốc công khai. */
export const getPublicProducts = (filters, options) => readCatalog('products', filters, options);
/** getPublicProduct: Gọi API lấy chi tiết thuốc công khai. */
export const getPublicProduct = (id, filters = {}, options) => readCatalog(`products/${id}`, filters, options);
/** getPublicPromotions: Gọi API lấy khuyến mãi công khai. */
export const getPublicPromotions = (filters, options) => readCatalog('promotions', filters, options);
/** getPromotionProducts: Gọi API lấy thuốc thuộc chương trình. */
export const getPromotionProducts = (id, filters, options) => readCatalog(`promotions/${id}/products`, filters, options);
