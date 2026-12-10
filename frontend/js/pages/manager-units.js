/** Điều phối dữ liệu và sự kiện cho quản lý đơn vị tính, giá bán. */
import { notifyManager } from '../components/manager-state.js';
import { getProducts, getProduct } from '../api/products.js';
import { getCategories } from '../api/categories.js';
import { getUnits, getUnit, createUnit, updateUnit, deleteUnit } from '../api/units.js';
import { ApiError } from '../api/auth.js';
import { setupLiveSearch } from '../utils/live-search.js';
import { validHttps } from '../utils/product-validation.js';
import { validateUnit, formatUnitPrice, unitErrorMessage } from '../utils/unit-validation.js';

const fields = ['DonViTinh', 'GiaBan', 'SoLuongQuyDoi'];
/** node: Tạo phần tử DOM với nội dung và lớp CSS được chỉ định. */
const node = (tag, text, className) => {
    const element = document.createElement(tag);
    if (text !== undefined) element.textContent = text;
    if (className) element.className = className;
    return element;
};
/** integer: Kiểm tra giá trị số nguyên dùng trong quản lý đơn vị bán. */
const integer = value => Number.isInteger(value) && value > 0;
/** validUnit: Kiểm tra đơn vị bán nhận từ API trước khi dùng. */
const validUnit = (unit, productId) => unit && integer(unit.MaDonGia) && unit.MaThuoc === productId &&
    Object.keys(validateUnit(unit).errors).length === 0;

// Giữ khung ảnh ổn định cả khi thuốc chưa có ảnh hoặc ảnh không tải được.
function productImage(product) {
    const frame = node('div', 'Chưa có ảnh', 'units-product-image');
    frame.setAttribute('aria-hidden', 'true');
    if (product.HinhAnh && validHttps(product.HinhAnh)) {
        const image = node('img'); image.alt = ''; image.width = 64; image.height = 64;
        image.loading = 'lazy'; image.decoding = 'async'; image.referrerPolicy = 'no-referrer';
        image.addEventListener('error', () => frame.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true });
        image.src = product.HinhAnh; frame.replaceChildren(image);
    }
    return frame;
}

/** setupUnits: Khởi tạo tìm thuốc và quản lý đơn vị tính, quy đổi cùng giá bán. */
export function setupUnits({ root, onAccessError }) {
    const $ = /** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */ id => document.getElementById(id), dialog = $('unit-dialog');
    const picker = $('units-picker-control');
    function setPickerOpen(open) {
        $('units-picker-panel').hidden = !open;
        $('units-search').setAttribute('aria-expanded', String(open));
        if (open) requestAnimationFrame(maybeLoadMore);
    }
    let active = false, productId, product, search = '', page = 1;
    let categoryVersion = 0, categoryController;
    let pickerVersion = 0, selectionVersion = 0, listVersion = 0, dialogVersion = 0;
    let pickerController, selectionController, listController, dialogController;
    let mode, unitId, opener, busy = false, ready = false;
    const cancelSearch = setupLiveSearch({ input: $('units-search'), form: $('units-search-form'), /** isActive: Kiểm tra màn hình còn hoạt động trước khi tìm kiếm hoặc cập nhật. */ isActive: () => active });

    /** access: Chuyển lỗi xác thực, quyền truy cập về bộ xử lý của màn hình. */
    function access(error) {
        if (['UNAUTHENTICATED', 'FORBIDDEN', 'ACCOUNT_LOCKED'].includes(error.code)) { onAccessError(error); return true; }
        return false;
    }
    /** feedback: Hiển thị phản hồi thành công hoặc lỗi của tác vụ. */
    function feedback(text = '') { if (text) notifyManager(text); $('units-feedback').textContent = ''; $('units-feedback').hidden = true; }
    /** state: Cập nhật trạng thái tải, trống, lỗi hoặc sẵn sàng. */
    function state(type, title = '', description = '') {
        $('units-workspace').setAttribute('aria-busy', String(type === 'loading'));
        $('units-state').hidden = type === 'ready'; $('units-table-wrap').hidden = type !== 'ready';
        $('units-state-title').textContent = title; $('units-state-description').textContent = description;
        $('units-retry').hidden = type !== 'error';
        if (type !== 'ready') { $('units-prev').disabled = true; $('units-next').disabled = true; }
    }
    /** markSelection: Đánh dấu thuốc đang chọn trong danh sách kết quả. */
    function markSelection() {
        for (const button of $('units-products').querySelectorAll('button')) button.setAttribute('aria-pressed', String(Number(button.dataset.id) === productId));
    }
    const normalize = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase().trim();
    let categories = [], categoriesTask, streams = [], streamIndex = 0, pickerLoading = false;
    let seenProducts = new Set();
    /** loadCategories: Tải danh mục thuốc vào lựa chọn hoặc bộ lọc. */
    async function loadCategories() {
        categoryController?.abort(); categoryController = new AbortController(); const attempt = ++categoryVersion;
        $('units-categories-status').textContent = ''; $('units-categories-retry').hidden = true;
        try {
            const values = new Map(); let index = 1, pages = 1;
            do {
                const data = await getCategories({ search: '', page: index, per_page: 100 }, { signal: categoryController.signal });
                if (!active || attempt !== categoryVersion) return;
                if (!Array.isArray(data.items) || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new ApiError('INVALID_RESPONSE');
                for (const item of data.items) {
                    if (!Number.isSafeInteger(item.MaLoaiThuoc) || typeof item.TenLoaiThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                    values.set(item.MaLoaiThuoc, item);
                }
                pages = data.pages; index++;
            } while (index <= pages);
            categories = [...values.values()];
        } catch (error) {
            if (!active || attempt !== categoryVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('units-categories-status').textContent = 'Chưa tải được danh mục. Bạn vẫn có thể tìm theo tên hoặc mã thuốc.'; $('units-categories-retry').hidden = false; }
        }
    }
    // API hiện có tìm tên/mã và lọc category_id. Hợp nhất các nguồn, bỏ trùng,
    // tải từng trang khi cuộn; không tải toàn bộ kho về trình duyệt.
    /** loadProducts: Tải thuốc theo tìm kiếm, bộ lọc và trang hiện tại. */
    async function loadProducts(reset = true) {
        if (!active || (!reset && pickerLoading)) return;
        if (reset) {
            pickerController?.abort(); pickerController = new AbortController(); pickerVersion++;
            streams = []; streamIndex = 0; seenProducts = new Set();
            $('units-products').replaceChildren(); $('units-picker-panel').scrollTop = 0;
        }
        const attempt = pickerVersion, signal = pickerController.signal;
        pickerLoading = true;
        $('units-picker-retry').hidden = true;
        $('units-picker-status').textContent = seenProducts.size ? 'Đang tải thêm thuốc…' : 'Đang tìm thuốc…';
        $('units-products').setAttribute('aria-busy', 'true');
        try {
            await categoriesTask;
            if (!active || attempt !== pickerVersion || signal.aborted) return;
            if (reset) {
                streams = [{ search, page: 0, pages: 1 }];
                const term = normalize(search);
                if (term) for (const item of categories) {
                    if (normalize(item.TenLoaiThuoc).includes(term)) streams.push({ search: '', category_id: item.MaLoaiThuoc, page: 0, pages: 1 });
                }
            }
            let added = 0;
            while (streamIndex < streams.length && added === 0) {
                const source = streams[streamIndex];
                const data = await getProducts({ search: source.search, category_id: source.category_id, page: source.page + 1, per_page: 10, sort_by: 'TenThuoc', sort_order: 'asc' }, { signal });
                if (!active || attempt !== pickerVersion || signal.aborted) return;
                if (data.code !== 'PRODUCTS_LISTED' || !Array.isArray(data.items) || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new ApiError('INVALID_RESPONSE');
                for (const item of data.items) {
                    if (!Number.isSafeInteger(item.MaThuoc) || typeof item.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                    if (seenProducts.has(item.MaThuoc)) continue;
                    seenProducts.add(item.MaThuoc); added++;
                    const row = node('li'), button = node('button'), info = node('div', undefined, 'units-product-info');
                    button.type = 'button'; button.dataset.id = item.MaThuoc;
                    button.setAttribute('aria-pressed', String(item.MaThuoc === productId));
                    info.append(node('strong', item.TenThuoc), node('span', `Quy cách: ${item.QuyCachDongGoi || 'Chưa có thông tin'}`), node('span', `Mã vạch: ${item.MaVach || 'Chưa có'}`));
                    button.append(productImage(item), info); row.append(button); $('units-products').append(row);
                }
                source.page++; source.pages = data.pages;
                if (source.page >= source.pages) streamIndex++;
            }
            $('units-picker-status').textContent = seenProducts.size ? `${seenProducts.size} thuốc${streamIndex < streams.length ? ' · Cuộn xuống để xem thêm' : ''}` : 'Không tìm thấy thuốc phù hợp.';
        } catch (error) {
            if (!active || attempt !== pickerVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('units-picker-status').textContent = unitErrorMessage(error); $('units-picker-retry').hidden = false; }
        } finally {
            if (active && attempt === pickerVersion) {
                pickerLoading = false; $('units-products').setAttribute('aria-busy', 'false');
                requestAnimationFrame(maybeLoadMore);
            }
        }
    }
    function maybeLoadMore() {
        const panel = $('units-picker-panel');
        if (active && !panel.hidden && !pickerLoading && $('units-picker-retry').hidden && streamIndex < streams.length && panel.scrollTop + panel.clientHeight >= panel.scrollHeight - 100) loadProducts(false);
    }
    /** loadList: Tải danh sách theo bộ lọc và trang hiện tại. */
    async function loadList() {
        if (!active || !product) return;
        listController?.abort(); listController = new AbortController(); const attempt = ++listVersion, id = productId;
        state('loading', 'Đang tải bảng giá…'); $('units-count').textContent = ''; $('units-page').textContent = '';
        $('units-body').replaceChildren();
        try {
            const data = await getUnits(id, { page, per_page: 20 }, { signal: listController.signal });
            if (!active || attempt !== listVersion || id !== productId) return;
            if (data.code !== 'UNITS_LISTED' || !Array.isArray(data.items) || !data.items.every(/** Callback: Kiểm tra mọi phần tử đáp ứng điều kiện. */ item => validUnit(item, id))) throw new ApiError('INVALID_RESPONSE');
            if (!data.items.length && page > 1) { page = Math.max(1, data.pages); return loadList(); }
            for (const [index, item] of data.items.entries()) {
                const row = node('tr'), actions = node('td');
                const name = node('th', item.DonViTinh); name.scope = 'row';
                for (const [action, label] of [['edit', 'Sửa'], ['delete', 'Xóa']]) {
                    const button = node('button', label, `categories-action${action === 'delete' ? ' categories-action--delete' : ''}`);
                    button.type = 'button'; button.dataset.action = action; button.dataset.id = item.MaDonGia;
                    button.setAttribute('aria-label', `${label} đơn vị ${item.DonViTinh}`); actions.append(button);
                }
                row.append(node('td', String((page - 1) * 20 + index + 1)), name, node('td', new Intl.NumberFormat('vi-VN').format(item.SoLuongQuyDoi), 'units-number'), node('td', formatUnitPrice(item.GiaBan), 'units-number'), actions);
                $('units-body').append(row);
            }
            state(data.items.length ? 'ready' : 'empty', 'Thuốc chưa có đơn vị bán', 'Thêm đơn vị tính, giá bán và số lượng quy đổi cho thuốc này.');
            $('units-count').textContent = `${data.total} đơn vị bán`;
            $('units-page').textContent = data.pages ? `Trang ${data.page} / ${data.pages}` : '';
            $('units-prev').disabled = data.page <= 1; $('units-next').disabled = data.page >= data.pages;
        } catch (error) {
            if (!active || attempt !== listVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) state('error', 'Chưa tải được bảng giá', unitErrorMessage(error));
        }
    }
    /** selectProduct: Chọn thuốc và tải dữ liệu phụ thuộc của thuốc đó. */
    async function selectProduct(id) {
        if (!active || busy) return;
        closeDialog(); selectionController?.abort(); listController?.abort(); listVersion++;
        selectionController = new AbortController(); const attempt = ++selectionVersion;
        productId = id; product = undefined; page = 1; feedback(); markSelection();
        $('units-product').replaceChildren(); $('units-product').hidden = true;
        $('units-add').disabled = true; $('units-reload').disabled = true; $('units-count').textContent = ''; $('units-page').textContent = '';
        $('units-body').replaceChildren(); state('loading', 'Đang tải thông tin thuốc…');
        try {
            const data = await getProduct(id, { signal: selectionController.signal });
            if (!active || attempt !== selectionVersion) return;
            if (data.code !== 'PRODUCT_FOUND' || data.product?.MaThuoc !== id || typeof data.product.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
            product = data.product;
            const identity = node('div'); identity.append(node('h3', product.TenThuoc), node('p', `Mã dược: ${product.MaDuoc} · SĐK: ${product.SoDangKy}`), node('p', `Mã vạch: ${product.MaVach || 'Chưa có'}`));
            identity.append(node('p', `Quy cách đóng gói: ${product.QuyCachDongGoi || 'Chưa có thông tin'}`));
            identity.className = 'units-product-info';
            $('units-product').append(productImage(product), identity); $('units-product').hidden = false;
            $('units-search').placeholder = `${product.TenThuoc} · Tìm thuốc khác…`;
            if (!$('units-picker-panel').hidden) $('units-search').focus({ preventScroll: true });
            setPickerOpen(false);
            $('units-add').disabled = false; $('units-reload').disabled = false; loadList();
        } catch (error) {
            if (!active || attempt !== selectionVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) state('error', 'Chưa tải được thông tin thuốc', unitErrorMessage(error));
        }
    }
    /** clearErrors: Xóa lỗi các trường trước lần kiểm tra tiếp theo. */
    function clearErrors() {
        $('unit-error').textContent = '';
        for (const name of fields) { $(`unit-${name}-error`).textContent = ''; $(`unit-${name}`).removeAttribute('aria-invalid'); }
    }
    /** setBusy: Khóa hoặc mở điều khiển khi đang xử lý tác vụ. */
    function setBusy(value) {
        busy = value; dialog.setAttribute('aria-busy', String(value));
        for (const control of dialog.querySelectorAll('button,input')) control.disabled = value;
        $('unit-save').disabled = value || !ready; $('unit-delete-confirm').disabled = value || !ready;
        $('unit-save').textContent = value ? 'Đang lưu…' : mode === 'create' ? 'Thêm đơn vị' : 'Lưu thay đổi';
        $('unit-delete-confirm').textContent = value ? 'Đang xóa…' : 'Xóa đơn vị';
    }
    /** closeDialog: Đóng hộp thoại, dọn lỗi và khôi phục focus. */
    function closeDialog() {
        dialogVersion++; dialogController?.abort(); ready = false; busy = false;
        if (dialog.open) dialog.close(); document.body.classList.remove('category-modal-open');
    }
    /** openDialog: Chuẩn bị biểu mẫu và mở hộp thoại theo chế độ thao tác. */
    async function openDialog(action, id, source) {
        if (!active || !product || busy) return;
        dialogController?.abort(); dialogController = new AbortController(); const attempt = ++dialogVersion, selectedId = productId;
        mode = action; unitId = id; opener = source; ready = action === 'create';
        $('unit-form').reset(); clearErrors(); $('unit-delete-summary').textContent = '';
        $('unit-dialog-title').textContent = action === 'create' ? 'Thêm đơn vị bán' : action === 'edit' ? 'Sửa đơn vị & giá bán' : 'Xóa đơn vị bán';
        $('unit-dialog-context').textContent = product.TenThuoc;
        $('unit-dialog-status').textContent = ready ? '' : 'Đang lấy dữ liệu hiện tại…';
        $('unit-form').hidden = action === 'delete' || !ready; $('unit-delete-panel').hidden = action !== 'delete';
        setBusy(false); dialog.showModal(); document.body.classList.add('category-modal-open');
        if (ready) { $('unit-DonViTinh').focus(); return; }
        try {
            const data = await getUnit(selectedId, id, { signal: dialogController.signal });
            if (!active || attempt !== dialogVersion || !dialog.open) return;
            if (data.code !== 'UNIT_FOUND' || !validUnit(data.unit, selectedId) || data.unit.MaDonGia !== id) throw new ApiError('INVALID_RESPONSE');
            ready = true; $('unit-dialog-status').textContent = '';
            if (action === 'delete') { $('unit-delete-summary').textContent = `${data.unit.DonViTinh} · ${formatUnitPrice(data.unit.GiaBan)} · Quy đổi: ${data.unit.SoLuongQuyDoi}`; $('unit-delete-cancel').focus(); }
            else { for (const name of fields) $(`unit-${name}`).value = data.unit[name]; $('unit-form').hidden = false; $('unit-DonViTinh').focus(); }
            setBusy(false);
        } catch (error) {
            if (!active || attempt !== dialogVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('unit-dialog-status').textContent = ''; $('unit-error').textContent = unitErrorMessage(error); }
        }
    }
    /** save: Kiểm tra biểu mẫu, lưu thay đổi và cập nhật giao diện. */
    async function save(remove = false) {
        if (!active || busy || !ready || !product) return;
        clearErrors();
        const { data, errors } = validateUnit(Object.fromEntries(fields.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ name => [name, $(`unit-${name}`).value])));
        if (!remove && Object.keys(errors).length) {
            for (const [name, message] of Object.entries(errors)) { $(`unit-${name}-error`).textContent = message; $(`unit-${name}`).setAttribute('aria-invalid', 'true'); }
            $(`unit-${Object.keys(errors)[0]}`).focus(); return;
        }
        const attempt = dialogVersion, selectedId = productId, action = mode, selectedUnit = unitId;
        setBusy(true);
        try {
            const result = remove ? await deleteUnit(selectedId, selectedUnit) : action === 'create' ? await createUnit(selectedId, data) : await updateUnit(selectedId, selectedUnit, data);
            if (!active || attempt !== dialogVersion || selectedId !== productId) return;
            const expected = remove ? 'UNIT_DELETED' : action === 'create' ? 'UNIT_CREATED' : 'UNIT_UPDATED';
            if (result.code !== expected || (!remove && (!validUnit(result.unit, selectedId) || (action !== 'create' && result.unit.MaDonGia !== selectedUnit)))) throw new ApiError('INVALID_RESPONSE');
            closeDialog(); feedback(remove ? 'Đã xóa đơn vị bán. Đang tải lại bảng giá.' : 'Đã lưu đơn vị tính và giá bán. Đang tải lại bảng giá.'); await loadList();
        } catch (error) {
            if (!active || attempt !== dialogVersion) return;
            if (!access(error)) {
                $('unit-error').textContent = unitErrorMessage(error);
                if (['UNIT_NOT_FOUND', 'PRODUCT_NOT_FOUND'].includes(error.code) || (remove && error.code === 'UNIT_IN_USE')) ready = false;
                $('unit-error').focus();
            }
        } finally { if (attempt === dialogVersion) setBusy(false); }
    }
    $('unit-form').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => { event.preventDefault(); save(); });
    $('unit-delete-confirm').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => save(true));
    for (const id of ['unit-close', 'unit-cancel', 'unit-delete-cancel']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (!busy) closeDialog(); });
    dialog.addEventListener('cancel', /** Callback: Xử lý sự kiện «cancel» của phần tử. */ event => { if (busy) event.preventDefault(); });
    document.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => {
        if (dialog.open && busy && event.key === 'Escape') event.preventDefault();
    });
    dialog.addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => {
        if (dialog.open) return;
        dialogVersion++; dialogController?.abort(); ready = false; busy = false; document.body.classList.remove('category-modal-open');
        if (active) { if (opener?.isConnected && opener.getClientRects().length) opener.focus(); else $('units-title').focus(); }
    });
    for (const name of fields) $(`unit-${name}`).addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => { $(`unit-${name}-error`).textContent = ''; $(`unit-${name}`).removeAttribute('aria-invalid'); });
    $('units-add').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => openDialog('create', undefined, event.currentTarget));
    $('units-body').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => { const button = event.target.closest('[data-action]'); if (button) openDialog(button.dataset.action, Number(button.dataset.id), button); });
    $('units-products').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => { const button = event.target.closest('button[data-id]'); if (button) selectProduct(Number(button.dataset.id)); });
    $('units-search-form').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        event.preventDefault(); const value = $('units-search').value.trim();
        $('units-search-error').textContent = [...value].length > 255 || value.includes('\0') ? 'Từ khóa tối đa 255 ký tự, không chứa NUL.' : '';
        if ($('units-search-error').textContent) { $('units-search').focus(); return; }
        search = value; setPickerOpen(true); loadProducts();
    });
    $('units-categories-retry').addEventListener('click', () => { categoriesTask = loadCategories(); loadProducts(); });
    $('units-picker-retry').addEventListener('click', () => loadProducts(false));
    $('units-picker-panel').addEventListener('scroll', maybeLoadMore, { passive: true });
    $('units-search').addEventListener('focus', () => { if (active) setPickerOpen(true); });
    $('units-search').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (active) { $('units-search').focus({ preventScroll: true }); setPickerOpen(true); } });
    picker.addEventListener('keydown', event => {
        if (event.key === 'Escape' && !$('units-picker-panel').hidden) {
            event.preventDefault(); event.stopPropagation(); $('units-search').focus({ preventScroll: true }); setPickerOpen(false);
        } else if (event.key === 'ArrowDown' && event.target === $('units-search')) {
            event.preventDefault(); setPickerOpen(true); $('units-products').querySelector('button')?.focus();
        }
    });
    document.addEventListener('click', event => { if (!picker.contains(event.target)) setPickerOpen(false); });
    picker.addEventListener('focusout', event => { if (event.relatedTarget && !picker.contains(event.relatedTarget)) setPickerOpen(false); });
    $('units-prev').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { page--; loadList(); });
    $('units-next').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { page++; loadList(); });
    $('units-reload').addEventListener('click', loadList);
    $('units-retry').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => product ? loadList() : selectProduct(productId));
    /** deactivate: Dừng tải và cập nhật khi rời quản lý đơn vị tính, giá bán. */
    function deactivate() {
        cancelSearch();
        active = false; setPickerOpen(false); pickerVersion++; selectionVersion++; listVersion++; categoryVersion++; categoryController?.abort();
        pickerController?.abort(); selectionController?.abort(); listController?.abort(); closeDialog();
    }
    return {
        /** activate: Bật và tải dữ liệu cho quản lý đơn vị tính, giá bán. */
        activate() { if (active) return; active = true; categoriesTask = loadCategories(); loadProducts(); if (productId) selectProduct(productId); },
        deactivate,
        /** clear: Dọn dữ liệu tạm và tác vụ của quản lý đơn vị tính, giá bán. */
        clear() {
            deactivate(); productId = undefined; product = undefined; page = 1; search = ''; categories = []; streams = []; seenProducts = new Set(); pickerLoading = false;
            $('units-search').placeholder = 'Tên thuốc, danh mục, mã vạch, mã dược…';
            $('units-categories-status').textContent = ''; $('units-categories-retry').hidden = true;
            root.querySelectorAll('input').forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ input => { input.value = ''; });
            for (const id of ['units-products', 'units-body', 'units-product']) $(id).replaceChildren();
            for (const id of ['units-count', 'units-page', 'units-picker-status', 'units-search-error', 'unit-dialog-context', 'unit-dialog-status', 'unit-delete-summary']) $(id).textContent = '';
            $('units-product').hidden = true; $('units-add').disabled = true; $('units-reload').disabled = true;
            clearErrors(); feedback(); state('empty', 'Chọn một thuốc để bắt đầu', 'Tìm và chọn thuốc ở danh sách để quản lý đơn vị bán.');
        }
    };
}
