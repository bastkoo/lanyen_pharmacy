import { notifyManager } from '../components/manager-state.js';
import * as api from '../api/promotions.js';
import { setupLiveSearch } from '../utils/live-search.js';
import { getProducts, getProduct } from '../api/products.js';
import { getCategories } from '../api/categories.js';
import { ApiError } from '../api/auth.js';
import { validHttps } from '../utils/product-validation.js';
import { formatBatchDate, vietnamToday } from '../utils/batch-validation.js';
import { PROMOTION_STATUSES, promotionStatus, validatePromotion, validatePromotionItem, formatPromotionDiscount, promotionError } from '../utils/promotion-validation.js';
import { stockNode as n, setupStockTable } from '../components/stock-table.js';

export function setupPromotions({ root, onAccessError }) {
    const $ = id => document.getElementById(id), dialog = $('promotion-dialog');
    const programFields = [['TenChuongTrinh', 'Tên chương trình', 'text'], ['NgayBatDau', 'Ngày bắt đầu', 'date'], ['NgayKetThuc', 'Ngày kết thúc', 'date']];
    const fieldNames = [...programFields.map(item => item[0]), 'MaThuoc', 'LoaiGiamGia', 'GiaTriGiam', 'SoLuong'];
    let active = false, programs = [], listReady = false, page = 1, filters = { search: '', status: '' };
    let detailId, current, items = [], itemsReady = false, itemPage = 1, products = new Map();
    let mode, targetId, opener, ready = false, busy = false, pickerSearch = '', pickerReady = false;
    let pickerLoading = false, pickerStreams = [], pickerIndex = 0, pickerSeen = new Set();
    let pickerCategories = [], pickerCategoriesTask, pickerCategoryError = false;
    function expandPicker(open, focus = false) {
        $('promotion-picker-panel').hidden = !open;
        $('promotion-picker-toggle').setAttribute('aria-expanded', String(open));
        if (focus) (open ? $('promotion-product-search') : $('promotion-picker-toggle')).focus({ preventScroll: true });
        if (open) requestAnimationFrame(pickerMayLoadMore);
    }
    const cancelSearch = setupLiveSearch({ input: $('promotions-search'), form: $('promotions-filters'), isActive: () => active && !detailId, filters: [$('promotions-status')] });
    const cancelPickerSearch = setupLiveSearch({ input: $('promotion-product-search'), onSearch: searchPicker, isActive: () => active && dialog.open && mode === 'item-create' && !busy });
    const slots = new Map();
    function begin(key) {
        const old = slots.get(key); old?.controller.abort();
        const value = { version: (old?.version || 0) + 1, controller: new AbortController() }; slots.set(key, value);
        return { version: value.version, signal: value.controller.signal };
    }
    function cancel(key) { const old = slots.get(key); old?.controller.abort(); slots.set(key, { version: (old?.version || 0) + 1, controller: new AbortController() }); }
    const alive = (key, attempt) => active && slots.get(key)?.version === attempt.version;
    function access(error) {
        if (['UNAUTHENTICATED', 'FORBIDDEN', 'ACCOUNT_LOCKED'].includes(error.code)) { onAccessError(error); return true; }
        return false;
    }
    function feedback(text = '') { if (text) notifyManager(text); $('promotions-feedback').textContent = ''; $('promotions-feedback').hidden = true; }
    function checkProgram(value) { if (!value || !Number.isInteger(value.MaChuongTrinh) || value.MaChuongTrinh < 1 || Object.keys(validatePromotion(value).errors).length) throw new ApiError('INVALID_RESPONSE'); }
    function checkItem(value, id) {
        if (!value || value.MaChuongTrinh !== id || !Number.isInteger(value.MaThuoc) || value.MaThuoc < 1 || !Number.isInteger(value.SoLuong) || value.SoLuong < 0 || value.SoLuong > 2147483647) throw new ApiError('INVALID_RESPONSE');
        formatPromotionDiscount(value);
    }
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
    function listState(text, error = false) {
        $('promotions-state').hidden = false; $('promotions-scroll').hidden = true; $('promotions-state-text').textContent = text;
        $('promotions-retry').hidden = !error; $('promotions-prev').disabled = $('promotions-next').disabled = true;
    }
    function drawList() {
        if (!listReady) return;
        const today = vietnamToday(), term = filters.search.toLocaleLowerCase('vi');
        const found = programs.filter(item => item.TenChuongTrinh.toLocaleLowerCase('vi').includes(term) && (!filters.status || promotionStatus(item, today) === filters.status));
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
    async function loadList() {
        if (!active) return;
        const attempt = begin('list'); listReady = false; programs = []; $('promotions-body').replaceChildren(); $('promotions-count').textContent = ''; $('promotions-page').textContent = '';
        $('promotions-list-view').setAttribute('aria-busy', 'true'); listState('Đang tải đầy đủ chương trình để tìm kiếm và lọc…');
        try {
            const data = await allPages(api.getPromotions, 'PROMOTIONS_LISTED', attempt.signal);
            if (!alive('list', attempt)) return;
            data.forEach(checkProgram); if (new Set(data.map(item => item.MaChuongTrinh)).size !== data.length) throw new ApiError('INVALID_RESPONSE');
            programs = data; listReady = true; drawList();
        } catch (error) { if (alive('list', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) listState(promotionError(error), true); }
        finally { if (alive('list', attempt)) $('promotions-list-view').setAttribute('aria-busy', 'false'); }
    }
    const itemRow = item => {
        const row = n('tr'), name = n('th'), identity = n('div', undefined, 'promotion-item-identity'), product = products.get(item.MaThuoc); name.scope = 'row';
        if (validHttps(product?.HinhAnh)) { const image = n('img'); image.src = product.HinhAnh; image.alt = `Ảnh ${product.TenThuoc}`; image.referrerPolicy = 'no-referrer'; image.addEventListener('error', () => { image.hidden = true; }); identity.append(image); }
        const text = n('div'); text.append(n('strong', product.TenThuoc), n('span', `Mã vạch: ${product.MaVach || 'Chưa có'}`)); identity.append(text); name.append(identity);
        const actions = n('td');
        for (const [action, label] of [['edit', 'Sửa'], ['delete', 'Xóa']]) {
            const button = n('button', label, `categories-action${action === 'delete' ? ' categories-action--delete' : ''}`); button.type = 'button'; button.dataset.itemAction = action; button.dataset.id = item.MaThuoc; button.setAttribute('aria-label', `${label} khuyến mãi của ${product.TenThuoc}`); actions.append(button);
        }
        row.append(name, n('td', item.LoaiGiamGia ? 'Phần trăm' : 'Tiền trực tiếp'), n('td', formatPromotionDiscount(item), 'stock-number'), n('td', new Intl.NumberFormat('vi-VN').format(item.SoLuong), 'stock-number'), n('td', item.SoLuong ? 'Còn số lượng áp dụng' : 'Hết số lượng áp dụng'), actions); return row;
    };
    itemRow.search = item => `${products.get(item.MaThuoc)?.TenThuoc || ''} ${products.get(item.MaThuoc)?.MaVach || ''}`;
    const itemTable = setupStockTable({ root: $('promotion-items-table'), id: 'promotion-items', title: 'Thuốc trong chương trình', description: 'Chỉ cấu hình mức giảm và số lượng; chưa tính giá sau giảm.', columns: [['Thuốc'], ['Loại giảm'], ['Giá trị giảm', true], ['Số lượng còn áp dụng', true], ['Trạng thái số lượng'], ['Thao tác']], filterLabel: 'Lọc tên / mã vạch trong trang này', onLoad: next => loadItems(next), renderRow: itemRow });
    async function loadItems(next = itemPage) {
        if (!active || !current) return;
        const id = detailId, attempt = begin('items'); itemsReady = false; $('promotion-item-add').disabled = true; itemTable.loading(); itemPage = next;
        try {
            const data = await allPages((query, options) => api.getPromotionItems(id, query, options), 'PROMOTION_ITEMS_LISTED', attempt.signal);
            if (!alive('items', attempt) || id !== detailId) return;
            data.forEach(item => checkItem(item, id)); if (new Set(data.map(item => item.MaThuoc)).size !== data.length) throw new ApiError('INVALID_RESPONSE');
            itemPage = Math.max(1, Math.min(next, Math.ceil(data.length / 20) || 1)); const visible = data.slice((itemPage - 1) * 20, itemPage * 20);
            await Promise.all(visible.map(async item => {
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
    function drawIdentity() {
        const root = $('promotion-identity'); root.replaceChildren(); const heading = n('h2', current.TenChuongTrinh); heading.id = 'promotion-detail-title'; heading.tabIndex = -1;
        const dates = n('dl');
        for (const [label, value] of [['Bắt đầu', formatBatchDate(current.NgayBatDau)], ['Kết thúc', formatBatchDate(current.NgayKetThuc)], ['Trạng thái', PROMOTION_STATUSES[promotionStatus(current)]]]) { const wrap = n('div'); wrap.append(n('dt', label), n('dd', value)); dates.append(wrap); }
        root.append(n('p', 'CHƯƠNG TRÌNH', 'manager-eyebrow'), heading, dates);
    }
    async function openDetail(id) {
        if (!active || busy) return;
        feedback();
        closeDialog(); cancel('items'); const attempt = begin('detail'); detailId = id; current = undefined; items = []; products.clear(); itemsReady = false; itemPage = 1;
        $('promotions-list-view').hidden = true; $('promotion-detail-view').hidden = false; $('promotion-identity').replaceChildren(); $('promotion-item-add').disabled = true;
        $('promotion-detail-status').textContent = 'Đang tải thông tin chương trình…'; $('promotion-detail-retry').hidden = true; itemTable.clear('Đang chờ thông tin chương trình.');
        try {
            const data = await api.getPromotion(id, { signal: attempt.signal });
            if (!alive('detail', attempt)) return;
            checkProgram(data.promotion); if (data.promotion.MaChuongTrinh !== id) throw new ApiError('INVALID_RESPONSE');
            current = data.promotion; drawIdentity(); $('promotion-detail-status').textContent = ''; $('promotion-detail-title').focus(); loadItems(1);
        } catch (error) { if (alive('detail', attempt) && error.code !== 'REQUEST_ABORTED' && !access(error)) { $('promotion-detail-status').textContent = promotionError(error); $('promotion-detail-retry').hidden = false; } }
    }
    function showList() {
        if (busy) return; feedback(); cancel('detail'); cancel('items'); current = undefined; detailId = undefined; items = []; itemsReady = false;
        $('promotion-detail-view').hidden = true; $('promotions-list-view').hidden = false; $('promotions-list-title').focus(); loadList();
    }
    for (const [key, label, type] of programFields) {
        const wrap = n('div'), caption = n('label', `${label} *`), input = n('input', undefined, 'categories-input'), error = n('p', '', 'category-dialog__error');
        input.id = `promotion-${key}`; input.name = key; input.type = type; input.required = true; caption.htmlFor = input.id; error.id = `${input.id}-error`; error.setAttribute('role', 'status'); input.setAttribute('aria-describedby', error.id); wrap.append(caption, input, error); $('promotion-program-fields').append(wrap);
    }
    function clearErrors() { $('promotion-dialog-error').textContent = ''; for (const key of fieldNames) { $(`promotion-${key}-error`).textContent = ''; $(`promotion-${key}`).removeAttribute('aria-invalid'); } }
    function discountLabel() {
        const percent = $('promotion-LoaiGiamGia').value === 'true'; $('promotion-discount-label').textContent = `Giá trị giảm (${percent ? '%' : 'VND'}) *`;
        $('promotion-discount-help').textContent = percent ? 'Số nguyên từ 1 đến 100.' : 'Giảm tiền trực tiếp; tối đa hai chữ số lẻ, dùng dấu chấm thập phân. Không tự làm tròn.';
    }
    function setBusy(value) {
        busy = value; dialog.setAttribute('aria-busy', String(value)); for (const element of dialog.querySelectorAll('button,input,select')) element.disabled = value;
        $('promotion-dialog-save').disabled = value || !ready; $('promotion-delete-confirm').disabled = value || !ready;
        if (mode === 'item-create') $('promotion-MaThuoc').disabled = value || !pickerReady;
        for (const button of $('promotion-product-results').querySelectorAll('button[data-id]')) button.disabled = value || items.some(item => item.MaThuoc === Number(button.dataset.id));
        $('promotion-dialog-save').textContent = value ? 'Đang lưu…' : 'Lưu'; $('promotion-delete-confirm').textContent = value ? 'Đang xóa…' : 'Xác nhận xóa';
    }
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
    async function loadPicker(reset = true) {
        if (!active || mode !== 'item-create' || !dialog.open || busy || (!reset && pickerLoading)) return;
        const attempt = reset ? begin('picker') : { version: slots.get('picker').version, signal: slots.get('picker').controller.signal };
        const dialogAttempt = slots.get('dialog').version;
        const valid = () => alive('picker', attempt) && dialogAttempt === slots.get('dialog').version && dialog.open;
        if (reset) {
            pickerReady = false; pickerStreams = []; pickerIndex = 0; pickerSeen = new Set();
            $('promotion-product-results').replaceChildren(); $('promotion-product-results').scrollTop = 0;
            $('promotion-MaThuoc').value = ''; $('promotion-MaThuoc').disabled = true; $('promotion-picked-summary').textContent = '';
            $('promotion-picker-toggle').textContent = 'Tìm kiếm và chọn thuốc…';
        }
        pickerLoading = true; $('promotion-picker-status').textContent = 'Đang tải thuốc…';
        $('promotion-picker-retry').hidden = true; $('promotion-product-results').setAttribute('aria-busy', 'true');
        try {
            await pickerCategoriesTask;
            if (!valid()) return;
            if (reset) {
                pickerStreams = [{ search: pickerSearch, page: 0 }];
                const term = pickerNormalize(pickerSearch);
                if (term) for (const category of pickerCategories) if (pickerNormalize(category.TenLoaiThuoc).includes(term)) pickerStreams.push({ search: '', category_id: category.MaLoaiThuoc, page: 0 });
            }
            let added = 0;
            const assigned = new Set(items.map(item => item.MaThuoc));
            while (pickerIndex < pickerStreams.length && added === 0) {
                const source = pickerStreams[pickerIndex];
                const data = await getProducts({ search: source.search, category_id: source.category_id, page: source.page + 1, per_page: 20, sort_by: 'TenThuoc', sort_order: 'asc' }, { signal: attempt.signal });
                if (!valid()) return;
                if (data.code !== 'PRODUCTS_LISTED' || !Array.isArray(data.items) || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new ApiError('INVALID_RESPONSE');
                for (const item of data.items) {
                    if (!Number.isSafeInteger(item.MaThuoc) || typeof item.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                    if (pickerSeen.has(item.MaThuoc)) continue;
                    pickerSeen.add(item.MaThuoc); added++; products.set(item.MaThuoc, item);
                    const row = n('li'), button = n('button'), info = n('div', undefined, 'promotion-picker-info');
                    const imageBox = n('div', 'Chưa có ảnh', 'promotion-picker-image'); imageBox.setAttribute('aria-hidden', 'true');
                    if (item.HinhAnh && validHttps(item.HinhAnh)) {
                        const image = n('img'); image.alt = ''; image.width = 56; image.height = 56; image.loading = 'lazy'; image.decoding = 'async'; image.referrerPolicy = 'no-referrer';
                        image.addEventListener('error', () => imageBox.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true });
                        image.src = item.HinhAnh; imageBox.replaceChildren(image);
                    }
                    button.type = 'button'; button.dataset.id = item.MaThuoc; button.disabled = assigned.has(item.MaThuoc);
                    button.setAttribute('aria-pressed', String($('promotion-MaThuoc').value === String(item.MaThuoc)));
                    info.append(n('strong', item.TenThuoc), n('span', `Mã vạch: ${item.MaVach || 'Chưa có'}`));
                    if (assigned.has(item.MaThuoc)) info.append(n('span', 'Đã có trong chương trình', 'promotion-picker-assigned'));
                    button.append(imageBox, info); row.append(button); $('promotion-product-results').append(row);
                }
                source.page++;
                if (source.page >= data.pages) pickerIndex++;
            }
            pickerReady = true; $('promotion-MaThuoc').disabled = busy;
            $('promotion-picker-status').textContent = (pickerSeen.size ? `${pickerSeen.size} thuốc${pickerIndex < pickerStreams.length ? ' · Cuộn xuống để xem thêm' : ''}` : 'Không có thuốc phù hợp.') + (pickerCategoryError ? ' · Chưa thể tìm theo danh mục.' : '');
            if (pickerCategoryError) $('promotion-picker-retry').hidden = false;
        } catch (error) {
            if (valid() && error.code !== 'REQUEST_ABORTED' && !access(error)) { $('promotion-picker-status').textContent = promotionError(error); $('promotion-picker-retry').hidden = false; }
        } finally {
            if (valid()) { pickerLoading = false; $('promotion-product-results').setAttribute('aria-busy', 'false'); requestAnimationFrame(pickerMayLoadMore); }
        }
    }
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
        if (ready) { if (itemMode) { pickerCategoriesTask = loadPickerCategories(); loadPicker(); $('promotion-picker-toggle').focus(); } else $('promotion-TenChuongTrinh').focus(); return; }
        try {
            const data = itemMode ? await api.getPromotionItem(detailId, id, { signal: attempt.signal }) : await api.getPromotion(id, { signal: attempt.signal });
            if (!alive('dialog', attempt) || !dialog.open) return;
            if (itemMode) {
                checkItem(data.item, detailId); if (data.item.MaThuoc !== id) throw new ApiError('INVALID_RESPONSE');
                $('promotion-selected-product').textContent = `${products.get(id)?.TenThuoc || 'Chưa tải được tên thuốc'} · Mã vạch: ${products.get(id)?.MaVach || 'Chưa có'}`;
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
    async function save(removing = false) {
        if (!active || busy || !ready) return;
        clearErrors(); const itemMode = mode.startsWith('item-'), create = mode.endsWith('create');
        const values = Object.fromEntries(fieldNames.map(key => [key, $(`promotion-${key}`).value]));
        const { data, errors } = itemMode ? validatePromotionItem(values, { create, quantityEditable: !create }) : validatePromotion(values);
        if (!removing && itemMode && create && (!pickerReady || items.some(item => item.MaThuoc === data.MaThuoc))) errors.MaThuoc = !pickerReady ? 'Chưa tải được thuốc. Nhập lại từ khóa hoặc thử tải thuốc lại.' : 'Thuốc đã có trong chương trình.';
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
    $('promotion-form').addEventListener('submit', event => { event.preventDefault(); save(); }); $('promotion-delete-confirm').addEventListener('click', () => save(true));
    for (const id of ['promotion-dialog-close', 'promotion-dialog-cancel']) $(id).addEventListener('click', () => { if (!busy) closeDialog(); });
    dialog.addEventListener('cancel', event => { if (busy) event.preventDefault(); }); document.addEventListener('keydown', event => { if (dialog.open && busy && event.key === 'Escape') event.preventDefault(); });
    dialog.addEventListener('close', () => { if (dialog.open) return; cancelPickerSearch(); cancel('dialog'); cancel('picker'); cancel('picker-categories'); ready = false; busy = false; document.body.classList.remove('category-modal-open'); if (active) (opener?.isConnected && opener.getClientRects().length ? opener : current ? $('promotion-item-add') : $('promotions-list-title')).focus(); });
    for (const key of fieldNames) $(`promotion-${key}`).addEventListener('input', () => { $(`promotion-${key}-error`).textContent = ''; $(`promotion-${key}`).removeAttribute('aria-invalid'); });
    $('promotion-LoaiGiamGia').addEventListener('change', discountLabel);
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
    $('promotion-product-search').addEventListener('keydown', event => { if (event.key === 'Enter' && !event.isComposing) { event.preventDefault(); searchPicker(); } });
    $('promotion-product-results').addEventListener('scroll', pickerMayLoadMore, { passive: true });
    $('promotion-product-results').addEventListener('click', event => {
        const button = event.target.closest('button[data-id]');
        if (!button || button.disabled || busy || !pickerReady) return;
        $('promotion-MaThuoc').value = button.dataset.id;
        $('promotion-MaThuoc-error').textContent = '';
        $('promotion-picked-summary').textContent = `Đã chọn: ${products.get(Number(button.dataset.id)).TenThuoc}`;
        const choice = $('promotion-picker-toggle');
        const image = button.querySelector('.promotion-picker-image').cloneNode(true);
        image.querySelector('img')?.addEventListener('error', () => image.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true });
        choice.replaceChildren(image, n('strong', products.get(Number(button.dataset.id)).TenThuoc));
        for (const option of $('promotion-product-results').querySelectorAll('button')) option.setAttribute('aria-pressed', String(option === button));
        expandPicker(false, true);
    });
    $('promotion-add').addEventListener('click', event => openDialog('program-create', undefined, event.currentTarget)); $('promotion-item-add').addEventListener('click', event => openDialog('item-create', undefined, event.currentTarget));
    $('promotions-body').addEventListener('click', event => { const button = event.target.closest('[data-promotion-action]'); if (!button) return; const id = Number(button.dataset.id); if (button.dataset.promotionAction === 'view') openDetail(id); else openDialog(`program-${button.dataset.promotionAction}`, id, button); });
    itemTable.body.addEventListener('click', event => { const button = event.target.closest('[data-item-action]'); if (button) openDialog(`item-${button.dataset.itemAction}`, Number(button.dataset.id), button); });
    $('promotions-filters').addEventListener('submit', event => { event.preventDefault(); filters = { search: $('promotions-search').value.trim(), status: $('promotions-status').value }; page = 1; drawList(); });
    $('promotions-prev').addEventListener('click', () => { page--; drawList(); }); $('promotions-next').addEventListener('click', () => { page++; drawList(); });
    for (const id of ['promotions-refresh', 'promotions-retry']) $(id).addEventListener('click', loadList);
    $('promotion-back').addEventListener('click', showList); for (const id of ['promotion-detail-refresh', 'promotion-detail-retry']) $(id).addEventListener('click', () => openDetail(detailId));
    let renderedDay = vietnamToday();
    function refreshDates() { const today = vietnamToday(); if (!active || today === renderedDay) return; renderedDay = today; if (listReady) drawList(); if (current) drawIdentity(); }
    const dateTimer = setInterval(refreshDates, 60000); window.addEventListener('pagehide', () => clearInterval(dateTimer), { once: true });
    window.addEventListener('focus', refreshDates); document.addEventListener('visibilitychange', () => { if (!document.hidden) refreshDates(); });
    function deactivate() { cancelSearch(); active = false; for (const key of slots.keys()) cancel(key); closeDialog(); }
    return {
        activate() { if (active) return; active = true; if (detailId) openDetail(detailId); else { $('promotion-detail-view').hidden = true; $('promotions-list-view').hidden = false; loadList(); } },
        deactivate,
        clear() {
            deactivate(); programs = []; items = []; products.clear(); current = undefined; detailId = undefined; listReady = itemsReady = false; page = itemPage = 1;
            filters = { search: '', status: '' }; $('promotions-filters').reset(); $('promotion-form').reset(); clearErrors(); feedback(); itemTable.clear();
            for (const id of ['promotions-body', 'promotion-identity']) $(id).replaceChildren();
            $('promotion-MaThuoc').value = ''; $('promotion-product-results').replaceChildren(); $('promotion-picked-summary').textContent = ''; pickerCategories = []; pickerStreams = []; pickerSeen = new Set(); $('promotion-MaThuoc').disabled = true; $('promotion-item-add').disabled = true;
            for (const id of ['promotions-count', 'promotions-page', 'promotion-detail-status', 'promotion-dialog-context', 'promotion-dialog-loading', 'promotion-selected-product', 'promotion-delete-name', 'promotion-picker-status']) $(id).textContent = '';
            $('promotion-product-search').value = ''; listState('Đăng nhập để tải chương trình.');
        }
    };
}
