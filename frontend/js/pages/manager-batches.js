/** Điều phối dữ liệu và sự kiện cho màn hình quản lý lô thuốc. */
import { notifyManager } from '../components/manager-state.js';
import { getProducts, getProduct } from '../api/products.js';
import { getCategories } from '../api/categories.js';
import { getBatches, getBatch, createBatch, updateBatch, deleteBatch } from '../api/batches.js';
import { ApiError } from '../api/auth.js';
import { setupLiveSearch } from '../utils/live-search.js';
import { validHttps } from '../utils/product-validation.js';
import { formatUnitPrice } from '../utils/unit-validation.js';
import { BATCH_FIELDS, validateBatch, formatBatchDate, expiryText, vietnamToday, dateValue, stockError } from '../utils/batch-validation.js';
import { stockNode as n, setupStockTable } from '../components/stock-table.js';

/** setupBatches: Khởi tạo tìm thuốc, tải danh sách lô và biểu mẫu thao tác với lô. */
export function setupBatches({ root, onAccessError }) {
    const $ = /** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */ id => document.getElementById(id), dialog = $('batch-dialog');
    const picker = $('batch-picker');
    function setPickerOpen(open) {
        $('batch-picker-panel').hidden = !open;
        $('batch-search').setAttribute('aria-expanded', String(open));
        if (open) requestAnimationFrame(maybeLoadMore);
    }
    function imageFor(item) {
        const frame = n('div', 'Chưa có ảnh', 'batch-result-image');
        frame.setAttribute('aria-hidden', 'true');
        if (item.HinhAnh && validHttps(item.HinhAnh)) {
            const image = n('img'); image.alt = ''; image.width = 56; image.height = 56;
            image.loading = 'lazy'; image.decoding = 'async'; image.referrerPolicy = 'no-referrer';
            image.addEventListener('error', () => frame.replaceChildren(document.createTextNode('Chưa có ảnh')), { once: true });
            image.src = item.HinhAnh; frame.replaceChildren(image);
        }
        return frame;
    }
    let active = false, productId, product, pendingId, search = '', page = 1;
    let categoryVersion = 0, categoryController;
    let pickerVersion = 0, selectionVersion = 0, listVersion = 0, dialogVersion = 0;
    let pickerController, selectionController, listController, dialogController;
    let busy = false, ready = false, mode, batchId, opener;
    const cancelSearch = setupLiveSearch({ input: $('batch-search'), form: $('batch-product-search'), /** isActive: Kiểm tra màn hình còn hoạt động trước khi tìm kiếm hoặc cập nhật. */ isActive: () => active });
    /** count: Định dạng số lượng trong màn hình lô thuốc. */
    const count = value => new Intl.NumberFormat('vi-VN').format(value);
    /** checkBatch: Kiểm tra dữ liệu lô nhận từ API trước khi sử dụng. */
    function checkBatch(batch, id) {
        if (!batch || !Number.isInteger(batch.MaLo) || batch.MaThuoc !== id || typeof batch.SoLoSanXuat !== 'string' || dateValue(batch.NgaySanXuat) === null || dateValue(batch.HanSuDung) === null || ![batch.SoLuongNhap, batch.SoLuongTon, batch.GiaNhap].every(Number.isSafeInteger)) throw new ApiError('INVALID_RESPONSE');
    }
    /** access: Chuyển lỗi xác thực, quyền truy cập về bộ xử lý của màn hình. */
    function access(error) {
        if (['UNAUTHENTICATED', 'FORBIDDEN', 'ACCOUNT_LOCKED'].includes(error.code)) { onAccessError(error); return true; }
        return false;
    }
    /** feedback: Hiển thị phản hồi thành công hoặc lỗi của tác vụ. */
    function feedback(text = '') { if (text) notifyManager(text); $('batch-feedback').textContent = ''; $('batch-feedback').hidden = true; }
    /** row: Dựng hàng lô thuốc cùng thao tác tương ứng. */
    const row = batch => {
        checkBatch(batch, productId);
        const tr = n('tr'), actions = n('td');
        for (const [action, label] of [['view', 'Xem'], ['edit', 'Sửa'], ['delete', 'Yêu cầu xóa']]) {
            const button = n('button', label, `categories-action${action === 'delete' ? ' categories-action--delete' : ''}`);
            button.type = 'button'; button.dataset.batchAction = action; button.dataset.id = batch.MaLo;
            button.setAttribute('aria-label', `${label} lô ${batch.SoLoSanXuat}`); actions.append(button);
        }
        const name = n('th', batch.SoLoSanXuat); name.scope = 'row';
        tr.append(name, n('td', formatBatchDate(batch.NgaySanXuat), 'stock-date'), n('td', formatBatchDate(batch.HanSuDung), 'stock-date'), n('td', count(batch.SoLuongNhap), 'stock-number'), n('td', count(batch.SoLuongTon), 'stock-number'), n('td', formatUnitPrice(batch.GiaNhap), 'stock-number'), n('td', expiryText(batch.HanSuDung, vietnamToday())), actions);
        return tr;
    };
    row.search = /** Callback: Thực hiện bước xử lý được truyền cho thành phần hiện tại. */ batch => batch.SoLoSanXuat;
    const table = setupStockTable({ root: $('batch-table'), id: 'batches', title: 'Các lô của thuốc đang chọn', description: 'Trạng thái hạn theo ngày Việt Nam trên thiết bị. Backend hiện không cho phép xóa lô.', columns: [['Số lô sản xuất'], ['Ngày sản xuất'], ['Hạn sử dụng'], ['SL nhập', true], ['SL tồn', true], ['Giá nhập (VND)', true], ['Trạng thái hạn'], ['Thao tác']], filterLabel: 'Lọc số lô trong trang này', onLoad: loadList, renderRow: row });
    table.clear('Chọn một thuốc để tải danh sách lô.');
    for (const [name, label, type] of BATCH_FIELDS) {
        const wrap = n('div'), caption = n('label', `${label} *`), input = n('input', undefined, 'categories-input'), error = n('p', '', 'category-dialog__error');
        input.id = `batch-${name}`; input.name = name; input.type = type; input.required = true;
        if (['GiaNhap', 'SoLuongNhap'].includes(name)) input.inputMode = 'numeric';
        caption.htmlFor = input.id; error.id = `${input.id}-error`; error.setAttribute('role', 'status'); input.setAttribute('aria-describedby', error.id);
        input.addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => { error.textContent = ''; input.removeAttribute('aria-invalid'); });
        wrap.append(caption, input, error); $('batch-fields').append(wrap);
    }
    const normalize = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase().trim();
    let categories = [], categoriesTask, streams = [], streamIndex = 0, pickerLoading = false;
    let seenProducts = new Set();
    /** loadCategories: Tải danh mục thuốc vào lựa chọn hoặc bộ lọc. */
    async function loadCategories() {
        categoryController?.abort(); categoryController = new AbortController(); const attempt = ++categoryVersion;
        $('batch-categories-status').textContent = ''; $('batch-categories-retry').hidden = true;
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
            if (!access(error)) { $('batch-categories-status').textContent = 'Chưa tải được danh mục. Bạn vẫn có thể tìm theo tên hoặc mã thuốc.'; $('batch-categories-retry').hidden = false; }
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
            $('batch-product-results').replaceChildren(); $('batch-picker-panel').scrollTop = 0;
        }
        const attempt = pickerVersion, signal = pickerController.signal;
        pickerLoading = true;
        $('batch-products-retry').hidden = true;
        $('batch-picker-status').textContent = seenProducts.size ? 'Đang tải thêm thuốc…' : 'Đang tìm thuốc…';
        $('batch-product-results').setAttribute('aria-busy', 'true');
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
                const data = await getProducts({ search: source.search, category_id: source.category_id, page: source.page + 1, per_page: 20, sort_by: 'TenThuoc', sort_order: 'asc' }, { signal });
                if (!active || attempt !== pickerVersion || signal.aborted) return;
                if (data.code !== 'PRODUCTS_LISTED' || !Array.isArray(data.items) || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new ApiError('INVALID_RESPONSE');
                for (const item of data.items) {
                    if (!Number.isSafeInteger(item.MaThuoc) || typeof item.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                    if (seenProducts.has(item.MaThuoc)) continue;
                    seenProducts.add(item.MaThuoc); added++;
                    const row = n('li'), button = n('button'), info = n('div', undefined, 'batch-result-info');
                    button.type = 'button'; button.dataset.id = item.MaThuoc;
                    button.setAttribute('aria-pressed', String(item.MaThuoc === productId));
                    info.append(n('strong', item.TenThuoc), n('span', `Quy cách: ${item.QuyCachDongGoi || 'Chưa có thông tin'}`), n('span', `Mã vạch: ${item.MaVach || 'Chưa có'}`));
                    button.append(imageFor(item), info); row.append(button); $('batch-product-results').append(row);
                }
                source.page++; source.pages = data.pages;
                if (source.page >= source.pages) streamIndex++;
            }
            $('batch-picker-status').textContent = seenProducts.size ? `${seenProducts.size} thuốc${streamIndex < streams.length ? ' · Cuộn xuống để xem thêm' : ''}` : 'Không tìm thấy thuốc phù hợp.';
        } catch (error) {
            if (!active || attempt !== pickerVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('batch-picker-status').textContent = stockError(error); $('batch-products-retry').hidden = false; }
        } finally {
            if (active && attempt === pickerVersion) {
                pickerLoading = false; $('batch-product-results').setAttribute('aria-busy', 'false');
                requestAnimationFrame(maybeLoadMore);
            }
        }
    }
    function maybeLoadMore() {
        const panel = $('batch-picker-panel');
        if (active && !panel.hidden && !pickerLoading && $('batch-products-retry').hidden && streamIndex < streams.length && panel.scrollTop + panel.clientHeight >= panel.scrollHeight - 100) loadProducts(false);
    }
    /** selectProduct: Chọn thuốc và tải dữ liệu phụ thuộc của thuốc đó. */
    async function selectProduct(id) {
        if (!active || busy || !Number.isInteger(id) || id <= 0) return;
        closeDialog(); listVersion++; listController?.abort(); selectionController?.abort();
        selectionController = new AbortController(); const attempt = ++selectionVersion;
        productId = id; pendingId = id; product = undefined; page = 1; feedback(); table.loading();
        $('batch-product-identity').replaceChildren(); $('batch-product-identity').hidden = true; $('batch-add').disabled = true;
        try {
            const data = await getProduct(id, { signal: selectionController.signal });
            if (!active || attempt !== selectionVersion) return;
            if (data.code !== 'PRODUCT_FOUND' || data.product?.MaThuoc !== id || typeof data.product.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
            product = data.product; const identity = n('div'); identity.append(n('h3', product.TenThuoc), n('p', `Mã dược: ${product.MaDuoc} · SĐK: ${product.SoDangKy}`), n('p', `Mã vạch: ${product.MaVach || 'Chưa có'}`));
            identity.append(n('p', `Quy cách đóng gói: ${product.QuyCachDongGoi || 'Chưa có thông tin'}`));
            if (validHttps(product.HinhAnh)) { const image = n('img'); image.alt = `Ảnh ${product.TenThuoc}`; image.referrerPolicy = 'no-referrer'; image.src = product.HinhAnh; image.addEventListener('error', /** Callback: Xử lý sự kiện «error» của phần tử. */ () => { image.hidden = true; }); $('batch-product-identity').append(image); }
            $('batch-product-identity').append(identity); $('batch-product-identity').hidden = false; $('batch-add').disabled = false;
            $('batch-search').placeholder = `${product.TenThuoc} · Tìm thuốc khác…`;
            if (!$('batch-picker-panel').hidden) $('batch-search').focus({ preventScroll: true });
            setPickerOpen(false);
            for (const button of $('batch-product-results').querySelectorAll('button[data-id]')) button.setAttribute('aria-pressed', String(Number(button.dataset.id) === id));
            loadList(1);
        } catch (error) {
            if (!active || attempt !== selectionVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) table.error(stockError(error));
        }
    }
    /** loadList: Tải danh sách theo bộ lọc và trang hiện tại. */
    async function loadList(nextPage = page) {
        if (!active) return;
        if (!product) { if (productId) selectProduct(productId); return; }
        listController?.abort(); listController = new AbortController(); const attempt = ++listVersion, id = productId;
        page = nextPage; table.loading();
        try {
            const data = await getBatches(id, { page, per_page: 20 }, { signal: listController.signal });
            if (!active || attempt !== listVersion || id !== productId) return;
            if (data.code !== 'BATCHES_LISTED' || !Array.isArray(data.items)) throw new ApiError('INVALID_RESPONSE');
            data.items.forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ batch => checkBatch(batch, id));
            if (!data.items.length && page > 1) return loadList(Math.max(1, data.pages));
            table.render(data);
        } catch (error) {
            if (!active || attempt !== listVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) table.error(stockError(error));
        }
    }
    /** clearErrors: Xóa lỗi các trường trước lần kiểm tra tiếp theo. */
    function clearErrors() {
        $('batch-dialog-error').textContent = '';
        for (const [name] of BATCH_FIELDS) { $(`batch-${name}-error`).textContent = ''; $(`batch-${name}`).removeAttribute('aria-invalid'); }
    }
    /** setBusy: Khóa hoặc mở điều khiển khi đang xử lý tác vụ. */
    function setBusy(value) {
        busy = value; dialog.setAttribute('aria-busy', String(value));
        for (const control of dialog.querySelectorAll('input,button')) control.disabled = value;
        $('batch-SoLuongNhap').disabled = value || mode !== 'create';
        $('batch-save').disabled = value || !ready; $('batch-delete-confirm').disabled = value || !ready;
        $('batch-save').textContent = value ? 'Đang lưu…' : mode === 'create' ? 'Thêm lô thuốc' : 'Lưu thay đổi';
        $('batch-delete-confirm').textContent = value ? 'Đang gửi…' : 'Xác nhận yêu cầu xóa';
    }
    /** closeDialog: Đóng hộp thoại, dọn lỗi và khôi phục focus. */
    function closeDialog() { dialogVersion++; dialogController?.abort(); ready = false; busy = false; if (dialog.open) dialog.close(); document.body.classList.remove('category-modal-open'); }
    /** openDialog: Chuẩn bị biểu mẫu và mở hộp thoại theo chế độ thao tác. */
    async function openDialog(action, id, source) {
        if (!active || !product || busy) return;
        dialogController?.abort(); dialogController = new AbortController(); const attempt = ++dialogVersion, selectedId = productId;
        mode = action; batchId = id; opener = source; ready = action === 'create'; clearErrors(); $('batch-form').reset();
        $('batch-dialog-title').textContent = ({ create: 'Thêm lô thuốc', edit: 'Sửa thông tin lô', view: 'Chi tiết lô thuốc', delete: 'Yêu cầu xóa lô' })[action];
        $('batch-dialog-context').textContent = product.TenThuoc;
        $('batch-dialog-status').textContent = ready ? '' : 'Đang lấy dữ liệu hiện tại…';
        $('batch-form').hidden = !ready; $('batch-detail-panel').hidden = true; $('batch-delete-panel').hidden = action !== 'delete';
        $('batch-detail-panel').replaceChildren(); $('batch-delete-name').textContent = '';
        setBusy(false); dialog.showModal(); document.body.classList.add('category-modal-open');
        if (ready) { $('batch-SoLoSanXuat').focus(); return; }
        try {
            const data = await getBatch(selectedId, id, { signal: dialogController.signal });
            if (!active || attempt !== dialogVersion || !dialog.open) return;
            if (data.code !== 'BATCH_FOUND' || data.batch?.MaLo !== id) throw new ApiError('INVALID_RESPONSE'); checkBatch(data.batch, selectedId);
            const batch = data.batch; ready = true; $('batch-dialog-status').textContent = `SL nhập: ${count(batch.SoLuongNhap)} · SL tồn: ${count(batch.SoLuongTon)}`;
            if (action === 'edit') { for (const [name] of BATCH_FIELDS) $(`batch-${name}`).value = batch[name]; $('batch-form').hidden = false; }
            if (action === 'view') {
                const dl = n('dl');
                for (const [name, label] of [...BATCH_FIELDS, ['SoLuongTon', 'Số lượng tồn']]) {
                    const value = ['NgaySanXuat', 'HanSuDung'].includes(name) ? formatBatchDate(batch[name]) : name === 'GiaNhap' ? formatUnitPrice(batch[name]) : String(batch[name]);
                    dl.append(n('dt', label), n('dd', value));
                }
                dl.append(n('dt', 'Trạng thái hạn theo ngày Việt Nam'), n('dd', expiryText(batch.HanSuDung, vietnamToday()))); $('batch-detail-panel').append(dl); $('batch-detail-panel').hidden = false;
            }
            if (action === 'delete') $('batch-delete-name').textContent = `${batch.SoLoSanXuat} · ${product.TenThuoc}`;
            setBusy(false); (action === 'edit' ? $('batch-SoLoSanXuat') : $('batch-close')).focus();
        } catch (error) {
            if (!active || attempt !== dialogVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('batch-dialog-status').textContent = ''; $('batch-dialog-error').textContent = stockError(error); }
        }
    }
    /** save: Kiểm tra biểu mẫu, lưu thay đổi và cập nhật giao diện. */
    async function save(remove = false) {
        if (!active || !ready || busy || !product) return;
        clearErrors(); const create = mode === 'create';
        const { data, errors } = validateBatch(Object.fromEntries(BATCH_FIELDS.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ ([name]) => [name, $(`batch-${name}`).value])), create);
        if (!remove && Object.keys(errors).length) {
            for (const [name, message] of Object.entries(errors)) { $(`batch-${name}-error`).textContent = message; $(`batch-${name}`).setAttribute('aria-invalid', 'true'); }
            $(`batch-${Object.keys(errors)[0]}`).focus(); return;
        }
        const attempt = dialogVersion, id = productId, selectedBatch = batchId; setBusy(true);
        try {
            if (remove) {
                // Module 02.4 deliberately has no successful DELETE response.
                await deleteBatch(id, selectedBatch); throw new ApiError('INVALID_RESPONSE');
            }
            const result = create ? await createBatch(id, data) : await updateBatch(id, selectedBatch, data);
            if (!active || attempt !== dialogVersion || id !== productId) return;
            if (result.code !== (create ? 'BATCH_CREATED' : 'BATCH_UPDATED') || (!create && result.batch?.MaLo !== selectedBatch)) throw new ApiError('INVALID_RESPONSE');
            checkBatch(result.batch, id); closeDialog(); feedback(create ? 'Đã thêm lô. Backend khởi tạo lượng tồn từ lượng nhập.' : 'Đã cập nhật thông tin lô. Lượng nhập và lượng tồn được giữ nguyên.'); loadList(page);
        } catch (error) {
            if (!active || attempt !== dialogVersion) return;
            if (!access(error)) {
                $('batch-dialog-error').textContent = stockError(error);
                if (['BATCH_NOT_FOUND', 'PRODUCT_NOT_FOUND', 'BATCH_DELETE_UNSAFE', 'BATCH_STOCK_INCONSISTENT'].includes(error.code)) ready = false;
                $('batch-dialog-error').focus();
            }
        } finally { if (attempt === dialogVersion) setBusy(false); }
    }
    $('batch-form').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => { event.preventDefault(); save(); });
    $('batch-search').addEventListener('focus', () => { if (active) setPickerOpen(true); });
    $('batch-search').addEventListener('click', () => {
        if (active) { $('batch-search').focus({ preventScroll: true }); setPickerOpen(true); }
    });
    picker.addEventListener('keydown', event => {
        if (event.key === 'Escape' && !$('batch-picker-panel').hidden) {
            event.preventDefault(); event.stopPropagation();
            $('batch-search').focus({ preventScroll: true }); setPickerOpen(false);
        } else if (event.key === 'ArrowDown' && event.target === $('batch-search')) {
            event.preventDefault(); setPickerOpen(true);
            $('batch-product-results').querySelector('button')?.focus();
        }
    });
    document.addEventListener('click', event => {
        if (!picker.contains(event.target)) setPickerOpen(false);
    });
    picker.addEventListener('focusout', event => { if (event.relatedTarget && !picker.contains(event.relatedTarget)) setPickerOpen(false); });
    $('batch-delete-confirm').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => save(true));
    for (const id of ['batch-close', 'batch-cancel']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (!busy) closeDialog(); });
    dialog.addEventListener('cancel', /** Callback: Xử lý sự kiện «cancel» của phần tử. */ event => { if (busy) event.preventDefault(); });
    document.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => { if (dialog.open && busy && event.key === 'Escape') event.preventDefault(); });
    dialog.addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => { if (dialog.open) return; dialogVersion++; dialogController?.abort(); ready = false; busy = false; document.body.classList.remove('category-modal-open'); if (active) (opener?.isConnected && opener.getClientRects().length ? opener : $('batch-add')).focus(); });
    $('batch-add').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => openDialog('create', undefined, event.currentTarget));
    table.body.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => { const button = event.target.closest('[data-batch-action]'); if (button) openDialog(button.dataset.batchAction, Number(button.dataset.id), button); });
    $('batch-product-results').addEventListener('click', event => {
        const button = event.target.closest/** Callback: Xử lý sự kiện «change» của phần tử. */ ('button[data-id]');
        if (button) selectProduct(Number(button.dataset.id));
    });
    $('batch-product-search').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        event.preventDefault(); const value = $('batch-search').value.trim();
        $('batch-search-error').textContent = [...value].length > 255 || value.includes('\0') ? 'Từ khóa tối đa 255 ký tự, không chứa NUL.' : '';
        if ($('batch-search-error').textContent) return;
        search = value; setPickerOpen(true); loadProducts();
    });
    $('batch-categories-retry').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { categoriesTask = loadCategories(); loadProducts(); });
    $('batch-picker-panel').addEventListener('scroll', maybeLoadMore, { passive: true });
    $('batch-products-retry').addEventListener('click', () => loadProducts(false));
    /** deactivate: Dừng tải và cập nhật khi rời màn hình quản lý lô thuốc. */
    function deactivate() { cancelSearch(); active = false; setPickerOpen(false); categoryVersion++; categoryController?.abort(); pickerVersion++; selectionVersion++; listVersion++; pickerController?.abort(); selectionController?.abort(); listController?.abort(); closeDialog(); }
    return {
        /** activate: Bật và tải dữ liệu cho màn hình quản lý lô thuốc. */
        activate() { if (active) return; active = true; categoriesTask = loadCategories(); loadProducts(); if (pendingId) selectProduct(pendingId); },
        /** openProduct: Ghi nhớ mã thuốc và chọn thuốc ngay nếu màn hình lô đang hoạt động. */
        openProduct(id) { pendingId = id; if (active) selectProduct(id); },
        deactivate,
        /** clear: Dọn dữ liệu tạm và tác vụ của màn hình quản lý lô thuốc. */
        clear() {
            deactivate(); productId = product = pendingId = undefined; page = 1; search = ''; categories = []; streams = []; seenProducts = new Set(); pickerLoading = false;
            $('batch-search').placeholder = 'Tên thuốc, danh mục, mã vạch, mã dược…';
            $('batch-categories-status').textContent = ''; $('batch-categories-retry').hidden = true;
            $('batch-product-search').reset(); $('batch-product-results').replaceChildren(); $('batch-add').disabled = true;
            $('batch-product-identity').replaceChildren(); $('batch-product-identity').hidden = true; $('batch-form').reset(); $('batch-detail-panel').replaceChildren();
            for (const id of ['batch-picker-status', 'batch-search-error', 'batch-dialog-context', 'batch-dialog-status', 'batch-delete-name']) $(id).textContent = '';
            clearErrors(); feedback(); table.clear('Chọn một thuốc để tải danh sách lô.');
        }
    };
}
