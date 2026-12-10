/** Giao tiếp Backend cho danh mục thuốc. */
import { getManagerData, requestManager } from './manager.js';

/** getCategories: Gọi API lấy danh sách danh mục. */
export const getCategories = ({ search, page, per_page }, options) =>
    getManagerData(`categories?${new URLSearchParams({ search, page, per_page })}`, options);
/** getCategory: Gọi API lấy danh mục thuốc. */
export const getCategory = (id, options) => getManagerData(`categories/${encodeURIComponent(id)}`, options);
/** createCategory: Gửi yêu cầu tạo danh mục thuốc. */
export const createCategory = name => requestManager('categories', { method: 'POST', body: { TenLoaiThuoc: name } });
/** updateCategory: Gửi yêu cầu sửa danh mục thuốc. */
export const updateCategory = (id, name) => requestManager(`categories/${encodeURIComponent(id)}`, { method: 'PUT', body: { TenLoaiThuoc: name } });
/** deleteCategory: Gửi yêu cầu xóa danh mục thuốc. */
export const deleteCategory = id => requestManager(`categories/${encodeURIComponent(id)}`, { method: 'DELETE' });
