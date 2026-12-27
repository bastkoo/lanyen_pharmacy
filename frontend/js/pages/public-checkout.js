/** Điều phối dữ liệu và sự kiện cho trang đặt hàng và thanh toán. */
import { quoteCart } from '../api/cart.js';
import { getSession, getAddresses, getPoints } from '../api/auth.js';
import { money, cartErrorMessage } from '../components/cart.js';
import { authMessage } from '../components/auth-dialog.js';
import { validHttps } from '../utils/product-validation.js';
import { readCheckoutSelection, readReorderSelection, readChatOfferSelection, checkoutRedemption } from '../utils/checkout-selection.js';
import { createOrder, getOrder, initializePayment, quoteReorder, checkoutReorder } from '../api/orders.js';
import { submitCheckout, paymentMessage } from '../utils/sepay-checkout.js';
import { quoteChatOffer, checkoutChatOffer } from '../api/chat.js';

/** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
const $ = id => document.getElementById(id);
/** node: Tạo phần tử DOM với nội dung và lớp CSS được chỉ định. */
const node = (tag, text, className) => { const result = document.createElement(tag); if (text !== undefined) result.textContent = text; if (className) result.className = className; return result; };
let selectedUnits, reorderSelection = null, offerSelection = null, invalidSelection = false;
try {
    reorderSelection = readReorderSelection(location.search);
    offerSelection = readChatOfferSelection(location.search);
    selectedUnits = reorderSelection || offerSelection ? [] : readCheckoutSelection(location.search);
} catch { selectedUnits = []; invalidSelection = true; }
let user, known = false, currentKey, addresses = [], addressId = null, addressChoice = null;
let quoteVersion = 0, addressVersion = 0, sessionVersion = 0, disposed = false;
let ready = false, submitting = false, totalToPay = null, order = null, paymentTimer;
let openingPayment = false, paymentRedirecting = false;
let pointsVersion = 0, pointsBalance = null, quoteTotal = null;
const resumeId = new URLSearchParams(location.search).get('order');
let activeOrderId = /^[1-9][0-9]{0,18}$/.test(resumeId || '') ? resumeId : null;
/** key: Lấy mã tài khoản hoặc nhãn khách để nhận diện chủ của lượt thanh toán. */
const key = value => value ? String(value.MaNguoiDung) : 'guest';

/** updateComplete: Cập nhật khả năng tạo đơn và sử dụng xu theo trạng thái dữ liệu, gửi yêu cầu và đơn hiện tại. */
function updateComplete() {
    $('checkout-complete').disabled = submitting || !ready || Boolean(activeOrderId);
    $('checkout-use-points').disabled = submitting || !ready || Boolean(activeOrderId) || pointsBalance === null
        || pointsBalance <= 0n || quoteTotal === null || quoteTotal < 10n;
}
/** updateRedemption: Đồng bộ lựa chọn dùng xu với số dư và giá trị đơn. */
function updateRedemption() {
    if (quoteTotal === null || activeOrderId) return;
    const result = checkoutRedemption(quoteTotal, pointsBalance ?? 0n, $('checkout-use-points').checked);
    totalToPay = String(result.total);
    $('checkout-total').textContent = ready ? money(result.total) : '—';
    $('checkout-points-discount-row').hidden = result.quantity <= 0n;
    $('checkout-points-discount').textContent = `−${money(result.discount)}`;
    updateComplete();
}
/** loadPoints: Lấy số dư xu của tài khoản đang thanh toán. */
async function loadPoints() {
    const attempt = ++pointsVersion, account = currentKey;
    pointsBalance = null; $('checkout-use-points').checked = false;
    $('checkout-points').hidden = true;
    $('checkout-points-state').hidden = true; $('checkout-points-retry').hidden = true;
    $('checkout-points-balance').textContent = '—'; updateRedemption(); updateComplete();
    if (!user || activeOrderId) return;
    try {
        const data = await getPoints(1, user.MaNguoiDung);
        if (disposed || attempt !== pointsVersion || account !== currentKey || activeOrderId) return;
        if (data.code !== 'POINTS_LISTED' || !/^-?[0-9]+$/.test(String(data.balance))) throw { code: 'INVALID_RESPONSE' };
        pointsBalance = BigInt(data.balance);
        $('checkout-points-balance').textContent = new Intl.NumberFormat('vi-VN').format(pointsBalance);
        $('checkout-points').hidden = pointsBalance <= 0n;
        updateRedemption(); updateComplete();
    } catch (error) {
        if (disposed || attempt !== pointsVersion || account !== currentKey || activeOrderId) return;
        $('checkout-points-state').textContent = 'Chưa tải được số dư xu. Bạn có thể thử lại hoặc đặt hàng không đổi xu.';
        $('checkout-points-state').hidden = false;
        $('checkout-points-retry').hidden = false;
        if (['SESSION_CHANGED', 'UNAUTHENTICATED', 'ACCOUNT_LOCKED'].includes(error.code)) window.dispatchEvent(new Event('focus'));
    }
}
/** resetOrder: Dọn trạng thái đơn đang theo dõi để bắt đầu lại. */
function resetOrder() {
    clearTimeout(paymentTimer); order = null;
    paymentRedirecting = false;
    document.getElementById('sepay-checkout-form')?.remove();
    $('checkout-result').hidden = true;
    $('checkout-open-payment').hidden = true;
    $('checkout-gateway-state').textContent = '';
    $('checkout-transfer-details').textContent = '';
    $('checkout-result-amount').textContent = ''; $('checkout-result-method').textContent = '';
    $('checkout-view-order').hidden = true;
}
/** renderOrder: Hiển thị đơn vừa tạo và trạng thái xử lý. */
function renderOrder(value) {
    order = value; activeOrderId = String(value.MaDonHang);
    $('main').classList.add('has-order');
    $('checkout-page-title').textContent = 'Theo dõi đơn hàng'; $('checkout-intro').hidden = true;
    $('checkout-back').href = 'orders.html'; $('checkout-back').textContent = '← Đơn hàng của tôi';
    $('checkout-layout').hidden = true; $('checkout-state').textContent = ''; $('checkout-retry').hidden = true;
    pointsVersion++; $('checkout-points').hidden = true;
    const pending = value.PhuongThucThanhToan === 1 && value.TrangThaiThanhToan === 0 && value.TrangThaiDonHang === 0;
    const environmentKnown = ['sandbox', 'production'].includes(value.payment_environment);
    $('checkout-result').hidden = false;
    $('checkout-result-title').textContent = `Đơn hàng #${value.MaDonHang}`;
    const statuses = ['Chờ duyệt', 'Đang xử lý', 'Đang giao', 'Hoàn thành', 'Đã hủy', 'Đã trả'];
    $('checkout-result').dataset.state = value.TrangThaiThanhToan === 1 ? 'paid' : 'pending';
    $('checkout-result-status').textContent = pending ? 'Đang chờ xác nhận thanh toán'
        : `${statuses[value.TrangThaiDonHang] || 'Đã tạo đơn'}. ${value.TrangThaiThanhToan === 1 ? 'Đã thanh toán.' : 'Chưa thanh toán.'}`;
    $('checkout-result-meta').hidden = false;
    $('checkout-result-amount').textContent = money(value.TongThanhToan);
    $('checkout-result-method').textContent = value.PhuongThucThanhToan === 1 ? 'Thanh toán QR' : 'Thanh toán khi nhận hàng';
    $('checkout-view-order').href = `order-detail.html?order=${encodeURIComponent(activeOrderId)}`;
    $('checkout-view-order').hidden = false;
    $('checkout-open-payment').hidden = !pending || !environmentKnown || openingPayment || paymentRedirecting;
    $('checkout-open-payment').textContent = 'Thanh toán QR';
    $('checkout-open-payment').disabled = openingPayment;
    $('checkout-payment-check').hidden = !pending || paymentRedirecting;
    $('checkout-transfer-details').textContent = value.TrangThaiThanhToan === 1 ? 'Thanh toán đã được xác nhận. Bạn có thể theo dõi tiến trình xử lý trong chi tiết đơn hàng.' : '';
    if (pending && environmentKnown) {
        $('checkout-transfer-details').textContent = 'Đơn hàng đã được lưu. Trạng thái thanh toán sẽ được cập nhật tự động.';
        clearTimeout(paymentTimer); paymentTimer = setTimeout(checkPayment, 5000);
    } else {
        clearTimeout(paymentTimer); $('checkout-gateway-state').textContent = '';
        if (pending) $('checkout-transfer-details').textContent = 'Đơn cũ chưa xác định môi trường thanh toán. Vui lòng liên hệ nhà thuốc trước khi thanh toán.';
    }
    $('checkout-complete-note').textContent = 'Đơn hàng đã được lưu.';
    for (const input of document.querySelectorAll('input[name="receipt"], input[name="payment"], #checkout-note, #checkout-change-address')) input.disabled = true;
    updateComplete();
}
/** checkPayment: Đọc lại trạng thái thanh toán từ Backend. */
async function checkPayment() {
    clearTimeout(paymentTimer);
    if (disposed || !activeOrderId || !user) return;
    const account = currentKey, id = activeOrderId;
    try {
        const data = await getOrder(id);
        if (disposed || account !== currentKey || id !== activeOrderId) return;
        if (data.code !== 'ORDER_READ' || !data.order || String(data.order.MaDonHang) !== id) throw { code: 'INVALID_RESPONSE' };
        renderOrder(data.order);
    } catch (error) {
        if (disposed || account !== currentKey || id !== activeOrderId) return;
        paymentDiagnostic('read', error);
        $('checkout-result').hidden = false;
        $('checkout-result-title').textContent = `Đơn hàng #${id}`;
        if (['UNAUTHENTICATED', 'ACCOUNT_LOCKED', 'ORDER_NOT_FOUND'].includes(error.code)) {
            order = null; $('checkout-open-payment').hidden = true; $('checkout-transfer-details').textContent = '';
            $('checkout-result-meta').hidden = true; $('checkout-view-order').hidden = true;
        }
        $('checkout-result-status').textContent = ['UNAUTHENTICATED', 'ACCOUNT_LOCKED', 'ORDER_NOT_FOUND'].includes(error.code)
            ? 'Đăng nhập đúng tài khoản đặt hàng để xem thanh toán.' : 'Chưa kiểm tra được thanh toán. Hãy thử kiểm tra lại; không chuyển khoản lần nữa.';
        $('checkout-payment-check').hidden = false;
    }
}

/** paymentDiagnostic: Hiển thị hướng dẫn khi chưa hoàn tất thanh toán. */
function paymentDiagnostic(operation, error) {
    const code = /^[A-Z_]{1,64}$/.test(error.code || '') ? error.code : 'CLIENT_ERROR';
    console.warn('QR payment request failed', { operation, status: Number.isInteger(error.status) ? error.status : 0, code });
}

/** openPayment: Khởi tạo thanh toán và gửi biểu mẫu đến cổng thanh toán. */
async function openPayment() {
    if (openingPayment || !order || !user) return;
    openingPayment = true; $('checkout-open-payment').disabled = true;
    $('checkout-open-payment').hidden = true; $('checkout-payment-check').hidden = true;
    $('checkout-gateway-state').textContent = 'Đang chuẩn bị thanh toán QR…';
    const account = currentKey, id = activeOrderId;
    try {
        const data = await initializePayment(id, user.MaNguoiDung);
        if (disposed || account !== currentKey || id !== activeOrderId) return;
        if (data.code !== 'PAYMENT_INITIALIZED') throw { code: 'INVALID_RESPONSE' };
        paymentRedirecting = true;
        $('checkout-gateway-state').textContent = '';
        submitCheckout(data.payment, order);
    } catch (error) {
        if (disposed || account !== currentKey || id !== activeOrderId) return;
        paymentDiagnostic('initialize', error);
        paymentRedirecting = false;
        $('checkout-gateway-state').textContent = paymentMessage(error);
        if (error.code === 'ORDER_ALREADY_PAID') await checkPayment();
    } finally {
        openingPayment = false; $('checkout-open-payment').disabled = false;
        if (!disposed && account === currentKey && order) renderOrder(order);
    }
}

/** showReceipt: Hiển thị thông tin xác nhận đơn sau xử lý thanh toán. */
function showReceipt() {
    const delivery = document.querySelector('input[name="receipt"]:checked').value === 'delivery';
    $('checkout-delivery').hidden = !delivery; $('checkout-pickup').hidden = delivery;
    $('checkout-shipping').textContent = delivery ? 'Xác nhận theo địa chỉ' : 'Không áp dụng';
    $('checkout-total-note').textContent = delivery ? 'Chưa bao gồm phí giao hàng nếu có.' : 'Nhận hàng tại nhà thuốc Lan Yến.';
}
/** showPayment: Hiển thị thông tin để tiếp tục thanh toán. */
function showPayment() { $('checkout-qr-state').hidden = document.querySelector('input[name="payment"]:checked').value !== 'qr'; }
/** renderAddress: Hiển thị địa chỉ nhận hàng đang chọn. */
function renderAddress() {
    const selected = addresses.find(/** Callback: Tìm phần tử đầu tiên khớp điều kiện. */ address => String(address.MaDiaChi) === addressId);
    $('checkout-address').hidden = !selected;
    $('checkout-change-address').hidden = !addresses.length;
    $('checkout-login').hidden = Boolean(user); $('checkout-add-address').hidden = !user;
    $('checkout-recipient').textContent = user ? `${user.HoTen} · ${user.SDT}` : '';
    $('checkout-address-badge').textContent = selected?.DiaChiGiao ? 'Địa chỉ chính' : 'Địa chỉ nhận hàng đã chọn';
    $('checkout-street').textContent = selected?.DiaChiCuThe || '';
    $('checkout-locality').textContent = selected ? `${selected.PhuongXa}, ${selected.TinhThanh}` : '';
    $('checkout-address-state').textContent = !user ? 'Đăng nhập để sử dụng địa chỉ nhận hàng trong tài khoản.' : selected ? '' : 'Bạn chưa có địa chỉ nhận hàng. Hãy thêm địa chỉ trước khi giao hàng tận nơi.';
}
/** loadAddresses: Tải địa chỉ nhận hàng của tài khoản hiện tại. */
async function loadAddresses() {
    const attempt = ++addressVersion, account = currentKey;
    $('checkout-address-retry').hidden = true;
    if (!user) { addresses = []; addressId = null; renderAddress(); return; }
    $('checkout-address-state').textContent = 'Đang tải địa chỉ nhận hàng…'; $('checkout-address').hidden = true; $('checkout-change-address').hidden = true;
    try {
        const data = await getAddresses(user.MaNguoiDung);
        if (disposed || attempt !== addressVersion || account !== currentKey) return;
        if (data.code !== 'ADDRESSES_LISTED' || !Array.isArray(data.items)) throw { code: 'INVALID_RESPONSE' };
        addresses = data.items;
        const selected = addresses.find(/** Callback: Tìm phần tử đầu tiên khớp điều kiện. */ address => String(address.MaDiaChi) === addressId) || addresses.find(/** Callback: Tìm phần tử đầu tiên khớp điều kiện. */ address => address.DiaChiGiao) || addresses[0];
        addressId = selected ? String(selected.MaDiaChi) : null; renderAddress();
    } catch (error) {
        if (disposed || attempt !== addressVersion || account !== currentKey) return;
        addresses = []; addressId = null; renderAddress();
        $('checkout-address-state').textContent = error.code === 'SESSION_CHANGED' ? 'Tài khoản đăng nhập đã thay đổi. Vui lòng tải lại thông tin.' : authMessage(error);
        $('checkout-address-retry').hidden = false;
        if (['SESSION_CHANGED', 'UNAUTHENTICATED', 'ACCOUNT_LOCKED'].includes(error.code)) window.dispatchEvent(new Event('focus'));
    }
}
/** renderProducts: Dựng thuốc cùng ảnh và giá của lựa chọn thanh toán. */
function renderProducts(data) {
    $('checkout-products').replaceChildren();
    for (const item of data.items) {
        const row = node('li', undefined, 'checkout-product'); row.dataset.unitId = item.MaDonGia;
        const visual = node('div', 'Chưa có ảnh', 'checkout-product-image');
        if (validHttps(item.HinhAnh)) {
            const image = node('img'); image.src = item.HinhAnh; image.alt = ''; image.width = 64; image.height = 76; image.referrerPolicy = 'no-referrer';
            image.addEventListener('error', /** Callback: Xử lý sự kiện «error» của phần tử. */ () => visual.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true }); visual.replaceChildren(image);
        }
        const detail = node('div', undefined, 'checkout-product-description');
        detail.append(node('h3', item.QuyCachDongGoi ? `${item.TenThuoc} (${item.QuyCachDongGoi})` : item.TenThuoc));
        detail.append(node('p', item.GiaBan === null ? 'Chưa có giá bán' : `${money(item.GiaBan)} / ${item.DonViTinh}`));
        const price = node('div', item.ThanhTien === null ? '—' : money(item.ThanhTien), 'checkout-product-price');
        if (item.KhuyenMai) price.append(node('s', money(BigInt(item.GiaGoc) * BigInt(item.SoLuong))));
        price.append(node('span', `× ${item.SoLuong} ${item.DonViTinh}`)); row.append(visual, detail, price);
        if (item.KhuyenMai && BigInt(item.GiaGoc) > BigInt(item.GiaBan)) {
            const value = Number(item.KhuyenMai.GiaTriGiam);
            const discount = item.KhuyenMai.LoaiGiamGia === true && Number.isFinite(value)
                ? `Giảm ${new Intl.NumberFormat('vi-VN', { maximumFractionDigits: 2 }).format(value)}%`
                : `Giảm ${money(BigInt(item.GiaGoc) - BigInt(item.GiaBan))} / ${item.DonViTinh}`;
            const regular = item.SoLuong - item.SoLuongKhuyenMai;
            row.append(node('p', `${discount} · ${item.KhuyenMai.TenChuongTrinh}: ${item.SoLuongKhuyenMai} ${item.DonViTinh} được ưu đãi${regular ? `; ${regular} ${item.DonViTinh} còn lại tính giá gốc` : ''}.`, 'checkout-product-offer'));
        }
        if (!item.ConHang) row.append(node('p', reorderSelection
            ? 'Không đủ tồn kho còn hạn cho số lượng này. Hãy trở về Đơn hàng của tôi để chọn lại.'
            : 'Không đủ tồn kho còn hạn cho số lượng này. Hãy trở về giỏ hàng để điều chỉnh.', 'checkout-product-unavailable'));
        $('checkout-products').append(row);
    }
    $('checkout-product-count').textContent = `${new Set(data.items.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ item => String(item.MaThuoc))).size} loại sản phẩm`;
    const total = BigInt(data.total);
    const original = data.items.reduce(/** Callback: Gộp các phần tử thành giá trị tổng hợp. */ (sum, item) => sum + BigInt(item.GiaGoc ?? item.GiaBan ?? 0) * BigInt(item.SoLuong), 0n);
    const available = data.items.every(/** Callback: Kiểm tra mọi phần tử đáp ứng điều kiện. */ item => item.GiaBan !== null && item.ConHang === true);
    $('checkout-original').textContent = available ? money(original) : '—'; $('checkout-total').textContent = available ? money(total) : '—';
    $('checkout-discount').textContent = `−${money(original - total)}`; $('checkout-discount-row').hidden = !available || original <= total;
    const offers = new Set(data.items.filter(/** Callback: Giữ các phần tử đáp ứng điều kiện. */ item => item.KhuyenMai).map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ item => item.KhuyenMai.MaChuongTrinh));
    $('checkout-offers').textContent = `Đã áp dụng ${offers.size} ưu đãi cho sản phẩm được chọn.`; $('checkout-offers').hidden = !available || original <= total;
    $('checkout-state').textContent = available ? '' : reorderSelection
        ? 'Một số sản phẩm đã thay đổi tình trạng tồn kho. Vui lòng trở về Đơn hàng của tôi để chọn lại.'
        : 'Một số sản phẩm đã thay đổi tình trạng tồn kho. Vui lòng kiểm tra lại giỏ hàng.';
}
/** loadQuote: Tải giá dự kiến của lựa chọn thuốc và tùy chọn dùng xu. */
async function loadQuote() {
    if (activeOrderId || submitting) return;
    ready = false; quoteTotal = null; updateComplete();
    const attempt = ++quoteVersion;
    $('checkout-layout').hidden = true; $('checkout-retry').hidden = true;
    if (!selectedUnits.length && !reorderSelection && !offerSelection) { $('checkout-state').textContent = invalidSelection ? 'Đường dẫn sản phẩm chưa hợp lệ. Trở về giỏ hàng để chọn lại.' : 'Chưa có sản phẩm được chọn. Trở về giỏ hàng và chọn sản phẩm muốn mua.'; return; }
    if ((reorderSelection || offerSelection) && !user) { $('checkout-state').textContent = 'Đăng nhập đúng tài khoản để xác nhận sản phẩm được chọn.'; return; }
    $('checkout-state').textContent = 'Đang kiểm tra giá và sản phẩm đã chọn…';
    try {
        const data = offerSelection ? await quoteChatOffer(offerSelection) : reorderSelection
            ? await quoteReorder(reorderSelection.orderId, reorderSelection.lineIds, user.MaNguoiDung)
            : await quoteCart(selectedUnits);
        if (disposed || attempt !== quoteVersion) return;
        if (data.code !== 'CART_LISTED' || !Array.isArray(data.items) || data.total === undefined) throw { code: 'INVALID_RESPONSE' };
        if (!reorderSelection && !offerSelection && (data.items.length !== selectedUnits.length || data.items.some(/** Callback: Kiểm tra có phần tử đáp ứng điều kiện. */ item => !selectedUnits.includes(item.MaDonGia)))) {
            $('checkout-state').textContent = 'Giỏ hàng đã thay đổi hoặc sản phẩm đã được xóa. Trở về giỏ hàng để chọn lại.'; return;
        }
        renderProducts(data); $('checkout-layout').hidden = false;
        ready = data.items.length > 0 && data.items.every(/** Callback: Kiểm tra mọi phần tử đáp ứng điều kiện. */ item => item.GiaBan !== null && item.ConHang === true);
        quoteTotal = BigInt(data.total); updateRedemption(); updateComplete();
    } catch (error) {
        if (disposed || attempt !== quoteVersion) return;
        const reorderErrors = { ORDER_NOT_FOUND: 'Không tìm thấy đơn hàng thuộc tài khoản của bạn.',
            ORDER_NOT_REORDERABLE: 'Chỉ mua lại đơn đã giao hoặc đã hủy.',
            INVALID_REQUEST: 'Lựa chọn mua lại không còn hợp lệ. Hãy trở về Đơn hàng của tôi để chọn lại.' };
        const offerErrors = { OUT_OF_STOCK: 'Sản phẩm trong thẻ tư vấn không còn đủ hàng. Hãy nhờ dược sĩ kiểm tra lại.',
            CHAT_OFFER_NOT_FOUND: 'Không tìm thấy thẻ tư vấn thuộc tài khoản này.' };
        $('checkout-state').textContent = (offerSelection && offerErrors[error.code]) || (reorderSelection && reorderErrors[error.code]) || cartErrorMessage(error);
        $('checkout-retry').hidden = false;
    }
}
/** receive: Tiếp nhận sự kiện thay đổi dữ liệu hoặc phiên để đồng bộ trang. */
function receive(next, force = false) {
    sessionVersion++;
    const changed = !known || currentKey !== key(next);
    if (known && changed) {
        pointsVersion++; pointsBalance = null; quoteTotal = null; $('checkout-use-points').checked = false;
        $('checkout-points').hidden = true; $('checkout-points-discount-row').hidden = true;
        ready = false; updateComplete(); resetOrder();
        if (currentKey !== 'guest') $('checkout-note').value = '';
        addresses = []; addressId = null;
        $('checkout-products').replaceChildren(); $('checkout-layout').hidden = true;
        if ($('checkout-address-dialog').open) $('checkout-address-dialog').close();
        $('checkout-address-options').replaceChildren();
        for (const id of ['checkout-original', 'checkout-discount', 'checkout-total']) $(id).textContent = '—';
    }
    user = next || null; currentKey = key(user); known = true;
    if (activeOrderId) { $('checkout-layout').hidden = true; $('checkout-state').textContent = user ? '' : 'Đăng nhập đúng tài khoản để xem đơn hàng.'; if (user) checkPayment(); }
    else if (changed || force) { renderAddress(); loadQuote(); loadAddresses(); loadPoints(); }
    else $('checkout-recipient').textContent = user ? `${user.HoTen} · ${user.SDT}` : '';
}
/** initialize: Khởi tạo dữ liệu và các thành phần của trang theo phiên. */
async function initialize() {
    const attempt = ++sessionVersion;
    try { const data = await getSession(); if (!disposed && attempt === sessionVersion) receive(data.user, true); }
    catch (error) {
        if (disposed || attempt !== sessionVersion) return;
        if (['UNAUTHENTICATED', 'ACCOUNT_LOCKED', 'FORBIDDEN'].includes(error.code)) receive(null, true);
        else { $('checkout-state').textContent = authMessage(error); $('checkout-retry').hidden = false; }
    }
}
$('checkout-change-address').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => {
    $('checkout-address-options').replaceChildren(node('legend', 'Địa chỉ nhận hàng của bạn', 'sr-only'));
    addressChoice = addressId;
    for (const address of addresses) {
        const label = node('label'), input = node('input'); input.type = 'radio'; input.name = 'delivery-address'; input.value = String(address.MaDiaChi); input.checked = input.value === addressId;
        input.addEventListener('change', /** Callback: Xử lý sự kiện «change» của phần tử. */ () => { addressChoice = input.value; });
        label.append(input, node('span', `${address.DiaChiCuThe}, ${address.PhuongXa}, ${address.TinhThanh}${address.DiaChiGiao ? ' · Địa chỉ chính' : ''}`)); $('checkout-address-options').append(label);
    }
    $('checkout-address-dialog').showModal(); ($('checkout-address-options').querySelector('input:checked') || $('checkout-address-close')).focus();
});
$('checkout-address-done').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (addresses.some(/** Callback: Kiểm tra có phần tử đáp ứng điều kiện. */ address => String(address.MaDiaChi) === addressChoice)) { addressId = addressChoice; renderAddress(); } $('checkout-address-dialog').close(); });
$('checkout-address-close').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => $('checkout-address-dialog').close());
$('checkout-address-dialog').addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => { if (!$('checkout-change-address').hidden) $('checkout-change-address').focus({ preventScroll: true }); });
$('checkout-login').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => $('login-button').click());
$('checkout-address-retry').addEventListener('click', loadAddresses);
$('checkout-retry').addEventListener('click', initialize);
$('checkout-payment-check').addEventListener('click', checkPayment);
$('checkout-open-payment').addEventListener('click', openPayment);
$('checkout-use-points').addEventListener('change', updateRedemption);
$('checkout-points-retry').addEventListener('click', loadPoints);
$('checkout-complete').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
    if (submitting || !ready || activeOrderId) return;
    if (!user) { $('checkout-complete-note').textContent = 'Đăng nhập để tạo đơn hàng.'; $('login-button').click(); return; }
    const receipt = document.querySelector('input[name="receipt"]:checked').value;
    if (receipt === 'delivery' && !addressId) { $('checkout-complete-note').textContent = 'Hãy chọn địa chỉ nhận hàng trước khi đặt hàng.'; return; }
    submitting = true; updateComplete();
    $('checkout-complete-note').textContent = 'Đang tạo đơn hàng…';
    const account = currentKey;
    try {
        const values = {
            DoiDiem: $('checkout-use-points').checked && pointsBalance !== null && pointsBalance > 0n && quoteTotal >= 10n,
            PhuongThucThanhToan: document.querySelector('input[name="payment"]:checked').value === 'cod' ? 0 : 1,
            HinhThucNhanHang: receipt, MaDiaChi: receipt === 'delivery' ? addressId : null,
            GhiChu: $('checkout-note').value, TongThanhToan: totalToPay };
        const data = offerSelection ? await checkoutChatOffer(offerSelection, values, user.MaNguoiDung) : reorderSelection
            ? await checkoutReorder(reorderSelection.orderId, { ...values, MaChiTiet: reorderSelection.lineIds }, user.MaNguoiDung)
            : await createOrder({ ...values, MaDonGia: selectedUnits }, user.MaNguoiDung);
        if (disposed || account !== currentKey) return;
        renderOrder(data.order);
        history.replaceState(null, '', `checkout.html?order=${encodeURIComponent(activeOrderId)}`);
        $('checkout-result-title').focus(); if (!offerSelection) window.dispatchEvent(new Event('cart-changed'));
        if (data.order.PhuongThucThanhToan === 1) await openPayment();
        else location.assign(`order-detail.html?order=${encodeURIComponent(activeOrderId)}`);
    } catch (error) {
        if (disposed || account !== currentKey) return;
        const messages = { PRODUCT_DISCONTINUED: 'Có thuốc đã ngưng sử dụng. Hãy quay lại giỏ hàng hoặc danh sách mua lại để chọn sản phẩm còn khả dụng.',
            PAYMENT_NOT_CONFIGURED: 'Thanh toán QR chưa được cấu hình. Vui lòng chọn thanh toán khi nhận hàng.',
            GATEWAY_NOT_CONFIGURED: paymentMessage(error), GATEWAY_CONFIG_INVALID: paymentMessage(error),
            GATEWAY_PRODUCTION_DISABLED: paymentMessage(error),
            GATEWAY_ENVIRONMENT_COLLISION: paymentMessage(error),
            QUOTE_CHANGED: 'Giá hoặc số dư xu đã thay đổi. Hãy tải lại trang để kiểm tra trước khi đặt hàng.',
            POINTS_UNAVAILABLE: 'Số dư xu không còn đủ để đổi. Hãy tải lại trang để kiểm tra.',
            CART_CHANGED: 'Giỏ hàng đã thay đổi hoặc đơn đã được tạo. Hãy kiểm tra trước khi đặt lại.',
            OUT_OF_STOCK: offerSelection ? 'Thẻ tư vấn không còn đủ hàng. Hãy nhờ dược sĩ kiểm tra lại.' : reorderSelection ? 'Không đủ tồn kho. Hãy trở về Đơn hàng của tôi để chọn lại.' : 'Không đủ tồn kho. Hãy trở về giỏ hàng để điều chỉnh.',
            CHAT_OFFER_NOT_FOUND: 'Không tìm thấy thẻ tư vấn thuộc tài khoản này.',
            ORDER_NOT_FOUND: 'Không tìm thấy đơn hàng thuộc tài khoản của bạn.',
            ORDER_NOT_REORDERABLE: 'Chỉ mua lại đơn đã giao hoặc đã hủy.',
            ADDRESS_NOT_FOUND: 'Địa chỉ không còn tồn tại. Hãy tải lại và chọn địa chỉ.',
            QR_AMOUNT_INVALID: 'Đơn có tổng tiền bằng 0. Vui lòng chọn thanh toán khi nhận hàng.',
            CONSULTATION_REQUIRED: 'Sản phẩm cần dược sĩ tư vấn. Hãy mở Nhắn tin để được hỗ trợ.',
            CONNECTION_FAILED: 'Mất kết nối khi tạo đơn; đơn có thể đã được lưu. Không tự động gửi lại. Hãy kiểm tra trước khi đặt lại.' };
        $('checkout-complete-note').textContent = messages[error.code] || authMessage(error);
        if (['CONNECTION_FAILED', 'CART_CHANGED', 'QUOTE_CHANGED', 'OUT_OF_STOCK', 'PRODUCT_DISCONTINUED', 'POINTS_UNAVAILABLE'].includes(error.code)) ready = false;
    } finally { submitting = false; updateComplete(); }
});
for (const input of document.querySelectorAll('input[name="receipt"]')) input.addEventListener('change', showReceipt);
for (const input of document.querySelectorAll('input[name="payment"]')) input.addEventListener('change', showPayment);
window.addEventListener('auth-changed', /** Callback: Xử lý sự kiện «auth-changed» của phần tử. */ event => { if (!disposed) receive(event.detail?.user); });
window.addEventListener('cart-changed', loadQuote);
window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => { disposed = true; clearTimeout(paymentTimer); quoteVersion++; addressVersion++; sessionVersion++; });
window.addEventListener('pageshow', /** Callback: Xử lý sự kiện «pageshow» của phần tử. */ event => { if (event.persisted) { disposed = false; paymentRedirecting = false; initialize(); } });
showReceipt(); showPayment(); initialize();
