/** Điều phối dữ liệu và sự kiện cho màn hình quản lý thuốc. */
import { notifyManager, managerIcon } from '../components/manager-state.js';
import { getProducts, getProduct, createProduct, updateProduct, deleteProduct, discontinueProduct, reactivateProduct, uploadProductImage } from '../api/products.js';
import { getCategories } from '../api/categories.js';
import { ApiError } from '../api/auth.js';
import { setupLiveSearch } from '../utils/live-search.js';
import { PRODUCT_GROUPS, PRODUCT_FIELDS, validateProduct, validateImageFile, validHttps, productErrorMessage } from '../utils/product-validation.js';

/** node: Tạo phần tử DOM với nội dung và lớp CSS được chỉ định. */
const node = (tag, text, className) => {
    const value = document.createElement(tag);
    if (text !== undefined) value.textContent = text;
    if (className) value.className = className;
    return value;
};
/** classifications: Tạo lựa chọn phân loại thuốc trên biểu mẫu. */
const classifications = value => value ? 'Cần dược sĩ tư vấn' : 'Không cần tư vấn';
/** prescriptionLabel: Chuyển cờ thuốc kê đơn thành nhãn hiển thị. */
const prescriptionLabel = value => value === true ? 'Thuốc kê đơn' : value === false ? 'Thuốc không kê đơn' : 'Chưa xác định kê đơn';

/** setupProducts: Khởi tạo bộ lọc, danh sách và vùng xem, tạo, sửa thông tin thuốc. */
export function setupProducts({ root, onAccessError }) {
    /** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
    const $ = id => document.getElementById(id);
    /** field: Tra trường biểu mẫu theo mã của thuộc tính thuốc. */
    const field = name => $(`product-${name}`);
    const dialog = $('product-delete-dialog');
    let active = false, page = 1, perPage = 20, filters = { sort_by: 'MaThuoc', sort_order: 'desc' }, categories = new Map(), categoriesReady = false;
    let listVersion = 0, detailVersion = 0, categoryVersion = 0, deleteVersion = 0;
    let listController, detailController, categoryController, deleteController;
    let mode = 'list', currentId, currentProduct, busy = false, ready = false, deleteReady = false, deleting = false, deleteId, opener;
    let selectedFile, objectUrl;
    let productAction = 'delete';
    const actionLabel = () => ({ discontinue: 'Ngưng sử dụng', reactivate: 'Kích hoạt lại', delete: 'Xóa thuốc' })[productAction];
    const cancelSearch = setupLiveSearch({ input: $('products-search'), form: $('products-filters'), /** isActive: Kiểm tra màn hình còn hoạt động trước khi tìm kiếm hoặc cập nhật. */ isActive: () => active && mode === 'list', filters: [$('products-category'), $('products-classification'), $('products-sort')] });

    // Static schema metadata generates labelled controls; API content is never interpreted as HTML.
    for (const group of PRODUCT_GROUPS) {
        const section = node('section', undefined, 'product-form-group');
        const title = node('h3', group.title); section.append(title);
        const grid = node('div', undefined, 'product-form-grid');
        for (const [name, label, type] of group.fields) {
            const wrap = node('div', undefined, 'products-field');
            const caption = node('label', `${label}${type === 'boolean' && name !== 'KeDon' ? '' : ' *'}`); caption.htmlFor = `product-${name}`;
            const input = node(type === 'text' ? 'textarea' : ['category', 'boolean'].includes(type) ? 'select' : 'input');
            input.className = 'categories-input';
            input.id = `product-${name}`; input.name = name;
            if (input.tagName === 'INPUT') input.type = type === 'integer' ? 'number' : 'text';
            if (type === 'integer') { input.min = '0'; input.max = '2147483647'; input.step = '1'; input.inputMode = 'numeric'; }
            if (type === 'boolean') {
                if (name === 'KeDon') { const option = node('option', 'Chọn phân loại kê đơn…'); option.value = ''; input.append(option); }
                for (const value of [false, true]) { const option = node('option', name === 'KeDon' ? prescriptionLabel(value) : classifications(value)); option.value = String(value); input.append(option); }
            }
            input.required = type !== 'boolean' || name === 'KeDon';
            input.setAttribute('aria-describedby', `${input.id}-error`);
            const error = node('p', '', 'category-dialog__error'); error.id = `${input.id}-error`; error.setAttribute('role', 'status');
            input.addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => { error.textContent = ''; input.removeAttribute('aria-invalid'); });
            wrap.append(caption, input, error);
            if (type === 'category') {
                const refresh = node('button', 'Làm mới danh mục', 'categories-action'); refresh.type = 'button';
                refresh.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
                    refresh.disabled = true; error.textContent = 'Đang tải danh mục…';
                    await loadCategories(); refresh.disabled = busy;
                    if (!active) return;
                    if (!categoriesReady) showFieldError('MaLoaiThuoc', 'Chưa tải được danh mục. Vui lòng thử lại.');
                    else { error.textContent = ''; input.removeAttribute('aria-invalid'); }
                });
                wrap.append(refresh);
            }
            grid.append(wrap);
        }
        section.append(grid); $('product-field-groups').append(section);
    }

    /** access: Chuyển lỗi xác thực, quyền truy cập về bộ xử lý của màn hình. */
    function access(error) {
        if (['UNAUTHENTICATED', 'FORBIDDEN', 'ACCOUNT_LOCKED'].includes(error.code)) { onAccessError(error); return true; }
        return false;
    }
    /** feedback: Hiển thị phản hồi thành công hoặc lỗi của tác vụ. */
    function feedback(text) { if (text) notifyManager(text); $('products-feedback').textContent = ''; $('products-feedback').hidden = true; }
    /** showFieldError: Hiển thị lỗi cạnh trường biểu mẫu tương ứng. */
    function showFieldError(name, text) {
        $(`product-${name}-error`).textContent = text;
        field(name).setAttribute('aria-invalid', 'true');
    }
    /** clearErrors: Xóa lỗi các trường trước lần kiểm tra tiếp theo. */
    function clearErrors() {
        $('product-form-error').textContent = '';
        for (const name of [...PRODUCT_FIELDS.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ item => item[0]), 'HinhAnh']) {
            $(`product-${name}-error`).textContent = ''; field(name).removeAttribute('aria-invalid');
        }
    }
    /** setBusy: Khóa hoặc mở điều khiển khi đang xử lý tác vụ. */
    function setBusy(value) {
        busy = value;
        $('product-form').setAttribute('aria-busy', String(value));
        for (const control of $('product-form').querySelectorAll('input,textarea,select,button')) control.disabled = value;
        $('product-back').disabled = value;
        $('product-add').disabled = value;
        $('product-save').disabled = value || !ready;
        $('product-upload').disabled = value || !selectedFile;
        field('MaLoaiThuoc').disabled = value || !categoriesReady;
        $('product-save').textContent = value ? 'Đang xử lý…' : mode === 'create' ? 'Thêm thuốc' : 'Lưu thay đổi';
    }
    /** revokePreview: Thu hồi URL ảnh xem trước để giải phóng tài nguyên trình duyệt. */
    function revokePreview() { if (objectUrl) URL.revokeObjectURL(objectUrl); objectUrl = undefined; }
    /** showImage: Đổi ảnh thuốc hiển thị theo URL hoặc tệp vừa chọn. */
    function showImage(url, image = $('product-image-preview'), placeholder = $('product-image-placeholder')) {
        const safe = url && (url === objectUrl || validHttps(url));
        image.hidden = !safe; placeholder.hidden = !!safe;
        if (safe) image.src = url; else image.removeAttribute('src');
    }
    $('product-image-preview').addEventListener('error', /** Callback: Xử lý sự kiện «error» của phần tử. */ () => {
        $('product-image-preview').hidden = true; $('product-image-placeholder').hidden = false;
        $('product-image-placeholder').textContent = 'Không tải được ảnh từ URL';
    });
    /** resetSelection: Xóa thuốc đang chọn và dữ liệu thao tác phụ thuộc. */
    function resetSelection() {
        revokePreview(); selectedFile = undefined; $('product-image-file').value = '';
        $('product-image-cancel').hidden = true; $('product-upload').disabled = true;
        $('product-image-placeholder').textContent = 'Chưa có ảnh thuốc'; showImage(field('HinhAnh').value);
    }
    /** state: Cập nhật trạng thái tải, trống, lỗi hoặc sẵn sàng. */
    function state(type, title = '', description = '') {
        $('products-list').setAttribute('aria-busy', String(type === 'loading'));
        $('products-state').hidden = type === 'ready'; $('products-table-wrap').hidden = type !== 'ready';
        $('products-state-title').textContent = title; $('products-state-description').textContent = description;
        $('products-retry').hidden = type !== 'error';
        if (type !== 'ready') { $('products-prev').disabled = true; $('products-next').disabled = true; }
    }
    /** categoryName: Tra tên danh mục từ mã danh mục của thuốc. */
    function categoryName(id) { return categories.get(id) || 'Chưa tải được tên danh mục'; }
    /** fillCategories: Điền danh mục vào điều khiển chọn tương ứng. */
    function fillCategories() {
        for (const id of ['products-category', 'product-MaLoaiThuoc']) {
            const select = $(id), previous = select.value;
            select.replaceChildren();
            const empty = node('option', id === 'products-category' ? 'Tất cả danh mục' : 'Chọn danh mục thuốc'); empty.value = ''; select.append(empty);
            for (const [value, text] of categories) { const option = node('option', text); option.value = value; select.append(option); }
            const selected = previous || (id === 'product-MaLoaiThuoc' && currentProduct ? String(currentProduct.MaLoaiThuoc) : '');
            if (selected && !categories.has(Number(selected))) {
                const option = node('option', 'Danh mục hiện tại — cần kiểm tra lại'); option.value = selected; select.append(option);
            }
            select.value = selected;
        }
    }
    /** loadCategories: Tải danh mục thuốc vào lựa chọn hoặc bộ lọc. */
    async function loadCategories() {
        categoryController?.abort(); categoryController = new AbortController(); const attempt = ++categoryVersion;
        categoriesReady = false; field('MaLoaiThuoc').disabled = true;
        $('products-categories-status').textContent = 'Đang tải danh mục thuốc…'; $('products-categories-retry').hidden = true;
        try {
            const found = new Map(); let index = 1, pages = 1;
            do {
                const data = await getCategories({ search: '', page: index, per_page: 100 }, { signal: categoryController.signal });
                if (!active || attempt !== categoryVersion) return;
                if (!Array.isArray(data.items) || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new ApiError('INVALID_RESPONSE');
                for (const item of data.items) {
                    if (!Number.isSafeInteger(item.MaLoaiThuoc) || typeof item.TenLoaiThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
                    found.set(item.MaLoaiThuoc, item.TenLoaiThuoc);
                }
                pages = data.pages; index++;
            } while (index <= pages);
            categories = found; categoriesReady = true; fillCategories();
            field('MaLoaiThuoc').disabled = busy;
            $('products-categories-status').textContent = found.size ? '' : 'Chưa có danh mục. Vào mục Danh mục thuốc để tạo trước khi thêm thuốc.';
        } catch (error) {
            if (!active || attempt !== categoryVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) {
                $('products-categories-status').textContent = 'Chưa tải được tên danh mục. Vui lòng thử tải lại danh mục.';
                $('products-categories-retry').hidden = false;
            }
        }
    }
    /** loadList: Tải danh sách theo bộ lọc và trang hiện tại. */
    async function loadList() {
        if (!active) return;
        listController?.abort(); listController = new AbortController(); const attempt = ++listVersion;
        state('loading', 'Đang tải hồ sơ thuốc…', 'Dữ liệu đang được lấy từ nhà thuốc.');
        $('products-result-count').textContent = ''; $('products-page-status').textContent = '';
        try {
            const data = await getProducts({ ...filters, page, per_page: perPage }, { signal: listController.signal });
            if (!active || attempt !== listVersion) return;
            if (!Array.isArray(data.items) || !['page', 'pages', 'total', 'per_page'].every(/** Callback: Kiểm tra mọi phần tử đáp ứng điều kiện. */ key => Number.isSafeInteger(data[key]) && data[key] >= 0)) throw new ApiError('INVALID_RESPONSE');
            if (page > Math.max(1, data.pages)) { page = Math.max(1, data.pages); return loadList(); }
            const body = $('products-body'); body.replaceChildren();
            for (const [index, product] of data.items.entries()) {
                if (!Number.isSafeInteger(product.MaThuoc) || typeof product.TenThuoc !== 'string' || typeof product.PhanLoai !== 'boolean') throw new ApiError('INVALID_RESPONSE');
                const row = node('tr'), identity = node('th'); identity.scope = 'row';
                const identityWrap = node('div', undefined, 'product-row-identity');
                const image = node('img'); image.alt = `Ảnh ${product.TenThuoc}`; image.loading = 'lazy'; image.referrerPolicy = 'no-referrer';
                if (validHttps(product.HinhAnh)) image.src = product.HinhAnh;
                image.addEventListener('error', /** Callback: Xử lý sự kiện «error» của phần tử. */ () => { image.hidden = true; });
                const text = node('div'); text.append(node('strong', product.TenThuoc));
                if (product.NgungSuDung) text.append(node('span', 'Đã ngưng sử dụng', 'product-row-meta'));
                identityWrap.append(image, text); identity.append(identityWrap);
                const identifiers = node('td'); identifiers.append(node('span', product.MaDuoc), node('span', `Mã vạch: ${product.MaVach || 'Chưa có'}`, 'product-row-meta'), node('span', `SĐK: ${product.SoDangKy}`, 'product-row-meta'));
                const actions = node('td'), actionWrap = node('div', undefined, 'product-row-actions');
                const availabilityAction = product.NgungSuDung
                    ? ['reactivate', 'Kích hoạt lại', 'circle-play']
                    : ['discontinue', 'Ngưng sử dụng', 'circle-pause'];
                for (const [action, label, icon] of [['view', 'Xem', 'eye'], ['edit', 'Sửa', 'pencil'], ['delete', 'Xóa', 'trash'], availabilityAction]) {
                    const button = node('button', undefined, `categories-action${action === 'delete' ? ' categories-action--delete' : ''}`);
                    button.type = 'button'; button.dataset.productAction = action; button.dataset.productId = product.MaThuoc;
                    button.title = label; button.append(managerIcon(icon));
                    button.setAttribute('aria-label', `${label} thuốc ${product.TenThuoc}`); actionWrap.append(button);
                }
                const classification = node('td'); classification.append(node('strong', prescriptionLabel(product.KeDon)), node('span', classifications(product.PhanLoai), 'product-row-meta'));
                actions.append(actionWrap); row.append(node('td', String((page - 1) * perPage + index + 1)), identity, identifiers, node('td', categoryName(product.MaLoaiThuoc)), classification, actions); body.append(row);
            }
            $('products-result-count').textContent = `${new Intl.NumberFormat('vi-VN').format(data.total)} thuốc${[filters.search, filters.category_id, filters.phan_loai].some(/** Callback: Kiểm tra có phần tử đáp ứng điều kiện. */ value => value !== undefined && value !== '') ? ' theo bộ lọc' : ' trong danh sách'}`;
            $('products-page-status').textContent = data.total ? `Trang ${data.page} / ${data.pages}` : 'Chưa có kết quả';
            $('products-prev').disabled = data.page <= 1; $('products-next').disabled = data.page >= data.pages;
            state(data.items.length ? 'ready' : 'empty', 'Chưa có thuốc phù hợp', 'Thử điều chỉnh bộ lọc hoặc thêm hồ sơ thuốc mới.');
        } catch (error) {
            if (!active || attempt !== listVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) state('error', 'Chưa tải được danh sách thuốc', productErrorMessage(error));
        }
    }
    /** closeDelete: Đóng hộp thoại xác nhận xóa. */
    function closeDelete() {
        deleteVersion++; deleteController?.abort(); deleteReady = false; deleting = false;
        if (dialog.open) dialog.close(); document.body.classList.remove('category-modal-open');
    }
    /** showList: Quay về danh sách và ẩn vùng chi tiết hiện tại. */
    function showList() {
        if (busy) return;
        detailVersion++; detailController?.abort(); mode = 'list'; ready = false; currentProduct = undefined;
        resetSelection(); $('product-form').reset(); clearErrors();
        $('product-workspace').hidden = true; $('products-list').hidden = false; $('product-add').hidden = false;
        loadList(); $('products-list-title').focus();
    }
    /** renderDetails: Dựng các trường chi tiết thuốc trong vùng làm việc. */
    function renderDetails(product) {
        const target = $('product-details'); target.replaceChildren();
        const intro = node('div', undefined, 'product-detail-intro'), image = node('img');
        image.alt = `Ảnh ${product.TenThuoc}`; image.referrerPolicy = 'no-referrer';
        if (validHttps(product.HinhAnh)) image.src = product.HinhAnh;
        image.addEventListener('error', /** Callback: Xử lý sự kiện «error» của phần tử. */ () => { image.hidden = true; });
        const text = node('div'); text.append(node('p', 'HỒ SƠ THUỐC', 'manager-eyebrow'), node('h3', product.TenThuoc), node('p', categoryName(product.MaLoaiThuoc), 'products-note'));
        if (product.NgungSuDung) text.append(node('p', 'Đã ngưng sử dụng — không thể đặt mua hoặc mua lại.', 'products-note'));
        intro.append(image, text); target.append(intro);
        const layout = node('div', undefined, 'product-details-layout');
        for (const group of PRODUCT_GROUPS) {
            const section = node('section', undefined, 'product-form-group'), list = node('dl'); section.append(node('h3', group.title));
            for (const [name, label] of group.fields) {
                const value = name === 'MaLoaiThuoc' ? categoryName(product[name]) : name === 'PhanLoai' ? classifications(product[name]) : name === 'KeDon' ? prescriptionLabel(product[name]) : String(product[name]);
                list.append(node('dt', label), node('dd', value));
            }
            section.append(list); layout.append(section);
        }
        target.append(layout);
    }
    /** openWorkspace: Mở vùng xem, tạo hoặc sửa thuốc với dữ liệu tương ứng. */
    async function openWorkspace(nextMode, id) {
        if (!active || busy) return;
        cancelSearch();
        detailController?.abort(); const attempt = ++detailVersion;
        mode = nextMode; currentId = id; currentProduct = undefined; ready = nextMode === 'create';
        feedback(''); resetSelection(); $('product-form').reset(); clearErrors();
        $('product-upload-status').textContent = ''; $('product-image-error').textContent = '';
        $('products-list').hidden = true; $('product-workspace').hidden = false; $('product-add').hidden = true;
        $('product-workspace-title').textContent = mode === 'create' ? 'Thêm hồ sơ thuốc' : mode === 'edit' ? 'Chỉnh sửa hồ sơ thuốc' : 'Chi tiết thuốc';
        $('product-workspace-description').textContent = mode === 'view' ? 'Thông tin được lấy trực tiếp từ hồ sơ hiện tại.' : 'Hoàn thiện hồ sơ, kiểm tra ảnh trước khi lưu. Không bao gồm đơn vị giá hoặc lô thuốc.';
        $('product-detail-edit').hidden = true; $('product-details').hidden = true;
        $('product-detail-status').textContent = ready ? '' : 'Đang tải thông tin thuốc…'; $('product-detail-retry').hidden = true;
        $('product-form').hidden = !ready; field('NguongTonKho').value = '0'; field('PhanLoai').value = 'false'; field('KeDon').value = ''; field('MaLoaiThuoc').value = '';
        setBusy(false); showImage(''); $('product-workspace-title').focus();
        if (ready) { field('TenThuoc').focus(); return; }
        detailController = new AbortController();
        try {
            const data = await getProduct(id, { signal: detailController.signal });
            if (!active || attempt !== detailVersion) return;
            if (data.product?.MaThuoc !== id || typeof data.product.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
            currentProduct = data.product; ready = true; $('product-detail-status').textContent = '';
            if (mode === 'view') {
                renderDetails(currentProduct); $('product-details').hidden = false; $('product-detail-edit').hidden = false;
            } else {
                fillCategories();
                for (const [name] of PRODUCT_FIELDS) field(name).value = String(currentProduct[name]);
                field('HinhAnh').value = currentProduct.HinhAnh; showImage(currentProduct.HinhAnh);
                $('product-form').hidden = false; setBusy(false);
            }
        } catch (error) {
            if (!active || attempt !== detailVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('product-detail-status').textContent = productErrorMessage(error); $('product-detail-retry').hidden = false; }
        }
    }
    /** openDelete: Mở hộp thoại xác nhận xóa bản ghi được chọn. */
    async function openDelete(id, source, action = 'delete') {
        if (!active || busy || deleting) return;
        productAction = action;
        $('product-delete-title').textContent = `${actionLabel()}?`;
        $('product-delete-close').setAttribute('aria-label', `Đóng xác nhận ${actionLabel().toLowerCase()}`);
        $('product-delete-note').textContent = action === 'discontinue'
            ? 'Thuốc sẽ không còn khả dụng trong giỏ hàng và không thể mua lại từ đơn cũ. Hồ sơ, tồn kho và lịch sử đơn hàng được giữ nguyên.'
            : action === 'reactivate'
            ? 'Thuốc sẽ được phép mua và mua lại nếu đáp ứng điều kiện giá, tồn kho và tư vấn hiện tại. Hồ sơ và lịch sử đơn hàng được giữ nguyên.'
            : 'Không thể xóa thuốc đang có dữ liệu liên quan. Thao tác này không xóa ảnh Cloudinary, lô thuốc hay đơn vị giá.';
        $('product-delete-confirm').classList.toggle('button-danger', action !== 'reactivate');
        $('product-delete-confirm').classList.toggle('button-primary', action === 'reactivate');
        const attempt = ++deleteVersion; deleteController?.abort(); deleteController = new AbortController();
        deleteId = id; opener = source; deleteReady = false;
        $('product-delete-name').textContent = ''; $('product-delete-error').textContent = ''; $('product-delete-status').textContent = 'Đang kiểm tra thông tin thuốc…';
        $('product-delete-confirm').disabled = true; $('product-delete-confirm').textContent = actionLabel();
        $('product-delete-close').disabled = false; $('product-delete-cancel').disabled = false;
        dialog.showModal(); document.body.classList.add('category-modal-open');
        try {
            const data = await getProduct(id, { signal: deleteController.signal });
            if (!active || attempt !== deleteVersion || !dialog.open) return;
            if (data.product?.MaThuoc !== id || typeof data.product.TenThuoc !== 'string') throw new ApiError('INVALID_RESPONSE');
            $('product-delete-name').textContent = data.product.TenThuoc; $('product-delete-status').textContent = `Xác nhận ${actionLabel().toLowerCase()} sau đây:`;
            if (action === 'discontinue' && data.product.NgungSuDung) {
                $('product-delete-status').textContent = 'Thuốc này đã ngưng sử dụng.';
                $('product-delete-cancel').focus(); return;
            }
            if (action === 'reactivate' && !data.product.NgungSuDung) {
                $('product-delete-status').textContent = 'Thuốc này đang được sử dụng.';
                $('product-delete-cancel').focus(); return;
            }
            deleteReady = true; $('product-delete-confirm').disabled = false; $('product-delete-cancel').focus();
        } catch (error) {
            if (!active || attempt !== deleteVersion || error.code === 'REQUEST_ABORTED') return;
            if (!access(error)) { $('product-delete-status').textContent = ''; $('product-delete-error').textContent = productErrorMessage(error); }
        }
    }

    $('product-form').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ async event => {
        event.preventDefault(); if (!active || busy || !ready) return;
        clearErrors();
        const values = { HinhAnh: field('HinhAnh').value.trim() };
        for (const [name, , type] of PRODUCT_FIELDS) values[name] = type === 'boolean' ? (['true', 'false'].includes(field(name).value) ? field(name).value === 'true' : null) : field(name).value;
        const { data, errors } = validateProduct(values);
        if (!categoriesReady) errors.MaLoaiThuoc = 'Chưa tải được danh mục. Nhấn Làm mới danh mục và chọn lại; các trường khác được giữ nguyên.';
        else if (!categories.has(data.MaLoaiThuoc)) errors.MaLoaiThuoc = 'Danh mục không còn tồn tại. Vui lòng chọn danh mục hợp lệ.';
        if (selectedFile) errors.HinhAnh = 'Ảnh mới chưa được upload. Nhấn Upload ảnh hoặc bỏ ảnh đã chọn trước khi lưu.';
        for (const [name, error] of Object.entries(errors)) showFieldError(name, error);
        if (Object.keys(errors).length) { field(Object.keys(errors)[0]).focus(); return; }
        const attempt = detailVersion, action = mode;
        setBusy(true);
        try {
            const result = action === 'create' ? await createProduct(data) : await updateProduct(currentId, data);
            if (!active || attempt !== detailVersion) return;
            if (result.code !== (action === 'create' ? 'PRODUCT_CREATED' : 'PRODUCT_UPDATED') || !Number.isSafeInteger(result.product?.MaThuoc)) throw new ApiError('INVALID_RESPONSE');
            setBusy(false); showList(); feedback(`Đã ${action === 'create' ? 'thêm' : 'cập nhật'} thuốc “${result.product.TenThuoc}”. Danh sách đã được tải lại theo bộ lọc hiện tại.`);
        } catch (error) {
            if (!active || attempt !== detailVersion) return;
            if (!access(error)) {
                $('product-form-error').textContent = productErrorMessage(error) + (field('HinhAnh').value ? ' URL ảnh được giữ lại; không cần upload lại nếu ảnh đã upload thành công.' : '');
                if (error.code === 'CATEGORY_NOT_FOUND') showFieldError('MaLoaiThuoc', productErrorMessage(error));
                $('product-form-error').tabIndex = -1; $('product-form-error').focus();
            }
        } finally { if (attempt === detailVersion) setBusy(false); }
    });
    $('product-image-file').addEventListener('change', /** Callback: Xử lý sự kiện «change» của phần tử. */ () => {
        const file = $('product-image-file').files[0]; resetSelection();
        $('product-image-error').textContent = ''; $('product-upload-status').textContent = '';
        if (!file) return;
        const error = validateImageFile(file);
        if (error) { $('product-image-error').textContent = error; return; }
        selectedFile = file; objectUrl = URL.createObjectURL(file); showImage(objectUrl);
        $('product-upload').disabled = false; $('product-image-cancel').hidden = false;
        $('product-upload-status').textContent = `${file.name} — mới xem trước, chưa upload.`;
    });
    $('product-image-cancel').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { resetSelection(); $('product-upload-status').textContent = 'Đã bỏ ảnh mới chọn. URL ảnh trước đó được giữ nguyên.'; $('product-image-error').textContent = ''; });
    field('HinhAnh').addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => { if (!selectedFile) showImage(field('HinhAnh').value.trim()); field('HinhAnh').removeAttribute('aria-invalid'); $('product-HinhAnh-error').textContent = ''; });
    $('product-upload').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
        if (!active || busy || !selectedFile) return;
        const attempt = detailVersion; setBusy(true); $('product-image-error').textContent = ''; $('product-upload-status').textContent = 'Đang upload ảnh qua máy chủ…';
        try {
            const result = await uploadProductImage(selectedFile);
            if (!active || attempt !== detailVersion) return;
            if (result.code !== 'UPLOAD_SUCCESS' || !validHttps(result.data?.url) || typeof result.data.public_id !== 'string') throw new ApiError('INVALID_RESPONSE');
            field('HinhAnh').value = result.data.url; resetSelection();
            $('product-HinhAnh-error').textContent = ''; field('HinhAnh').removeAttribute('aria-invalid');
            $('product-upload-status').textContent = '';
            notifyManager('Upload thành công. Ảnh đã sẵn sàng; nhấn lưu thuốc để ghi vào hồ sơ.');
        } catch (error) {
            if (!active || attempt !== detailVersion) return;
            if (!access(error)) { $('product-image-error').textContent = productErrorMessage(error); $('product-upload-status').textContent = 'Chưa xác nhận upload thành công. Thông tin thuốc và URL ảnh trước đó vẫn được giữ lại.'; }
        } finally { if (attempt === detailVersion) setBusy(false); }
    });
    $('product-delete-confirm').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
        if (!active || deleting || !deleteReady) return;
        const attempt = deleteVersion; deleting = true;
        for (const id of ['product-delete-confirm', 'product-delete-cancel', 'product-delete-close']) $(id).disabled = true;
        $('product-delete-confirm').textContent = 'Đang xử lý…';
        try {
            const actions = {
                discontinue: [discontinueProduct, 'PRODUCT_DISCONTINUED', 'ngưng sử dụng'],
                reactivate: [reactivateProduct, 'PRODUCT_REACTIVATED', 'kích hoạt lại'],
                delete: [deleteProduct, 'PRODUCT_DELETED', 'xóa']
            };
            const [submit, expectedCode, completedLabel] = actions[productAction];
            const result = await submit(deleteId);
            if (!active || attempt !== deleteVersion) return;
            if (result.code !== expectedCode) throw new ApiError('INVALID_RESPONSE');
            const name = $('product-delete-name').textContent; closeDelete(); feedback(`Đã ${completedLabel} thuốc “${name}”.`); loadList();
        } catch (error) {
            if (!active || attempt !== deleteVersion) return;
            if (!access(error)) {
                $('product-delete-error').textContent = productErrorMessage(error);
                if (['PRODUCT_IN_USE', 'PRODUCT_NOT_FOUND'].includes(error.code)) deleteReady = false;
            }
        } finally {
            if (attempt === deleteVersion) {
                deleting = false; $('product-delete-confirm').disabled = !deleteReady;
                $('product-delete-confirm').textContent = actionLabel(); $('product-delete-cancel').disabled = false; $('product-delete-close').disabled = false;
            }
        }
    });
    for (const id of ['product-delete-cancel', 'product-delete-close']) $(id).addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (!deleting) closeDelete(); });
    dialog.addEventListener('cancel', /** Callback: Xử lý sự kiện «cancel» của phần tử. */ event => { if (deleting) event.preventDefault(); });
    dialog.addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => {
        if (dialog.open) return;
        deleteVersion++; deleteController?.abort(); deleting = false; deleteReady = false; document.body.classList.remove('category-modal-open');
        if (active && opener?.isConnected && opener.getClientRects().length) opener.focus();
        else if (active) $('products-list-title').focus();
    });
    $('products-body').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ event => {
        const button = event.target.closest('[data-product-action]'); if (!button) return;
        const id = Number(button.dataset.productId), action = button.dataset.productAction;
        if (['delete', 'discontinue', 'reactivate'].includes(action)) openDelete(id, button, action); else openWorkspace(action, id);
    });
    $('product-add').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => openWorkspace('create'));
    $('product-detail-edit').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => openWorkspace('edit', currentId));
    $('product-detail-retry').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => openWorkspace(mode, currentId));
    for (const id of ['product-back', 'product-cancel']) $(id).addEventListener('click', showList);
    $('products-filters').addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        event.preventDefault(); const search = $('products-search').value.trim();
        if ([...search].length > 255 || search.includes('\0')) { $('products-filter-error').textContent = 'Từ khóa tối đa 255 ký tự, không chứa NUL.'; $('products-search').focus(); return; }
        $('products-filter-error').textContent = '';
        const [sort_by, sort_order] = $('products-sort').value.split(':');
        filters = { search, category_id: $('products-category').value, phan_loai: $('products-classification').value, sort_by, sort_order }; page = 1; loadList();
    });
    $('products-reset').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { cancelSearch(); $('products-filters').reset(); filters = { sort_by: 'MaThuoc', sort_order: 'desc' }; page = 1; $('products-filter-error').textContent = ''; loadList(); });
    $('products-per-page').addEventListener('change', /** Callback: Xử lý sự kiện «change» của phần tử. */ () => { perPage = Number($('products-per-page').value); page = 1; loadList(); });
    $('products-prev').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (page > 1) { page--; loadList(); } });
    $('products-next').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { page++; loadList(); });
    for (const id of ['products-retry', 'products-reload']) $(id).addEventListener('click', loadList);
    $('products-categories-retry').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => { await loadCategories(); if (active) loadList(); });

    /** deactivate: Dừng tải và cập nhật khi rời màn hình quản lý thuốc. */
    function deactivate() {
        cancelSearch();
        active = false; listVersion++; detailVersion++; categoryVersion++;
        listController?.abort(); detailController?.abort(); categoryController?.abort(); closeDelete();
        resetSelection(); busy = false; ready = false;
    }
    return {
        /** activate: Bật và tải dữ liệu cho màn hình quản lý thuốc. */
        async activate() {
            if (active) return; active = true; mode = 'list'; $('products-list').hidden = false; $('product-workspace').hidden = true;
            setBusy(false);
            await loadCategories(); if (active) loadList();
        },
        deactivate,
        /** clear: Dọn dữ liệu tạm và tác vụ của màn hình quản lý thuốc. */
        clear() {
            deactivate(); currentProduct = undefined; categories = new Map(); categoriesReady = false; page = 1; perPage = 20;
            filters = { sort_by: 'MaThuoc', sort_order: 'desc' }; $('products-filters').reset(); $('products-per-page').value = '20';
            $('product-form').reset(); clearErrors(); setBusy(false); $('products-body').replaceChildren(); $('product-details').replaceChildren();
            showImage(''); fillCategories(); currentId = undefined;
            $('product-delete-name').textContent = ''; $('product-upload-status').textContent = ''; $('product-image-error').textContent = '';
            $('product-detail-status').textContent = ''; $('product-delete-error').textContent = ''; $('products-filter-error').textContent = '';
            $('products-categories-status').textContent = ''; $('products-categories-retry').hidden = true;
            $('products-result-count').textContent = ''; $('products-page-status').textContent = ''; feedback('');
        }
    };
}
