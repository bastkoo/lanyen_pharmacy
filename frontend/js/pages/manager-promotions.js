/** Điều phối dữ liệu và sự kiện cho cấu hình chương trình khuyến mãi. */
import { notifyManager } from '../components/manager-state.js';
import * as api from '../api/promotions.js';
import { setupLiveSearch } from '../utils/live-search.js';
import { getProducts, getProduct } from '../api/products.js';
import { getCategories } from '../api/categories.js';
import { getExpiry } from '../api/inventory.js';
import { ApiError } from '../api/auth.js';
import { validHttps } from '../utils/product-validation.js';
import { formatBatchDate, vietnamToday } from '../utils/batch-validation.js';
import { PROMOTION_STATUSES, PROMOTION_NEAR_EXPIRY_DAYS, promotionStatus, sortPromotions, validatePromotion, validatePromotionItem, formatPromotionDiscount, promotionError, summarizePromotionStock, formatNearExpiryText } from '../utils/promotion-validation.js';
import { stockNode as n, setupStockTable } from '../components/stock-table.js';

/** setupPromotions: Khởi tạo danh sách chương trình, chọn thuốc và cấu hình các mức ưu đãi. */
export function setupPromotions({ root, onAccessError }) {
    const $ = /** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */ id => document.getElementById(id), dialog = $('promotion-dialog');
    const programFields = [['TenChuongTrinh', 'Tên chương trình', 'text'], ['NgayBatDau', 'Ngày bắt đầu', 'date'], ['NgayKetThuc', 'Ngày kết thúc', 'date']];
    const fieldNames = [...programFields.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ item => item[0]), 'MaThuoc', 'LoaiGiamGia', 'GiaTriGiam', 'SoLuong'];
    let active = false, programs = [], listReady = false, page = 1, filters = { search: '', status: '' };
    let detailId, current, items = [], itemsReady = false, itemPage = 1, products = new Map();
    let stockReady = false, stockMap = new Map(), stockPriorityIds = [], stockTask;
    let mode, targetId, opener, ready = false, busy = false, pickerSearch = '', pickerReady = false;
    let pickerLoading = false, pickerStreams = [], pickerIndex = 0, pickerSeen = new Set();
    let pickerCategories = [], pickerCategoriesTask, pickerCategoryError = false;
    function expandPicker(open, focus = false) {
        $('promotion-picker-panel').hidden = !open;
        $('promotion-picker-toggle').setAttribute('aria-expanded', String(open));
        if (focus) (open ? $('promotion-product-search') : $('promotion-picker-toggle')).focus({ preventScroll: true });
        if (open) requestAnimationFrame(pickerMayLoadMore);
    }
    const cancelSearch = setupLiveSearch({ input: $('promotions-search'), form: $('promotions-filters'), /** isActive: Kiểm tra màn hình còn hoạt động trước khi tìm kiếm hoặc cập nhật. */ isActive: () => active && !detailId, filters: [$('promotions-status')] });
    const cancelPickerSearch = setupLiveSearch({ input: $('promotion-product-search'), onSearch: searchPicker, /** isActive: Kiểm tra màn hình còn hoạt động trước khi tìm kiếm hoặc cập nhật. */ isActive: () => active && dialog.open && mode === 'item-create' && !busy });
    const slots = new Map();
    /** begin: Bắt đầu lượt xử lý mới, vô hiệu kết quả của lượt trước. */
    function begin(key) {
        const old = slots.get(key); old?.controller.abort();
        const value = { version: (old?.version || 0) + 1, controller: new AbortController() }; slots.set(key, value);
        return { version: value.version, signal: value.controller.signal };
    }
    /** cancel: Hủy tác vụ hoặc lịch xử lý đang chờ. */
    function cancel(key) { const old = slots.get(key); old?.controller.abort(); slots.set(key, { version: (old?.version || 0) + 1, controller: new AbortController() }); }
    /** alive: Kiểm tra lượt tải còn hiệu lực trước khi cập nhật giao diện. */
    const alive = (key, attempt) => active && slots.get(key)?.version === attempt.version;
    /** access: Chuyển lỗi xác thực, quyền truy cập về bộ xử lý của màn hình. */
    function access(error) {
        if (['UNAUTHENTICATED', 'FORBIDDEN', 'ACCOUNT_LOCKED'].includes(error.code)) { onAccessError(error); return true; }
        return false;
    }
    /** feedback: Hiển thị phản hồi thành công hoặc lỗi của tác vụ. */
    function feedback(text = '') { if (text) notifyManager(text); $('promotions-feedback').textContent = ''; $('promotions-feedback').hidden = true; }
    /** checkProgram: Kiểm tra dữ liệu chương trình từ API trước khi hiển thị. */
    function checkProgram(value) { if (!value || !Number.isInteger(value.MaChuongTrinh) || value.MaChuongTrinh < 1 || Object.keys(validatePromotion(value).errors).length) throw new ApiError('INVALID_RESPONSE'); }
    /** checkItem: Kiểm tra thuốc khuyến mãi nhận từ API. */
    function checkItem(value, id) {
        if (!value || value.MaChuongTrinh !== id || !Number.isInteger(value.MaThuoc) || value.MaThuoc < 1 || !Number.isInteger(value.SoLuong) || value.SoLuong < 0 || value.SoLuong > 2147483647) throw new ApiError('INVALID_RESPONSE');
        formatPromotionDiscount(value);
    }
    /** allPages: Tải và ghép các trang dữ liệu thành tập lựa chọn đầy đủ. */
    async function allPages(fetchPage, expected, signal) {
        const result = []; let expectedPages, expectedTotal;
        for (let next = 1; ; next++) {
            const data = await fetchPage({ page: next, per_page: 100 }, { signal });
            if (signal.aborted) throw new ApiError('REQUEST_ABORTED');
            if (data.code !== expected || !Array.isArray(data.items) || data.page !== next || !Number.isInteger(data.pages) || data.pages < 0 || !Number.isInteger(data.total) || data.total < 0) throw new ApiError('INVALID_RESPONSE');
            if (next === 1) { expectedPages = data.pages; expectedTotal = data.total; }
            if (data.pages !== expectedPages || data.total !== expectedTotal) throw new ApiError('INVALID_RESPONSE');
            result.push(...data.items);
            if (next >= expectedPages) break;
        }
        if (result.length !== expectedTotal) throw new ApiError('INVALID_RESPONSE');
        return result;
    }
    /** listState: Hiển thị trạng thái và thông báo của danh sách. */
    function listState(text, error = false) {
        $('promotions-state').hidden = false; $('promotions-scroll').hidden = true; $('promotions-state-text').textContent = text;
        $('promotions-retry').hidden = !error; $('promotions-prev').disabled = $('promotions-next').disabled = true;
    }
    /** drawList: Dựng danh sách chương trình với thời gian và trạng thái. */
    function drawList() {
        if (!listReady) return;
        const today = vietnamToday(), term = filters.search.toLocaleLowerCase('vi');
        const found = sortPromotions(programs.filter(/** Callback: Giữ các phần tử đáp ứng điều kiện. */ item => item.TenChuongTrinh.toLocaleLowerCase('vi').includes(term) && (!filters.status || promotionStatus(item, today) === filters.status)), today);
        const pages = Math.ceil(found.length / 20); page = Math.max(1, Math.min(page, pages || 1)); $('promotions-body').replaceChildren();
        for (const [index, value] of found.slice((page - 1) * 20, page * 20).entries()) {
            const row = n('tr'), name = n('th'), actions = n('td'); name.scope = 'row'; name.append(n('strong', value.TenChuongTrinh));
            for (const [action, label] of [['view', 'Xem'], ['edit', 'Sửa'], ['delete', 'Xóa']]) {
                const button = n('button', label, `categories-action${action === 'delete' ? ' categories-action--delete' : ''}`); button.type = 'button'; button.dataset.promotionAction = action; button.dataset.id = value.MaChuongTrinh; button.setAttribute('aria-label', `${label} chương trình ${value.TenChuongTrinh}`); actions.append(button);
            }
            row.append(n('td', String((page - 1) * 20 + index + 1)), name, n('td', formatBatchDate(value.NgayBatDau), 'stock-date'), n('td', formatBatchDate(value.NgayKetThuc), 'stock-date'), n('td', PROMOTION_STATUSES[promotionStatus(value, today)]), actions); $('promotions-body').append(row);
        }
        $('promotions-count').textContent = `${found.length} / ${programs.length} chương trình · Ngày Việt Nam: ${formatBatchDate(today)}`;
        $('promotions-page').textContent = pages ? `Trang ${page} / ${pages}` : '';
        if (!found.length) listState(programs.length ? 'Không có chương trình phù hợp. Thử đổi tên hoặc trạng thái.' : 'Chưa có chương trình. Tạo chương trình để bắt đầu.');
        else { $('promotions-state').hidden = true; $('promotions-scroll').hidden = false; }
        $('promotions-prev').disabled = page <= 1; $('promotions-next').disabled = page >= pages;
    }
    /** loadList: Tải danh sách theo bộ lọc và trang hiện tại. */
    async function loadList() {
        if (!active) return;
        const attempt = begin('list'); listReady = false; programs = []; $('promotions-body').replaceChildren(); $('promotions-count').textContent = ''; $('promotions-page').textContent = '';
        $('promotions-list-view').setAttribute('aria-busy', 'true'); listState('Đang tải đầy đủ chương trình để tìm kiếm và lọc…');
        try {
            const data = await allPages(api.getPromotions, 'PROMOTIONS_LISTED', attempt.signal);
            if (!alive('list', attempt)) return;
            data.forEach(checkProgram); if (new Set(data.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ item => item.MaChuongTrinh)).size !== data.length) throw new ApiError('INVALID_RESPONSE');
            programs = data; listReady = true; drawList();
        } catch (error) { if (alive('list', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) listState(promotionError(error), true); }
        finally { if (alive('list', attempt)) $('promotions-list-view').setAttribute('aria-busy', 'false'); }
    }
    /** formatStockCount: Định dạng số lượng tồn sản phẩm. */
    const formatStockCount = value => new Intl.NumberFormat('vi-VN').format(value);
    /** stockMetaElements: Tạo các nhãn tồn còn hạn và số lượng sắp hết hạn (~5 tháng) của thuốc. */
    function stockMetaElements(productId) {
        if (!stockReady) return [];
        const entry = stockMap.get(productId);
        const usable = entry?.usableStock || 0;
        const nodes = [n('span', `Tổng còn lại (còn hạn): ${formatStockCount(usable)} sản phẩm`, 'promotion-picker-stock')];
        const nearText = formatNearExpiryText(entry);
        if (nearText) nodes.push(n('span', nearText, 'promotion-picker-expiring'));
        return nodes;
    }
    /** renderSelectedProductStock: Hiển thị thông tin thuốc và tồn còn hạn / sắp hết hạn trong hộp thoại. */
    function renderSelectedProductStock(productId, includeIdentity = false) {
        const target = $('promotion-selected-product'); target.replaceChildren();
        if (includeIdentity) target.append(n('span', `${products.get(productId)?.TenThuoc || 'Chưa tải được tên thuốc'} · Mã vạch: ${products.get(productId)?.MaVach || 'Chưa có'}`));
        target.append(...stockMetaElements(productId));
        target.hidden = target.childElementCount === 0;
    }
    /** loadStockInfo: Tải các lô còn hạn sử dụng để tính tổng tồn còn hạn và ưu tiên thuốc còn ~5 tháng hết hạn. */
    async function loadStockInfo() {
        const attempt = begin('stock'); stockReady = false; stockMap = new Map(); stockPriorityIds = [];
        try {
            let asOf = vietnamToday();
            const batches = await allPages(async (query, options) => {
                const data = await getExpiry({ ...query, status: 'expiring', days: 36500 }, options);
                if (typeof data.as_of === 'string') asOf = data.as_of;
                return data;
            }, 'EXPIRING_BATCHES_LISTED', attempt.signal);
            if (!alive('stock', attempt)) return;
            const summary = summarizePromotionStock(batches, asOf, PROMOTION_NEAR_EXPIRY_DAYS);
            stockMap = summary.map; stockPriorityIds = summary.priorityIds; stockReady = true;
            if (itemsReady && detailId) {
                const visible = items.slice((itemPage - 1) * 20, itemPage * 20);
                itemTable.render({ items: visible, total: items.length, page: itemPage, pages: Math.ceil(items.length / 20) });
            }
            if (dialog.open && mode === 'item-edit' && ready && Number.isInteger(targetId)) renderSelectedProductStock(targetId, true);
            else if (dialog.open && mode === 'item-create' && Number($('promotion-MaThuoc').value) > 0) renderSelectedProductStock(Number($('promotion-MaThuoc').value), false);
        } catch (error) {
            if (alive('stock', attempt) && error.code !== 'REQUEST_ABORTED') access(error);
        }
    }
    /** itemRow: Dựng hàng thuốc đã chọn vào chương trình. */
    const itemRow = item => {
        const row = n('tr'), name = n('th'), identity = n('div', undefined, 'promotion-item-identity'), product = products.get(item.MaThuoc); name.scope = 'row';
        if (validHttps(product?.HinhAnh)) { const image = n('img'); image.src = product.HinhAnh; image.alt = `Ảnh ${product.TenThuoc}`; image.referrerPolicy = 'no-referrer'; image.addEventListener('error', /** Callback: Xử lý sự kiện «error» của phần tử. */ () => { image.hidden = true; }); identity.append(image); }
        const text = n('div'); text.append(n('strong', product.TenThuoc), n('span', `Mã vạch: ${product.MaVach || 'Chưa có'}`), ...stockMetaElements(item.MaThuoc)); identity.append(text); name.append(identity);
        const actions = n('td');
        for (const [action, label] of [['edit', 'Sửa'], ['delete', 'Xóa']]) {
            const button = n('button', label, `categories-action${action === 'delete' ? ' categories-action--delete' : ''}`); button.type = 'button'; button.dataset.itemAction = action; button.dataset.id = item.MaThuoc; button.setAttribute('aria-label', `${label} khuyến mãi của ${product.TenThuoc}`); actions.append(button);
        }
        row.append(name, n('td', item.LoaiGiamGia ? 'Phần trăm' : 'Tiền trực tiếp'), n('td', formatPromotionDiscount(item), 'stock-number'), n('td', new Intl.NumberFormat('vi-VN').format(item.SoLuong), 'stock-number'), n('td', item.SoLuong ? 'Còn số lượng áp dụng' : 'Hết số lượng áp dụng'), actions); return row;
    };
    itemRow.search = /** Callback: Thực hiện bước xử lý được truyền cho thành phần hiện tại. */ item => `${products.get(item.MaThuoc)?.TenThuoc || ''} ${products.get(item.MaThuoc)?.MaVach || ''}`;
    const itemTable = setupStockTable({ root: $('promotion-items-table'), id: 'promotion-items', title: 'Thuốc trong chương trình', description: 'Chỉ cấu hình mức giảm và số lượng; chưa tính giá sau giảm.', columns: [['Thuốc'], ['Loại giảm'], ['Giá trị giảm', true], ['Số lượng còn áp dụng', true], ['Trạng thái số lượng'], ['Thao tác']], filterLabel: 'Lọc tên / mã vạch trong trang này', /** onLoad: Cung cấp cách tải lại bảng khi đổi trang hoặc thử lại. */ onLoad: next => loadItems(next), renderRow: itemRow });
    /** loadItems: Tải thuốc đã cấu hình trong chương trình hiện tại. */
    async function loadItems(next = itemPage) {
        if (!active || !current) return;
        const id = detailId, attempt = begin('items'); itemsReady = false; $('promotion-item-add').disabled = true; itemTable.loading(); itemPage = next;
        try {
            const data = await allPages(/** Callback: Cung cấp bước xử lý cho allPages trong luồng hiện tại. */ (query, options) => api.getPromotionItems(id, query, options), 'PROMOTION_ITEMS_LISTED', attempt.signal);
            if (!alive('items', attempt) || id !== detailId) return;
            data.forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ item => checkItem(item, id)); if (new Set(data.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ item => item.MaThuoc)).size !== data.length) throw new ApiError('INVALID_RESPONSE');
            itemPage = Math.max(1, Math.min(next, Math.ceil(data.length / 20) || 1)); const visible = data.slice((itemPage - 1) * 20, itemPage * 20);
            await Promise.all(visible.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ async item => {
                if (products.has(item.MaThuoc)) return;
                const result = await getProduct(item.MaThuoc, { signal: attempt.signal });
                if (!alive('items', attempt) || id !== detailId) return;
                if (result.product?.MaThuoc !== item.MaThuoc || typeof result.product.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                products.set(item.MaThuoc, result.product);
            }));
            if (!alive('items', attempt) || id !== detailId) return;
            items = data; itemsReady = true; itemTable.render({ items: visible, total: data.length, page: itemPage, pages: Math.ceil(data.length / 20) }); $('promotion-item-add').disabled = false;
        } catch (error) { if (alive('items', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) itemTable.error(promotionError(error)); }
    }
    /** drawIdentity: Hiển thị tên, thời gian và trạng thái chương trình. */
    function drawIdentity() {
        const root = $('promotion-identity'); root.replaceChildren(); const heading = n('h2', current.TenChuongTrinh); heading.id = 'promotion-detail-title'; heading.tabIndex = -1;
        const dates = n('dl');
        for (const [label, value] of [['Bắt đầu', formatBatchDate(current.NgayBatDau)], ['Kết thúc', formatBatchDate(current.NgayKetThuc)], ['Trạng thái', PROMOTION_STATUSES[promotionStatus(current)]]]) { const wrap = n('div'); wrap.append(n('dt', label), n('dd', value)); dates.append(wrap); }
        root.append(n('p', 'CHƯƠNG TRÌNH', 'manager-eyebrow'), heading, dates);
    }
    /** openDetail: Mở cấu hình chi tiết chương trình khuyến mãi. */
    async function openDetail(id) {
        if (!active || busy) return;
        feedback();
        closeDialog(); cancel('items'); cancel('stock'); const attempt = begin('detail'); detailId = id; current = undefined; items = []; products.clear(); itemsReady = false; itemPage = 1;
        stockReady = false; stockMap = new Map(); stockPriorityIds = []; stockTask = undefined;
        $('promotions-list-view').hidden = true; $('promotion-detail-view').hidden = false; $('promotion-identity').replaceChildren(); $('promotion-item-add').disabled = true;
        $('promotion-detail-status').textContent = 'Đang tải thông tin chương trình…'; $('promotion-detail-retry').hidden = true; itemTable.clear('Đang chờ thông tin chương trình.');
        try {
            const data = await api.getPromotion(id, { signal: attempt.signal });
            if (!alive('detail', attempt)) return;
            checkProgram(data.promotion); if (data.promotion.MaChuongTrinh !== id) throw new ApiError('INVALID_RESPONSE');
            current = data.promotion; drawIdentity(); $('promotion-detail-status').textContent = ''; $('promotion-detail-title').focus(); stockTask = loadStockInfo(); loadItems(1);
        } catch (error) { if (alive('detail', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) { $('promotion-detail-status').textContent = promotionError(error); $('promotion-detail-retry').hidden = false; } }
    }
    /** showList: Quay về danh sách và ẩn vùng chi tiết hiện tại. */
    function showList() {
        if (busy) return; feedback(); cancel('detail'); cancel('items'); cancel('stock'); current = undefined; detailId = undefined; items = []; itemsReady = false; stockReady = false; stockMap = new Map(); stockPriorityIds = []; stockTask = undefined;
        $('promotion-detail-view').hidden = true; $('promotions-list-view').hidden = false; $('promotions-list-title').focus(); loadList();
    }
    for (const [key, label, type] of programFields) {
        const wrap = n('div'), caption = n('label', `${label} *`), input = n('input', undefined, 'categories-input'), error = n('p', '', 'category-dialog__error');
        input.id = `promotion-${key}`; input.name = key; input.type = type; input.required = true; caption.htmlFor = input.id; error.id = `${input.id}-error`; error.setAttribute('role', 'status'); input.setAttribute('aria-describedby', error.id); wrap.append(caption, input, error); $('promotion-program-fields').append(wrap);
    }
    /** clearErrors: Xóa lỗi các trường trước lần kiểm tra tiếp theo. */
    function clearErrors() { $('promotion-dialog-error').textContent = ''; for (const key of fieldNames) { $(`promotion-${key}-error`).textContent = ''; $(`promotion-${key}`).removeAttribute('aria-invalid'); } }
    /** discountLabel: Đổi nhãn và kiểu nhập theo hình thức giảm giá. */
    function discountLabel() {
        const percent = $('promotion-LoaiGiamGia').value === 'true'; $('promotion-discount-label').textContent = `Giá trị giảm (${percent ? '%' : 'VND'}) *`;
        $('promotion-discount-help').textContent = percent ? 'Số nguyên từ 1 đến 100.' : 'Giảm tiền trực tiếp; tối đa hai chữ số lẻ, dùng dấu chấm thập phân. Không tự làm tròn.';
    }
    /** hasNoUsableStock: Kiểm tra thuốc đã hết tồn còn hạn (= 0) khi đã tải dữ liệu tồn kho. */
    const hasNoUsableStock = productId => stockReady && (stockMap.get(productId)?.usableStock || 0) <= 0;
    /** setBusy: Khóa hoặc mở điều khiển khi đang xử lý tác vụ. */
    function setBusy(value) {
        busy = value; dialog.setAttribute('aria-busy', String(value)); for (const element of dialog.querySelectorAll('button,input,select')) element.disabled = value;
        $('promotion-dialog-save').disabled = value || !ready; $('promotion-delete-confirm').disabled = value || !ready;
        if (mode === 'item-create') $('promotion-MaThuoc').disabled = value || !pickerReady;
        for (const button of $('promotion-product-results').querySelectorAll('button[data-id]')) { const id = Number(button.dataset.id); button.disabled = value || items.some(item => item.MaThuoc === id) || hasNoUsableStock(id); }
        $('promotion-dialog-save').textContent = value ? 'Đang lưu…' : 'Lưu'; $('promotion-delete-confirm').textContent = value ? 'Đang xóa…' : 'Xác nhận xóa';
    }
    /** closeDialog: Đóng hộp thoại, dọn lỗi và khôi phục focus. */
    function closeDialog() { cancelPickerSearch(); cancel('dialog'); cancel('picker'); cancel('picker-categories'); ready = false; busy = false; if (dialog.open) dialog.close(); document.body.classList.remove('category-modal-open'); }
    const pickerNormalize = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase().trim();
    async function loadPickerCategories() {
        const attempt = begin('picker-categories'); pickerCategories = []; pickerCategoryError = false;
        try {
            const values = await allPages((params, options) => getCategories({ ...params, search: '' }, options), 'CATEGORIES_LISTED', attempt.signal);
            if (alive('picker-categories', attempt)) pickerCategories = values;
        } catch (error) {
            if (alive('picker-categories', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) pickerCategoryError = true;
        }
    }
    function pickerMayLoadMore() {
        const list = $('promotion-product-results');
        if (active && dialog.open && mode === 'item-create' && !$('promotion-picker-panel').hidden && !busy && !pickerLoading && $('promotion-picker-retry').hidden && pickerIndex < pickerStreams.length && list.scrollTop + list.clientHeight >= list.scrollHeight - 80) loadPicker(false);
    }
    /** appendPickerItem: Dựng một mục thuốc trong danh sách chọn của hộp thoại khuyến mãi. */
    function appendPickerItem(item, assigned) {
        const row = n('li'), button = n('button'), info = n('div', undefined, 'promotion-picker-info');
        const imageBox = n('div', 'Chưa có ảnh', 'promotion-picker-image'); imageBox.setAttribute('aria-hidden', 'true');
        if (item.HinhAnh && validHttps(item.HinhAnh)) {
            const image = n('img'); image.alt = ''; image.width = 56; image.height = 56; image.loading = 'lazy'; image.decoding = 'async'; image.referrerPolicy = 'no-referrer';
            image.addEventListener('error', () => imageBox.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true });
            image.src = item.HinhAnh; imageBox.replaceChildren(image);
        }
        const outOfStock = hasNoUsableStock(item.MaThuoc);
        button.type = 'button'; button.dataset.id = item.MaThuoc; button.disabled = assigned.has(item.MaThuoc) || outOfStock;
        if (stockReady && stockMap.get(item.MaThuoc)?.expiringTotal > 0) button.className = 'promotion-picker-item--expiring';
        button.setAttribute('aria-pressed', String($('promotion-MaThuoc').value === String(item.MaThuoc)));
        info.append(n('strong', item.TenThuoc), n('span', `Mã vạch: ${item.MaVach || 'Chưa có'}`), ...stockMetaElements(item.MaThuoc));
        if (assigned.has(item.MaThuoc)) info.append(n('span', 'Đã có trong chương trình', 'promotion-picker-assigned'));
        else if (outOfStock) info.append(n('span', 'Hết tồn còn hạn — không thể chọn', 'promotion-picker-assigned'));
        button.append(imageBox, info); row.append(button); $('promotion-product-results').append(row);
    }
    /** loadPicker: Tải kết quả thuốc có thể chọn vào chương trình. */
    async function loadPicker(reset = true) {
        if (!active || mode !== 'item-create' || !dialog.open || busy || (!reset && pickerLoading)) return;
        const attempt = reset ? begin('picker') : { version: slots.get('picker').version, signal: slots.get('picker').controller.signal };
        const dialogAttempt = slots.get('dialog').version;
        const valid = () => alive('picker', attempt) && dialogAttempt === slots.get('dialog').version && dialog.open;
        if (reset) {
            pickerReady = false; pickerStreams = []; pickerIndex = 0; pickerSeen = new Set();
            $('promotion-product-results').replaceChildren(); $('promotion-product-results').scrollTop = 0;
            $('promotion-MaThuoc').value = ''; $('promotion-MaThuoc').disabled = true; $('promotion-picked-summary').textContent = '';
            $('promotion-selected-product').replaceChildren(); $('promotion-selected-product').hidden = true;
            $('promotion-picker-toggle').textContent = 'Tìm kiếm và chọn thuốc…';
        }
        pickerLoading = true; $('promotion-picker-status').textContent = 'Đang tải thuốc…';
        $('promotion-picker-retry').hidden = true; $('promotion-product-results').setAttribute('aria-busy', 'true');
        try {
            await Promise.all([pickerCategoriesTask, stockTask]);
            if (!valid()) return;
            if (reset) {
                const term = pickerNormalize(pickerSearch);
                pickerStreams = [];
                if (stockReady && stockPriorityIds.length) {
                    const matched = !term ? stockPriorityIds : stockPriorityIds.filter(id => {
                        const entry = stockMap.get(id);
                        return entry && (pickerNormalize(entry.TenThuoc).includes(term) || pickerNormalize(entry.MaVach || '').includes(term));
                    });
                    if (matched.length) pickerStreams.push({ type: 'priority', ids: matched, offset: 0 });
                }
                pickerStreams.push({ type: 'products', search: pickerSearch, page: 0 });
                if (term) for (const category of pickerCategories) if (pickerNormalize(category.TenLoaiThuoc).includes(term)) pickerStreams.push({ type: 'products', search: '', category_id: category.MaLoaiThuoc, page: 0 });
            }
            let added = 0;
            const assigned = new Set(items.map(item => item.MaThuoc));
            while (pickerIndex < pickerStreams.length && added < 20) {
                const source = pickerStreams[pickerIndex];
                if (source.type === 'priority') {
                    const chunk = source.ids.slice(source.offset, source.offset + (20 - added));
                    source.offset += chunk.length;
                    if (source.offset >= source.ids.length) pickerIndex++;
                    const loaded = await Promise.all(chunk.map(async id => {
                        if (products.has(id)) return products.get(id);
                        try {
                            const result = await getProduct(id, { signal: attempt.signal });
                            if (result.product?.MaThuoc === id && typeof result.product.TenThuoc === 'string') return result.product;
                        } catch (error) {
                            if (error.code === 'REQUEST_ABORTED' || ['UNAUTHENTICATED', 'FORBIDDEN', 'ACCOUNT_LOCKED'].includes(error.code)) throw error;
                        }
                        return null;
                    }));
                    if (!valid()) return;
                    for (const item of loaded) {
                        if (!item || pickerSeen.has(item.MaThuoc)) continue;
                        pickerSeen.add(item.MaThuoc); added++; products.set(item.MaThuoc, item);
                        appendPickerItem(item, assigned);
                    }
                    continue;
                }
                const data = await getProducts({ search: source.search, category_id: source.category_id, page: source.page + 1, per_page: 20, sort_by: 'TenThuoc', sort_order: 'asc' }, { signal: attempt.signal });
                if (!valid()) return;
                if (data.code !== 'PRODUCTS_LISTED' || !Array.isArray(data.items) || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new ApiError('INVALID_RESPONSE');
                const ordered = stockReady ? [...data.items].sort((a, b) => {
                    const da = stockMap.get(a.MaThuoc)?.nearestDays ?? Infinity;
                    const db = stockMap.get(b.MaThuoc)?.nearestDays ?? Infinity;
                    return da - db;
                }) : data.items;
                for (const item of ordered) {
                    if (!Number.isSafeInteger(item.MaThuoc) || typeof item.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                    if (pickerSeen.has(item.MaThuoc)) continue;
                    pickerSeen.add(item.MaThuoc); added++; products.set(item.MaThuoc, item);
                    appendPickerItem(item, assigned);
                }
                source.page++;
                if (source.page >= data.pages) pickerIndex++;
            }
            pickerReady = true; $('promotion-MaThuoc').disabled = busy;
            const priorityNote = stockReady && stockPriorityIds.length && !pickerSearch ? ' · Ưu tiên thuốc có lô còn ≤ 5 tháng hết hạn' : '';
            $('promotion-picker-status').textContent = (pickerSeen.size ? `${pickerSeen.size} thuốc${pickerIndex < pickerStreams.length ? ' · Cuộn xuống để xem thêm' : ''}${priorityNote}` : 'Không có thuốc phù hợp.') + (pickerCategoryError ? ' · Chưa thể tìm theo danh mục.' : '');
            if (pickerCategoryError) $('promotion-picker-retry').hidden = false;
        } catch (error) {
            if (valid() && error.code !== 'REQUEST_ABORTED' && !access(error)) { $('promotion-picker-status').textContent = promotionError(error); $('promotion-picker-retry').hidden = false; }
        } finally {
            if (valid()) { pickerLoading = false; $('promotion-product-results').setAttribute('aria-busy', 'false'); requestAnimationFrame(pickerMayLoadMore); }
        }
    }
    /** openDialog: Chuẩn bị biểu mẫu và mở hộp thoại theo chế độ thao tác. */
    async function openDialog(nextMode, id, source) {
        if (!active || busy || (nextMode.startsWith('item-') && (!current || !itemsReady))) return;
        cancel('picker'); const attempt = begin('dialog'); mode = nextMode; targetId = id; opener = source; ready = mode.endsWith('create');
        $('promotion-form').reset(); clearErrors(); const itemMode = mode.startsWith('item-'), removing = mode.endsWith('delete');
        $('promotion-dialog-title').textContent = ({ 'program-create': 'Tạo chương trình', 'program-edit': 'Sửa chương trình', 'program-delete': 'Xóa chương trình', 'item-create': 'Thêm thuốc vào chương trình', 'item-edit': 'Sửa khuyến mãi của thuốc', 'item-delete': 'Xóa thuốc khỏi chương trình' })[mode];
        $('promotion-dialog-context').textContent = itemMode ? current.TenChuongTrinh : 'Tên và thời gian áp dụng chương trình.';
        $('promotion-dialog-loading').textContent = ready ? '' : 'Đang lấy dữ liệu hiện tại…';
        $('promotion-program-fields').hidden = itemMode; $('promotion-item-fields').hidden = !itemMode;
        $('promotion-form').hidden = removing || !ready; $('promotion-delete-panel').hidden = !removing;
        $('promotion-product-picker').hidden = mode !== 'item-create'; $('promotion-selected-product').hidden = mode !== 'item-edit'; $('promotion-selected-product').textContent = '';
        $('promotion-delete-name').textContent = ''; $('promotion-delete-description').textContent = itemMode ? 'Xóa thuốc khỏi chương trình này? Thuốc và giá bán gốc được giữ nguyên.' : 'Xóa chương trình này? Nếu chương trình có thuốc áp dụng, Backend sẽ từ chối; không xóa dây chuyền.';
        pickerSearch = ''; pickerLoading = false; pickerReady = false; $('promotion-product-search').value = ''; discountLabel(); setBusy(false); dialog.showModal(); document.body.classList.add('category-modal-open');
        expandPicker(false);
        if (ready) { if (itemMode) { pickerCategoriesTask = loadPickerCategories(); if (!stockReady && !stockTask) stockTask = loadStockInfo(); loadPicker(); $('promotion-picker-toggle').focus(); } else $('promotion-TenChuongTrinh').focus(); return; }
        try {
            const data = itemMode ? await api.getPromotionItem(detailId, id, { signal: attempt.signal }) : await api.getPromotion(id, { signal: attempt.signal });
            if (!alive('dialog', attempt) || !dialog.open) return;
            if (itemMode) {
                checkItem(data.item, detailId); if (data.item.MaThuoc !== id) throw new ApiError('INVALID_RESPONSE');
                if (mode === 'item-edit') renderSelectedProductStock(id, true);
                for (const key of ['LoaiGiamGia', 'SoLuong']) $(`promotion-${key}`).value = String(data.item[key]);
                $('promotion-GiaTriGiam').value = data.item.LoaiGiamGia ? String(Number(data.item.GiaTriGiam)) : data.item.GiaTriGiam;
                $('promotion-delete-name').textContent = `${products.get(id)?.TenThuoc || 'Chưa tải được tên thuốc'} · ${formatPromotionDiscount(data.item)} · Số lượng: ${data.item.SoLuong}`;
            } else {
                checkProgram(data.promotion); if (data.promotion.MaChuongTrinh !== id) throw new ApiError('INVALID_RESPONSE');
                for (const [key] of programFields) $(`promotion-${key}`).value = data.promotion[key]; $('promotion-delete-name').textContent = data.promotion.TenChuongTrinh;
            }
            ready = true; $('promotion-dialog-loading').textContent = ''; $('promotion-form').hidden = removing; discountLabel(); setBusy(false); (removing ? $('promotion-dialog-close') : itemMode ? $('promotion-LoaiGiamGia') : $('promotion-TenChuongTrinh')).focus();
        } catch (error) { if (alive('dialog', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) { $('promotion-dialog-loading').textContent = ''; $('promotion-dialog-error').textContent = promotionError(error); } }
    }
    /** save: Kiểm tra biểu mẫu, lưu thay đổi và cập nhật giao diện. */
    async function save(removing = false) {
        if (!active || busy || !ready) return;
        clearErrors(); const itemMode = mode.startsWith('item-'), create = mode.endsWith('create');
        const values = Object.fromEntries(fieldNames.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ key => [key, $(`promotion-${key}`).value]));
        const { data, errors } = itemMode ? validatePromotionItem(values, { create, quantityEditable: !create }) : validatePromotion(values);
        if (!removing && itemMode && create && (!pickerReady || items.some(/** Callback: Kiểm tra có phần tử đáp ứng điều kiện. */ item => item.MaThuoc === data.MaThuoc) || (!errors.MaThuoc && hasNoUsableStock(data.MaThuoc)))) errors.MaThuoc = !pickerReady ? 'Chưa tải được thuốc. Nhập lại từ khóa hoặc thử tải thuốc lại.' : items.some(item => item.MaThuoc === data.MaThuoc) ? 'Thuốc đã có trong chương trình.' : 'Thuốc không còn lô còn hạn sử dụng (tồn còn hạn = 0). Vui lòng chọn thuốc khác.';
        if (!removing && Object.keys(errors).length) {
            for (const [key, text] of Object.entries(errors)) { $(`promotion-${key}-error`).textContent = text; $(`promotion-${key}`).setAttribute('aria-invalid', 'true'); }
            const first = Object.keys(errors)[0];
            if (first === 'MaThuoc') expandPicker(true);
            (first === 'MaThuoc' ? $('promotion-product-search') : $(`promotion-${first}`)).focus(); return;
        }
        const attempt = slots.get('dialog').version, selectedProgram = detailId, selectedId = targetId; setBusy(true);
        try {
            let result;
            if (itemMode) result = removing ? await api.deletePromotionItem(selectedProgram, selectedId) : create ? await api.createPromotionItem(selectedProgram, data) : await api.updatePromotionItem(selectedProgram, selectedId, data);
            else result = removing ? await api.deletePromotion(selectedId) : create ? await api.createPromotion(data) : await api.updatePromotion(selectedId, data);
            if (!active || attempt !== slots.get('dialog').version) return;
            const expected = `${itemMode ? 'PROMOTION_ITEM' : 'PROMOTION'}_${removing ? 'DELETED' : create ? 'CREATED' : 'UPDATED'}`;
            if (result.code !== expected) throw new ApiError('INVALID_RESPONSE');
            if (!removing) { if (itemMode) { checkItem(result.item, selectedProgram); if (result.item.MaThuoc !== (create ? data.MaThuoc : selectedId)) throw new ApiError('INVALID_RESPONSE'); } else { checkProgram(result.promotion); if (!create && result.promotion.MaChuongTrinh !== selectedId) throw new ApiError('INVALID_RESPONSE'); } }
            closeDialog(); feedback(removing ? 'Đã xóa dữ liệu được chọn.' : 'Đã lưu thay đổi. Danh sách đang được tải lại.');
            if (itemMode) loadItems(itemPage); else loadList();
        } catch (error) {
            if (!active || attempt !== slots.get('dialog').version) return;
            if (!access(error)) { $('promotion-dialog-error').textContent = promotionError(error); if (['PROMOTION_NOT_FOUND', 'PROMOTION_ITEM_NOT_FOUND', 'PROMOTION_IN_USE'].includes(error.code)) ready = false; $('promotion-dialog-error').focus(); }
        } finally { if (attempt === slots.get('dialog')?.version) setBusy(false); }
    }
    $('promotion-form').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => { event.preventDefault(); save(); }); $('promotion-delete-confirm').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => save(true));
    for (const id of ['promotion-dialog-close', 'promotion-dialog-cancel']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (!busy) closeDialog(); });
    dialog.addEventListener('cancel', /** Callback: Xử lý sự kiện «cancel» của phần tử. */ event => { if (busy) event.preventDefault(); }); document.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => { if (dialog.open && busy && event.key === 'Escape') event.preventDefault(); });
    dialog.addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => { if (dialog.open) return; cancelPickerSearch(); cancel('dialog'); cancel('picker'); cancel('picker-categories'); ready = false; busy = false; document.body.classList.remove('category-modal-open'); if (active) (opener?.isConnected && opener.getClientRects().length ? opener : current ? $('promotion-item-add') : $('promotions-list-title')).focus(); });
    for (const key of fieldNames) $(`promotion-${key}`).addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => { $(`promotion-${key}-error`).textContent = ''; $(`promotion-${key}`).removeAttribute('aria-invalid'); });
    $('promotion-LoaiGiamGia').addEventListener('change', discountLabel);
    /** searchPicker: Áp từ khóa tìm thuốc trong vùng lựa chọn. */
    function searchPicker() { cancelPickerSearch(); expandPicker(true); const value = $('promotion-product-search').value.trim(); if ([...value].length > 255 || value.includes('\0')) { $('promotion-picker-status').textContent = 'Từ khóa tối đa 255 ký tự, không chứa NUL.'; return; } pickerSearch = value; loadPicker(); }
    $('promotion-picker-toggle').addEventListener('click', () => expandPicker($('promotion-picker-panel').hidden, true));
    $('promotion-product-picker').addEventListener('keydown', event => {
        if (event.key === 'Escape' && !$('promotion-picker-panel').hidden) { event.preventDefault(); event.stopPropagation(); expandPicker(false, true); }
    });
    dialog.addEventListener('click', event => { if (!$('promotion-product-picker').contains(event.target)) expandPicker(false); });
    $('promotion-picker-retry').addEventListener('click', () => {
        if (pickerCategoryError) pickerCategoriesTask = loadPickerCategories();
        loadPicker(!pickerReady);
    });
    $('promotion-product-search').addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => { if (event.key === 'Enter' && !event.isComposing) { event.preventDefault(); searchPicker(); } });
    $('promotion-product-results').addEventListener('scroll', pickerMayLoadMore, { passive: true });
    $('promotion-product-results').addEventListener('click', event => {
        const button = event.target.closest('button[data-id]');
        if (!button || button.disabled || busy || !pickerReady) return;
        $('promotion-MaThuoc').value = button.dataset.id;
        $('promotion-MaThuoc-error').textContent = '';
        $('promotion-picked-summary').textContent = `Đã chọn: ${products.get(Number(button.dataset.id)).TenThuoc}`;
        const choice = $('promotion-picker-toggle');
        const image = button.querySelector('.promotion-picker-image').cloneNode(true);
        image.querySelector('img')?.addEventListener('error', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => image.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true });
        choice.replaceChildren(image, n('strong', products.get(Number(button.dataset.id)).TenThuoc));
        renderSelectedProductStock(Number(button.dataset.id), false);
        for (const option of $('promotion-product-results').querySelectorAll('button')) option.setAttribute('aria-pressed', String(option === button));
        expandPicker(false, true);
    });
    $('promotion-add').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => openDialog('program-create', undefined, event.currentTarget)); $('promotion-item-add').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => openDialog('item-create', undefined, event.currentTarget));
    $('promotions-body').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => { const button = event.target.closest('[data-promotion-action]'); if (!button) return; const id = Number(button.dataset.id); if (button.dataset.promotionAction === 'view') openDetail(id); else openDialog(`program-${button.dataset.promotionAction}`, id, button); });
    itemTable.body.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => { const button = event.target.closest('[data-item-action]'); if (button) openDialog(`item-${button.dataset.itemAction}`, Number(button.dataset.id), button); });
    $('promotions-filters').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => { event.preventDefault(); filters = { search: $('promotions-search').value.trim(), status: $('promotions-status').value }; page = 1; drawList(); });
    $('promotions-prev').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { page--; drawList(); }); $('promotions-next').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { page++; drawList(); });
    for (const id of ['promotions-refresh', 'promotions-retry']) $(id).addEventListener('click', loadList);
    $('promotion-back').addEventListener('click', showList); for (const id of ['promotion-detail-refresh', 'promotion-detail-retry']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => openDetail(detailId));
    let renderedDay = vietnamToday();
    /** refreshDates: Làm mới trạng thái chương trình theo ngày hiện tại. */
    function refreshDates() { const today = vietnamToday(); if (!active || today === renderedDay) return; renderedDay = today; if (listReady) drawList(); if (current) drawIdentity(); }
    const dateTimer = setInterval(refreshDates, 60000); window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => clearInterval(dateTimer), { once: true });
    window.addEventListener('focus', refreshDates); document.addEventListener('visibilitychange', /** Callback: Xử lý sự kiện «visibilitychange» của phần tử. */ () => { if (!document.hidden) refreshDates(); });
    /** deactivate: Dừng tải và cập nhật khi rời cấu hình chương trình khuyến mãi. */
    function deactivate() { cancelSearch(); active = false; for (const key of slots.keys()) cancel(key); closeDialog(); }
    return {
        /** activate: Bật và tải dữ liệu cho cấu hình chương trình khuyến mãi. */
        activate() { if (active) return; active = true; if (detailId) openDetail(detailId); else { $('promotion-detail-view').hidden = true; $('promotions-list-view').hidden = false; loadList(); } },
        deactivate,
        /** clear: Dọn dữ liệu tạm và tác vụ của cấu hình chương trình khuyến mãi. */
        clear() {
            deactivate(); programs = []; items = []; products.clear(); current = undefined; detailId = undefined; listReady = itemsReady = false; page = itemPage = 1;
            stockReady = false; stockMap = new Map(); stockPriorityIds = []; stockTask = undefined;
            filters = { search: '', status: '' }; $('promotions-filters').reset(); $('promotion-form').reset(); clearErrors(); feedback(); itemTable.clear();
            for (const id of ['promotions-body', 'promotion-identity']) $(id).replaceChildren();
            $('promotion-MaThuoc').value = ''; $('promotion-product-results').replaceChildren(); $('promotion-picked-summary').textContent = ''; pickerCategories = []; pickerStreams = []; pickerSeen = new Set(); $('promotion-MaThuoc').disabled = true; $('promotion-item-add').disabled = true;
            for (const id of ['promotions-count', 'promotions-page', 'promotion-detail-status', 'promotion-dialog-context', 'promotion-dialog-loading', 'promotion-selected-product', 'promotion-delete-name', 'promotion-picker-status']) $(id).textContent = '';
            $('promotion-product-search').value = ''; listState('Đăng nhập để tải chương trình.');
        }
    };
}
