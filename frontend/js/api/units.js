/** Giao tiếp Backend cho đơn vị tính và giá bán. */
import { getManagerData, requestManager } from './manager.js';

/** path: Tạo đường dẫn tài nguyên với mã đã kiểm tra và mã hóa. */
const path = (productId, unitId) => `products/${encodeURIComponent(productId)}/units${unitId === undefined ? '' : `/${encodeURIComponent(unitId)}`}`;
/** getUnits: Gọi API lấy các đơn vị tính và giá bán. */
export const getUnits = (productId, filters, options) => getManagerData(`${path(productId)}?${new URLSearchParams(filters)}`, options);
/** getUnit: Gọi API lấy đơn vị tính và giá bán. */
export const getUnit = (productId, unitId, options) => getManagerData(path(productId, unitId), options);
/** createUnit: Gửi yêu cầu tạo đơn vị tính và giá bán. */
export const createUnit = (productId, body) => requestManager(path(productId), { method: 'POST', body });
/** updateUnit: Gửi yêu cầu sửa đơn vị tính và giá bán. */
export const updateUnit = (productId, unitId, body) => requestManager(path(productId, unitId), { method: 'PUT', body });
/** deleteUnit: Gửi yêu cầu xóa đơn vị tính và giá bán. */
export const deleteUnit = (productId, unitId) => requestManager(path(productId, unitId), { method: 'DELETE' });
