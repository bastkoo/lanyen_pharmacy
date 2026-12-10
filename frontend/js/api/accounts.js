/** Giao tiếp Backend cho quản lý tài khoản. */
import { getManagerData, requestManager } from './manager.js';
import { accountId } from '../utils/json-integers.js';
/** path: Tạo đường dẫn tài nguyên với mã đã kiểm tra và mã hóa. */
const path = id => `accounts/${encodeURIComponent(accountId(id))}`;
/** getAccounts: Gọi API lấy danh sách tài khoản. */
export const getAccounts = (filters = {}, options) => {
    const query = new URLSearchParams();
    for (const [key, value] of Object.entries(filters)) if (value !== '' && value !== undefined) query.set(key, value);
    return getManagerData(`accounts?${query}`, options);
};
/** getAccount: Gọi API lấy tài khoản. */
export const getAccount = (id, options) => getManagerData(path(id), options);
/** createAccount: Gửi yêu cầu tạo tài khoản. */
export const createAccount = body => requestManager('accounts', { method: 'POST', body });
/** updateAccount: Gửi yêu cầu sửa tài khoản. */
export const updateAccount = (id, body) => requestManager(path(id), { method: 'PUT', body });
/** setAccountStatus: Gửi yêu cầu khóa hoặc mở khóa tài khoản. */
export const setAccountStatus = (id, locked) => requestManager(`${path(id)}/status`, { method: 'PATCH', body: { TrangThai: locked } });
