/** Điều phối dữ liệu và sự kiện cho đăng nhập và điều hướng đầu trang. */
import { getSession, logoutSession } from "../api/auth.js";
import { setupAuthDialog, authMessage } from "../components/auth-dialog.js";
import { notify } from '../components/customer-notice.js';
import { setupCustomerAccount } from '../components/customer-account.js';
import { setupCustomerChat } from '../components/customer-chat.js';

setupCustomerChat();

/** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
const $ = id => document.getElementById(id);
/** feedback: Hiển thị phản hồi thành công hoặc lỗi của tác vụ. */
const feedback = message => { if ($('page-status')) $('page-status').textContent = message; return message; };
/** retryState: Cập nhật khả năng thử kiểm tra phiên lại. */
const retryState = (property, value) => { if ($('retry-session')) $('retry-session')[property] = value; };
let checking = false;
const renderAccount = setupCustomerAccount();
/** renderUser: Hiển thị tài khoản và nút theo trạng thái đăng nhập. */
function renderUser(user) {
    // Some public pages only have the header account controls, without a profile section.
    if ($("guest-content")) $("guest-content").hidden = Boolean(user);
    if ($("member-content")) $("member-content").hidden = !user;
    $("login-button").hidden = Boolean(user);
    renderAccount(user);
    $("header-status").textContent = user ? `Xin chào, ${user.HoTen}` : "Bạn chưa đăng nhập";
    if ($("account-title")) $("account-title").textContent = user ? "Thông tin tài khoản" : "Rất vui được đón bạn";
    if ($("account-name")) $("account-name").textContent = user?.HoTen || "";
    if ($("account-phone")) $("account-phone").textContent = user?.SDT || "";
    if ($("account-role")) $("account-role").textContent = user ? ({ 0: "Người mua", 1: "Nhân viên", 2: "Quản lý" }[user.VaiTro] || "") : "";
    window.dispatchEvent(new CustomEvent('auth-changed', { detail: { user } }));
}
const openAuth = setupAuthDialog(/** Callback: Cung cấp bước xử lý cho setupAuthDialog trong luồng hiện tại. */ (user, warning) => {
    if (warning) { feedback(warning); notify(warning, 'error'); return; }
    renderUser(user);
    feedback("Đăng nhập thành công. Chào mừng bạn đến với Lan Yến.");
    notify('Đăng nhập thành công. Chào mừng bạn đến với Lan Yến.');
    retryState('hidden', true);
    $("main").focus();
}, { notice: notify });
for (const id of ["login-button", "start-login"]) $(id)?.addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ event => openAuth(event.currentTarget));

/** refreshSession: Kiểm tra lại phiên và đồng bộ phần đầu trang. */
async function refreshSession() {
    if (checking || $("auth-dialog").open) return;
    checking = true;
    if ($("refresh-account")) $("refresh-account").disabled = true;
    retryState('disabled', true);
    try {
        const data = await getSession();
        renderUser(data.user);
        feedback("Phiên đăng nhập đang hoạt động.");
        retryState('hidden', true);
    } catch (error) {
        if (["UNAUTHENTICATED", "ACCOUNT_LOCKED", "FORBIDDEN"].includes(error.code)) renderUser(null);
        else $("header-status").textContent = "Chưa thể kiểm tra phiên";
        feedback(error.code === "UNAUTHENTICATED" ? "Bạn có thể đăng nhập bằng số điện thoại để tiếp tục." : authMessage(error));
        retryState('hidden', error.code === "UNAUTHENTICATED");
    } finally {
        checking = false;
        if ($("refresh-account")) $("refresh-account").disabled = false;
        retryState('disabled', false);
    }
}
$("logout-button").addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
    $("logout-button").disabled = true;
    try {
        await logoutSession();
        renderUser(null);
        feedback("Bạn đã đăng xuất.");
        notify('Đăng xuất thành công.');
        $("login-button").focus();
    } catch (error) { notify(feedback(authMessage(error)), 'error'); }
    finally { $("logout-button").disabled = false; }
});
$("refresh-account")?.addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ () => refreshSession());
$("retry-session")?.addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ () => refreshSession());
window.addEventListener("focus", /** Callback: Xử lý sự kiện «focus» của phần tử. */ () => refreshSession());
window.addEventListener('profile-updated', /** Callback: Xử lý sự kiện «profile-updated» của phần tử. */ event => renderUser(event.detail.user));
refreshSession();
