/** Giao tiếp Backend cho thuốc và thông tin sản phẩm. */
import { getManagerData, requestManager } from './manager.js';

/** getProducts: Gọi API lấy danh sách thuốc. */
export const getProducts = (filters, options) => {
    const query = new URLSearchParams();
    for (const [key, value] of Object.entries(filters)) if (value !== '' && value !== undefined) query.set(key, value);
    return getManagerData(`products?${query}`, options);
};
/** getProduct: Gọi API lấy thuốc. */
export const getProduct = (id, options) => getManagerData(`products/${encodeURIComponent(id)}`, options);
/** createProduct: Gửi yêu cầu tạo thuốc. */
export const createProduct = body => requestManager('products', { method: 'POST', body });
/** updateProduct: Gửi yêu cầu sửa thuốc. */
export const updateProduct = (id, body) => requestManager(`products/${encodeURIComponent(id)}`, { method: 'PUT', body });
/** deleteProduct: Gửi yêu cầu xóa thuốc. */
export const deleteProduct = id => requestManager(`products/${encodeURIComponent(id)}`, { method: 'DELETE' });
/** uploadProductImage: Tải tệp ảnh thuốc bằng FormData. */
export const uploadProductImage = image => {
    const body = new FormData(); body.append('image', image);
    return requestManager('uploads/products', { method: 'POST', body, timeout: 45000 });
};
