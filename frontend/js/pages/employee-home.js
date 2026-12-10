/** Điều phối dữ liệu và sự kiện cho khung điều hướng nhân viên. */
import { getSession, logoutSession } from '../api/auth.js';
import { setupAuthDialog, authMessage } from '../components/auth-dialog.js';
import { renderAvatar } from '../components/customer-account.js';
import { setupEmployeeOrders } from './employee-orders.js';
import { getEmployeePendingCount } from '../api/employee-orders.js';
import { setupEmployeeCounter } from './employee-counter.js';
import { setupEmployeeReturns } from './employee-returns.js';
import { setupEmployeeChat } from './employee-chat.js';
import { readChat } from '../api/chat.js';

/** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
const $ = id => document.getElementById(id);
const views = { messages: 'Nhắn tin', orders: 'Xử lý đơn hàng', counter: 'Tạo đơn hàng', returns: 'Đổi trả' };
let version = 0, user = null, checking = false, signingOut = false, disposed = false;
let countTimer, countVersion = 0, chatCountTimer, chatCountVersion = 0;
/** refreshWaitingChatCount: Lấy và cập nhật số hội thoại chờ tư vấn. */
async function refreshWaitingChatCount() {
    clearTimeout(chatCountTimer);
    const id = user?.MaNguoiDung, attempt = ++chatCountVersion;
    if (user?.VaiTro !== 1 || disposed) return;
    try {
        const data = await readChat('/threads/pending-count');
        if (attempt !== chatCountVersion || id !== user?.MaNguoiDung || user?.VaiTro !== 1 || disposed) return;
        if (!Number.isSafeInteger(data.count) || data.count < 0) throw { code: 'INVALID_RESPONSE' };
        for (const badge of document.querySelectorAll('[data-employee-chat-count]')) {
            badge.textContent = String(data.count); badge.hidden = data.count === 0;
            badge.setAttribute('aria-label', `${data.count} khách hàng chờ tiếp nhận tư vấn`); badge.removeAttribute('title');
        }
    } catch {
        if (attempt === chatCountVersion && id === user?.MaNguoiDung && user?.VaiTro === 1 && !disposed) {
            for (const badge of document.querySelectorAll('[data-employee-chat-count]')) { badge.textContent = '?'; badge.hidden = false; badge.setAttribute('aria-label', 'Chưa tải được số khách chờ tư vấn'); badge.title = 'Chưa tải được số khách chờ tư vấn. Hệ thống sẽ thử lại.'; }
        }
    } finally { if (attempt === chatCountVersion && user?.VaiTro === 1 && !disposed) chatCountTimer = setTimeout(refreshWaitingChatCount, 5000); }
}
window.addEventListener('employee-chats-changed', refreshWaitingChatCount);
/** refreshPendingCount: Lấy và cập nhật số đơn chờ xử lý. */
async function refreshPendingCount() {
    clearTimeout(countTimer);
    const id = user?.MaNguoiDung, attempt = ++countVersion;
    if (user?.VaiTro !== 1 || disposed) return;
    try {
        const data = await getEmployeePendingCount();
        if (id !== user?.MaNguoiDung || disposed || attempt !== countVersion || user?.VaiTro !== 1) return;
        if (!Number.isSafeInteger(data.count) || data.count < 0) throw { code: 'INVALID_RESPONSE' };
        for (const badge of document.querySelectorAll('[data-employee-pending-count]')) {
            badge.textContent = String(data.count); badge.hidden = data.count === 0;
            badge.removeAttribute('title');
            badge.setAttribute('aria-label', `${data.count} đơn đang chờ xử lý`);
        }
    } catch {
        if (id === user?.MaNguoiDung && attempt === countVersion && user?.VaiTro === 1) for (const badge of document.querySelectorAll('[data-employee-pending-count]')) { badge.textContent = '?'; badge.hidden = false; badge.setAttribute('aria-label', 'Chưa tải được số đơn chờ xử lý'); badge.title = 'Chưa tải được số đơn chờ xử lý. Hệ thống sẽ thử lại.'; }
    } finally { if (!disposed && user?.VaiTro === 1 && attempt === countVersion) countTimer = setTimeout(refreshPendingCount, 30000); }
}
window.addEventListener('employee-orders-changed', refreshPendingCount);
const account = $('employee-account'), trigger = account.querySelector('summary');
trigger.setAttribute('aria-label', 'Tài khoản nhân viên');
const ordersUI = setupEmployeeOrders({ /** getUser: Cung cấp người dùng đang đăng nhập cho thành phần con. */ getUser: () => user, /** onSessionError: Chuyển lỗi phiên về bộ xử lý đăng nhập. */ onSessionError: () => { receive(null); load(); } });
const counterUI = setupEmployeeCounter({ /** getUser: Cung cấp người dùng đang đăng nhập cho thành phần con. */ getUser: () => user, /** onSessionError: Chuyển lỗi phiên về bộ xử lý đăng nhập. */ onSessionError: () => { receive(null); load(); } });
const returnsUI = setupEmployeeReturns({ /** getUser: Cung cấp người dùng đang đăng nhập cho thành phần con. */ getUser: () => user, /** onSessionError: Chuyển lỗi phiên về bộ xử lý đăng nhập. */ onSessionError: () => { receive(null); load(); } });
const chatUI = setupEmployeeChat({ /** getUser: Cung cấp người dùng đang đăng nhập cho thành phần con. */ getUser: () => user, /** onSessionError: Chuyển lỗi phiên về bộ xử lý đăng nhập. */ onSessionError: () => { receive(null); load(); } });
/** closeNavigation: Đóng menu điều hướng nhân viên. */
function closeNavigation() { document.body.classList.remove('employee-nav-open'); $('employee-menu-toggle').setAttribute('aria-expanded', 'false'); }

/** selectView: Chọn chức năng và đồng bộ thanh điều hướng. */
function selectView(focus = false) {
    const requested = location.hash.slice(1), current = Object.hasOwn(views, requested) ? requested : 'orders';
    if (requested !== current) history.replaceState(null, '', `#${current}`);
    for (const view of Object.keys(views)) {
        $(`employee-${view}`).hidden = view !== current;
        const link = document.querySelector(`[data-employee-view="${view}"]`);
        if (view === current) link.setAttribute('aria-current', 'page');
        else link.removeAttribute('aria-current');
    }
    document.title = `${views[current]} · Nhân viên Lan Yến`;
    document.querySelector('.employee-preview-note').hidden = true;
    if (current === 'orders' && user?.VaiTro === 1) ordersUI.activate(); else ordersUI.deactivate();
    if (current === 'counter' && user?.VaiTro === 1) counterUI.activate(); else counterUI.deactivate();
    if (current === 'returns' && user?.VaiTro === 1) returnsUI.activate(); else returnsUI.deactivate();
    if (current === 'messages' && user?.VaiTro === 1) chatUI.activate(); else chatUI.deactivate();
    closeNavigation();
    if (focus && user?.VaiTro === 1) $(`employee-${current}-title`).focus();
}
/** showGate: Hiển thị trạng thái kiểm tra phiên hoặc yêu cầu đăng nhập. */
function showGate(title, message, { login = false, retry = false } = {}) {
    ordersUI.clear(); counterUI.clear(); returnsUI.clear(); chatUI.clear(); document.body.classList.remove('employee-authorized'); closeNavigation(); $('employee-menu-toggle').hidden = true;
    $('employee-workspace').hidden = true; $('employee-gate').hidden = false;
    $('employee-gate-title').textContent = title; $('employee-state').textContent = message;
    $('employee-gate-login').hidden = !login; $('employee-retry').hidden = !retry;
}
/** receive: Tiếp nhận sự kiện thay đổi dữ liệu hoặc phiên để đồng bộ trang. */
function receive(next) {
    if (String(user?.MaNguoiDung) !== String(next?.MaNguoiDung)) { ordersUI.clear(); counterUI.clear(); returnsUI.clear(); chatUI.clear(); }
    version++; user = next || null;
    clearTimeout(countTimer);
    clearTimeout(chatCountTimer);
    for (const badge of document.querySelectorAll('[data-employee-pending-count]')) badge.hidden = true;
    for (const badge of document.querySelectorAll('[data-employee-chat-count]')) badge.hidden = true;
    refreshPendingCount();
    refreshWaitingChatCount();
    $('employee-login').hidden = Boolean(user); account.hidden = !user; account.open = false;
    $('employee-name').textContent = user?.HoTen || '';
    $('employee-role').textContent = user ? ({ 0: 'Khách hàng', 1: 'Nhân viên', 2: 'Quản lý' }[user.VaiTro] || 'Tài khoản') : '';
    trigger.setAttribute('aria-label', user ? `Tài khoản của ${user.HoTen}` : 'Tài khoản nhân viên');
    renderAvatar($('employee-avatar'), user);
    if (user?.VaiTro === 1) {
        document.body.classList.add('employee-authorized'); $('employee-menu-toggle').hidden = false;
        $('employee-gate').hidden = true; $('employee-workspace').hidden = false; selectView();
    } else if (user) showGate('Khu vực dành cho nhân viên', 'Tài khoản hiện tại không có vai trò nhân viên. Bạn có thể đăng xuất và dùng tài khoản nhân viên để tiếp tục.');
    else showGate('Đăng nhập để bắt đầu công việc', 'Sử dụng tài khoản nhân viên đã được cấp để truy cập nhắn tin, xử lý đơn hàng và đổi trả.', { login: true });
}
const openAuth = setupAuthDialog(/** Callback: Cung cấp bước xử lý cho setupAuthDialog trong luồng hiện tại. */ next => {
    if (disposed) return;
    receive(next); $('employee-feedback').textContent = '';
    $('main').focus();
});
for (const id of ['employee-login', 'employee-gate-login']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => openAuth(event.currentTarget));

/** load: Tải dữ liệu và cập nhật trạng thái cho khung điều hướng nhân viên. */
async function load() {
    if (checking || signingOut || disposed || $('auth-dialog').open) return;
    const attempt = ++version; checking = true;
    $('employee-retry').disabled = true;
    try {
        const data = await getSession();
        if (disposed || attempt !== version) return;
        if (data.code !== 'AUTHENTICATED' || !data.user) throw { code: 'INVALID_RESPONSE' };
        receive(data.user);
    } catch (error) {
        if (disposed || attempt !== version) return;
        receive(null);
        if (error.code === 'ACCOUNT_LOCKED') showGate('Tài khoản đã bị khóa', authMessage(error), { login: true });
        else if (error.code !== 'UNAUTHENTICATED') showGate('Chưa thể kiểm tra tài khoản', authMessage(error), { retry: true });
    } finally { checking = false; $('employee-retry').disabled = false; }
}
$('employee-retry').addEventListener('click', load);
$('employee-logout').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
    if (signingOut) return;
    signingOut = true; version++; $('employee-logout').disabled = true;
    try {
        await logoutSession();
        if (disposed) return;
        receive(null); $('employee-feedback').textContent = 'Bạn đã đăng xuất.'; $('employee-gate-login').focus();
    } catch (error) { if (!disposed) $('employee-feedback').textContent = authMessage(error); }
    finally { signingOut = false; $('employee-logout').disabled = false; }
});
account.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => { if (event.key === 'Escape' && account.open) { event.preventDefault(); account.open = false; trigger.focus(); } });
$('employee-menu-toggle').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { const open = document.body.classList.toggle('employee-nav-open'); $('employee-menu-toggle').setAttribute('aria-expanded', String(open)); });
document.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => { if (event.key === 'Escape' && document.body.classList.contains('employee-nav-open')) { closeNavigation(); $('employee-menu-toggle').focus(); } });
document.addEventListener('pointerdown', /** Callback: Xử lý sự kiện «pointerdown» của phần tử. */ event => { if (!account.contains(event.target)) account.open = false; });
document.addEventListener('focusin', /** Callback: Xử lý sự kiện «focusin» của phần tử. */ event => { if (!account.contains(event.target)) account.open = false; });
window.addEventListener('hashchange', /** Callback: Xử lý sự kiện «hashchange» của phần tử. */ () => selectView(true));
window.addEventListener('auth-changed', /** Callback: Xử lý sự kiện «auth-changed» của phần tử. */ event => { if (!disposed) receive(event.detail?.user); });
window.addEventListener('focus', load);
window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => { disposed = true; version++; clearTimeout(countTimer); clearTimeout(chatCountTimer); user = null; ordersUI.clear(); counterUI.clear(); returnsUI.clear(); chatUI.clear(); $('employee-workspace').hidden = true; account.hidden = true; account.open = false; });
window.addEventListener('pageshow', /** Callback: Xử lý sự kiện «pageshow» của phần tử. */ event => { if (event.persisted) { disposed = false; checking = false; showGate('Đang kiểm tra tài khoản', 'Vui lòng chờ trong giây lát…'); load(); } });
selectView(); load();
