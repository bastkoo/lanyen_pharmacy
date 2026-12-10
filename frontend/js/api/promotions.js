/** Giao tiếp Backend cho chương trình và thuốc khuyến mãi. */
import { getManagerData, requestManager } from './manager.js';
/** path: Tạo đường dẫn tài nguyên với mã đã kiểm tra và mã hóa. */
const path = id => `promotions${id === undefined ? '' : `/${encodeURIComponent(id)}`}`;
/** itemPath: Tạo đường dẫn thuốc trong đúng chương trình khuyến mãi. */
const itemPath = (id, product) => `${path(id)}/items${product === undefined ? '' : `/${encodeURIComponent(product)}`}`;
/** getPromotions: Gọi API lấy danh sách khuyến mãi. */
export const getPromotions = (query, options) => getManagerData(`${path()}?${new URLSearchParams(query)}`, options);
/** getPromotion: Gọi API lấy chương trình khuyến mãi. */
export const getPromotion = (id, options) => getManagerData(path(id), options);
/** createPromotion: Gửi yêu cầu tạo chương trình khuyến mãi. */
export const createPromotion = body => requestManager(path(), { method: 'POST', body });
/** updatePromotion: Gửi yêu cầu sửa chương trình khuyến mãi. */
export const updatePromotion = (id, body) => requestManager(path(id), { method: 'PUT', body });
/** deletePromotion: Gửi yêu cầu xóa chương trình khuyến mãi. */
export const deletePromotion = id => requestManager(path(id), { method: 'DELETE' });
/** getPromotionItems: Gọi API lấy thuốc trong chương trình. */
export const getPromotionItems = (id, query, options) => getManagerData(`${itemPath(id)}?${new URLSearchParams(query)}`, options);
/** getPromotionItem: Gọi API lấy cấu hình thuốc khuyến mãi. */
export const getPromotionItem = (id, product, options) => getManagerData(itemPath(id, product), options);
/** createPromotionItem: Gửi yêu cầu tạo cấu hình thuốc khuyến mãi. */
export const createPromotionItem = (id, body) => requestManager(itemPath(id), { method: 'POST', body });
/** updatePromotionItem: Gửi yêu cầu sửa cấu hình thuốc khuyến mãi. */
export const updatePromotionItem = (id, product, body) => requestManager(itemPath(id, product), { method: 'PUT', body });
/** deletePromotionItem: Gửi yêu cầu xóa cấu hình thuốc khuyến mãi. */
export const deletePromotionItem = (id, product) => requestManager(itemPath(id, product), { method: 'DELETE' });
