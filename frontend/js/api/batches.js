/** Giao tiếp Backend cho quản lý lô thuốc. */
import { getManagerData, requestManager } from './manager.js';
/** path: Tạo đường dẫn tài nguyên với mã đã kiểm tra và mã hóa. */
const path = (product, batch) => `products/${encodeURIComponent(product)}/batches${batch === undefined ? '' : `/${encodeURIComponent(batch)}`}`;
/** getBatches: Gọi API lấy danh sách lô thuốc. */
export const getBatches = (product, query, options) => getManagerData(`${path(product)}?${new URLSearchParams(query)}`, options);
/** getBatch: Gọi API lấy lô thuốc. */
export const getBatch = (product, batch, options) => getManagerData(path(product, batch), options);
/** createBatch: Gửi yêu cầu tạo lô thuốc. */
export const createBatch = (product, body) => requestManager(path(product), { method: 'POST', body });
/** updateBatch: Gửi yêu cầu sửa lô thuốc. */
export const updateBatch = (product, batch, body) => requestManager(path(product, batch), { method: 'PUT', body });
/** deleteBatch: Gửi yêu cầu xóa lô thuốc. */
export const deleteBatch = (product, batch) => requestManager(path(product, batch), { method: 'DELETE' });
