/** Điều phối dữ liệu và sự kiện cho trang chủ công khai. */
import { setupPublicCatalog } from '../components/public-catalog.js';
import { publicProductsUrl } from '../utils/public-catalog-filters.js';
import { setupCartBadge } from '../components/cart.js';

import { setupPublicSale } from '../components/public-sale.js';


setupPublicSale();
setupCartBadge();

/** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
const $ = id => document.getElementById(id);
if ($('public-categories-grid')) setupPublicCatalog();

const header = document.querySelector('.site-header');
const headerSize = new ResizeObserver(/** Callback: Thực hiện bước xử lý được truyền cho thành phần hiện tại. */ () => {
    const height = Math.ceil(header.getBoundingClientRect().height);
    document.body.style.setProperty('--public-header-height', `${height}px`);
    document.body.style.setProperty('--public-header-offset', `${height + 16}px`);
});
headerSize.observe(header);
window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => headerSize.disconnect());
window.addEventListener('pageshow', /** Callback: Xử lý sự kiện «pageshow» của phần tử. */ event => { if (event.persisted) headerSize.observe(header); });

$('public-search-form').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
    event.preventDefault();
    const input = $('public-search'), value = input.value.trim();
    if (!value || [...value].length > 255 || value.includes('\0')) {
        $('public-search-status').textContent = 'Nhập từ khóa từ 1 đến 255 ký tự để tìm kiếm, không chứa ký tự NUL.';
        input.setAttribute('aria-invalid', 'true'); input.focus(); return;
    }
    input.removeAttribute('aria-invalid');
    window.location.assign(`../customer/${publicProductsUrl({ search: value })}`);
});
$('public-search').addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => { $('public-search').removeAttribute('aria-invalid'); $('public-search-status').textContent = ''; });
const comingSoon = {
    orders: ['Đơn hàng của tôi', 'Chức năng xem đơn hàng đang được hoàn thiện.'],
    addresses: ['Địa chỉ nhận hàng', 'Chức năng quản lý địa chỉ nhận hàng đang được hoàn thiện.'],
    shopping: ['Hướng dẫn mua hàng', 'Hướng dẫn mua hàng đang được chuẩn bị và sẽ được công bố khi chức năng mua hàng trực tuyến sẵn sàng.'],
    privacy: ['Chính sách bảo mật', 'Nội dung chính sách bảo mật đang được chuẩn bị để công bố.'],
    terms: ['Điều khoản sử dụng', 'Nội dung điều khoản sử dụng đang được chuẩn bị để công bố.']
};
const dialog = $('feature-dialog');
let opener;
for (const button of document.querySelectorAll('[data-coming]')) {
    button.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => {
        const content = comingSoon[button.dataset.coming];
        if (!content) return;
        opener = button.closest('.customer-account')?.querySelector('#account-avatar-button') || button;
        $('feature-title').textContent = content[0];
        $('feature-description').textContent = content[1];
        dialog.showModal(); $('feature-done').focus();
    });
}
for (const id of ['feature-close', 'feature-done']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => dialog.close());
dialog.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => {
    if (event.key !== 'Tab') return;
    const first = $('feature-close'), last = $('feature-done');
    if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
    else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
});
dialog.addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => { if (!dialog.open && opener?.isConnected) opener.focus(); });
