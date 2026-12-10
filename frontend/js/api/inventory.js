/** Giao tiếp Backend cho tồn kho và hạn sử dụng. */
import { getManagerData } from './manager.js';
/** getInventorySummary: Gọi API lấy tổng hợp tồn theo thuốc. */
export const getInventorySummary = (query, options) => getManagerData(`inventory/summary?${new URLSearchParams(query)}`, options);
/** getLowStock: Gọi API lấy thuốc tồn kho thấp. */
export const getLowStock = (query, options) => getManagerData(`inventory/low-stock?${new URLSearchParams(query)}`, options);
/** getExpiry: Gọi API lấy lô theo tình trạng hạn sử dụng. */
export const getExpiry = (query, options) => getManagerData(`inventory/expiring?${new URLSearchParams(query)}`, options);
