/** Điều phối dữ liệu và sự kiện cho khung trang tài khoản. */
import { getSession } from '../api/auth.js';
import { authMessage } from '../components/auth-dialog.js';
import { setupAccountSidebar } from '../components/customer-account-sidebar.js';

setupAccountSidebar();
/** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
const $ = id => document.getElementById(id);
let version = 0;
/** render: Dựng nội dung theo dữ liệu hiện tại của khung trang tài khoản. */
function render(user) {
    version++;
    $('account-page-state').textContent = user ? 'Chức năng xem đơn hàng đang được hoàn thiện.' : 'Đăng nhập để xem đơn hàng của bạn.';
    $('account-page-login').hidden = Boolean(user); $('account-page-retry').hidden = true;
}
/** load: Tải dữ liệu và cập nhật trạng thái cho khung trang tài khoản. */
async function load() {
    const attempt = ++version;
    try { const data = await getSession(); if (attempt === version) render(data.user); }
    catch (error) { if (attempt !== version) return; if (['UNAUTHENTICATED', 'ACCOUNT_LOCKED', 'FORBIDDEN'].includes(error.code)) render(null); else { $('account-page-state').textContent = authMessage(error); $('account-page-retry').hidden = false; } }
}
$('account-page-login').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => $('login-button').click());
$('account-page-retry').addEventListener('click', load);
window.addEventListener('auth-changed', /** Callback: Xử lý sự kiện «auth-changed» của phần tử. */ event => render(event.detail?.user));
window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => version++);
window.addEventListener('pageshow', /** Callback: Xử lý sự kiện «pageshow» của phần tử. */ event => { if (event.persisted) load(); });
load();
