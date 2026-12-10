/** Giao tiếp Backend cho phiên Web, OTP và hồ sơ người dùng. */
import { APP_CONFIG } from "../config/app.js";
import { parseJsonIntegers } from '../utils/json-integers.js';
import { withSessionRequest } from '../utils/session-requests.js';

let csrfToken = "";
export class ApiError extends Error {
    /** constructor: function Object() { [native code] } */
    constructor(code, status = 0) { super(code); this.code = code; this.status = status; }
}
/** request: Gửi yêu cầu API, đọc kết quả và chuyển lỗi cho bên gọi. */
function request(path, body) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ () => send(path, body));
}
/** send: Gửi dữ liệu theo luồng của module và xử lý kết quả nhận được. */
async function send(path, body, method = body === undefined ? 'GET' : 'POST') {
    const controller = new AbortController();
    const multipart = body instanceof FormData;
    const timer = setTimeout(/** Callback: Thực hiện tác vụ sau thời gian chờ. */ () => controller.abort(), multipart ? 45000 : 20000);
    let response, data;
    try {
        response = await fetch(`${APP_CONFIG.API_BASE_URL}/auth/${path}`, {
            method, credentials: "include",
            cache: "no-store", signal: controller.signal,
            headers: body === undefined ? {} : { ...(!multipart ? { 'Content-Type': 'application/json' } : {}), 'X-CSRF-Token': csrfToken },
            ...(body === undefined ? {} : { body: multipart ? body : JSON.stringify(body) })
        });
        data = parseJsonIntegers(await response.text());
    } catch { throw new ApiError("CONNECTION_FAILED"); }
    finally { clearTimeout(timer); }
    if (typeof data.csrf_token === "string") csrfToken = data.csrf_token;
    if (!response.ok) throw new ApiError(data.code || "REQUEST_FAILED", response.status);
    return data;
}
/** getSession: Lấy thông tin phiên Web hiện tại từ Backend. */
export function getSession() { return request("me"); }
/** requireSameOwner: Từ chối nếu phiên đã đổi sang tài khoản khác tài khoản đang thao tác. */
function requireSameOwner(data, expectedUserId) {
    if (expectedUserId !== undefined && String(data.user?.MaNguoiDung) !== String(expectedUserId)) throw new ApiError('SESSION_CHANGED');
}
/** withAuthenticatedSession: Đối chiếu phiên và chủ tài khoản trước khi thực hiện thao tác. */
export function withAuthenticatedSession(expectedUserId, work) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        const data = await send('me');
        requireSameOwner(data, expectedUserId);
        return work(data.csrf_token);
    });
}
/** updateProfile: Gửi tên, ảnh đại diện sau khi kiểm tra chủ tài khoản. */
export function updateProfile(values, expectedUserId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        requireSameOwner(await send('me'), expectedUserId);
        return send('me', { HoTen: values.HoTen, AnhDaiDien: values.AnhDaiDien }, 'PUT');
    });
}
/** uploadAvatar: Tải ảnh đại diện qua FormData sau khi kiểm tra phiên. */
export function uploadAvatar(file, expectedUserId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        requireSameOwner(await send('me'), expectedUserId);
        const body = new FormData(); body.append('image', file);
        return send('me/avatar', body);
    });
}
/** getAddresses: Gọi API lấy địa chỉ nhận hàng. */
export function getAddresses(expectedUserId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        if (expectedUserId !== undefined) requireSameOwner(await send('me'), expectedUserId);
        return send('me/addresses');
    });
}
/** getPoints: Gọi API lấy lịch sử và số dư xu. */
export function getPoints(page = 1, expectedUserId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        if (expectedUserId !== undefined) requireSameOwner(await send('me'), expectedUserId);
        return send(`me/points?page=${page}&per_page=20`);
    });
}
/** writeAddress: Gửi thay đổi địa chỉ cho đúng chủ tài khoản. */
function writeAddress(path, method, data, expectedUserId) {
    return withSessionRequest(/** Callback: Thực hiện thao tác trong hàng đợi yêu cầu dùng cookie phiên. */ async () => {
        requireSameOwner(await send('me'), expectedUserId);
        return send(path, data, method);
    });
}
/** addressFields: Lấy các trường địa chỉ được phép gửi trong yêu cầu. */
const addressFields = values => ({ TinhThanh: values.TinhThanh, PhuongXa: values.PhuongXa, DiaChiCuThe: values.DiaChiCuThe });
/** createAddress: Gửi yêu cầu tạo địa chỉ nhận hàng. */
export const createAddress = (values, owner) => writeAddress('me/addresses', 'POST', addressFields(values), owner);
/** updateAddress: Gửi yêu cầu sửa địa chỉ nhận hàng. */
export const updateAddress = (id, values, owner) => writeAddress(`me/addresses/${id}`, 'PUT', addressFields(values), owner);
/** deleteAddress: Gửi yêu cầu xóa địa chỉ nhận hàng. */
export const deleteAddress = (id, owner) => writeAddress(`me/addresses/${id}`, 'DELETE', {}, owner);
/** makePrimaryAddress: Yêu cầu đặt địa chỉ nhận hàng mặc định. */
export const makePrimaryAddress = (id, owner) => writeAddress(`me/addresses/${id}/primary`, 'PATCH', {}, owner);
/** getCsrfToken: Kiểm tra phiên và lấy token CSRF cho thao tác ghi. */
export async function getCsrfToken() {
    await getSession();
    if (!csrfToken) throw new ApiError('CSRF_FAILED', 403);
    return csrfToken;
}
/** ensureCsrf: Bảo đảm có token CSRF trước thao tác xác thực. */
async function ensureCsrf() {
    if (!csrfToken) {
        try { await getSession(); }
        catch (error) { if (error.code !== "UNAUTHENTICATED") throw error; }
    }
}
/** requestOtp: Yêu cầu Backend cấp OTP cho số điện thoại. */
export async function requestOtp(phone) {
    await ensureCsrf();
    return request('otp/request', { phone });
}
/** verifyOtp: Gửi số điện thoại và mã OTP để xác minh. */
export async function verifyOtp(phone, otp) {
    await ensureCsrf();
    return request('otp/verify', { phone, otp });
}
/** registerProfile: Hoàn tất tên khách hàng sau bước xác minh OTP. */
export async function registerProfile(name) {
    await ensureCsrf();
    return request('register', { ho_ten: name });
}
/** logoutSession: Đăng xuất và xóa token CSRF đang giữ trong bộ nhớ. */
export async function logoutSession() {
    try { await getSession(); }
    catch (error) { if (!["UNAUTHENTICATED", "ACCOUNT_LOCKED"].includes(error.code)) throw error; }
    const data = await request("logout", {});
    csrfToken = "";
    return data;
}
