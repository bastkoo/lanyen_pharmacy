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
