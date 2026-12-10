/** Thành phần dùng lại cho khuyến mãi công khai. */
import { getPublicPromotions, getPromotionProducts } from '../api/public-catalog.js';
import { productCard } from './public-catalog.js';
import { promotionCountdown } from '../utils/public-sale-format.js';

/** node: Tạo phần tử DOM với nội dung và lớp CSS được chỉ định. */
const node = (tag, text, className) => {
    const element = document.createElement(tag);
    if (text !== undefined) element.textContent = text;
    if (className) element.className = className;
    return element;
};
/** dateLabel: Định dạng ngày bắt đầu hoặc kết thúc chương trình. */
const dateLabel = value => value.split('-').reverse().join('/');
/** programState: Xác định trạng thái giao diện của chương trình khuyến mãi. */
const programState = program => program.TrangThai === 'ACTIVE' ? 'Đang diễn ra' : 'Sắp diễn ra';
/** positiveId: Kiểm tra và chuẩn hóa mã định danh nguyên dương. */
const positiveId = value => Number.isSafeInteger(value) && value > 0;
/** errorText: Chuyển lỗi thao tác sang thông báo cho người dùng. */
const errorText = error => error.code === 'CONNECTION_FAILED'
    ? 'Chưa kết nối được nhà thuốc. Vui lòng thử lại.'
    : error.code === 'PROMOTION_NOT_FOUND' ? 'Chương trình đã kết thúc hoặc không còn tồn tại. Hãy tải lại danh sách chương trình.'
    : 'Chưa tải được khuyến mãi. Vui lòng thử lại sau.';

/** setupPublicSale: Khởi tạo chọn chương trình, danh sách thuốc ưu đãi và đếm ngược thời gian. */
export function setupPublicSale() {
    /** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
    const $ = id => document.getElementById(id);
    if (!$('public-sale')) return;
    let programs = [], selectedId, page = 1, pages = 0, listController, productsController;
    /** columns: Tính số cột phù hợp với kích thước vùng hiển thị. */
    const columns = () => window.matchMedia('(max-width: 600px)').matches ? 2
        : window.matchMedia('(max-width: 900px)').matches ? 3
        : window.matchMedia('(max-width: 1100px)').matches ? 4 : 5;
    let pageSize = columns();
    let listVersion = 0, productsVersion = 0;
    const countdownStates = new Map();
    /** updateCountdowns: Cập nhật đếm ngược của các chương trình đang hiển thị. */
    function updateCountdowns() {
        let changed = false;
        for (const program of programs) {
            const countdown = promotionCountdown(program);
            if (!countdown) continue;
            const previous = countdownStates.get(program.MaChuongTrinh);
            if (previous && previous !== countdown.state) changed = true;
            countdownStates.set(program.MaChuongTrinh, countdown.state);
            if (program.MaChuongTrinh === selectedId) {
                const clock = $('sale-countdown');
                clock.replaceChildren(node('span', countdown.label));
                const labels = ['Ngày', 'Giờ', 'Phút', 'Giây'];
                clock.setAttribute('aria-label', `${countdown.label}, ${countdown.parts.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ (value, index) => `${value} ${labels[index]}`).join(', ')}`);
                if (countdown.state !== 'ENDED') {
                    const digits = node('span', undefined, 'sale-countdown-digits'); digits.setAttribute('aria-hidden', 'true');
                    countdown.parts.forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ (value, index) => {
                        if (index) digits.append(node('span', ':', 'sale-countdown-separator'));
                        const unit = node('span', undefined, 'sale-countdown-unit');
                        unit.append(node('strong', value), node('span', labels[index], 'sale-countdown-caption')); digits.append(unit);
                    });
                    clock.append(digits);
                }
            }
        }
        if (changed && !document.hidden) {
            // Remove stale purchase controls before refreshing across a start/end boundary.
            $('sale-products-grid').replaceChildren();
            loadPrograms();
        }
    }
    /** buttons: Cập nhật nút điều hướng khu vực khuyến mãi. */
    function buttons() {
        for (const button of $('sale-programs').querySelectorAll('button')) button.setAttribute('aria-pressed', String(Number(button.dataset.programId) === selectedId));
    }
    /** selectProgram: Chọn chương trình và tải thuốc thuộc chương trình. */
    function selectProgram(program) {
        selectedId = program.MaChuongTrinh; page = 1; buttons(); loadProducts();
    }
    /** loadPrograms: Tải các chương trình khuyến mãi công khai. */
    async function loadPrograms() {
        listController?.abort(); listController = new AbortController(); const attempt = ++listVersion;
        productsVersion++; productsController?.abort();
        $('sale-products').hidden = true; $('sale-programs').hidden = true;
        $('public-sale').setAttribute('aria-busy', 'true');
        $('sale-program-state').textContent = 'Đang tải chương trình khuyến mãi…'; $('sale-program-retry').hidden = true;
        try {
            const records = []; let index = 1, last = 1;
            do {
                const data = await getPublicPromotions({ page: index, per_page: 100 }, { signal: listController.signal });
                if (data.code !== 'PROMOTIONS_LISTED' || !Array.isArray(data.items) || data.page !== index || !Number.isSafeInteger(data.pages) || data.pages < 0) throw new Error('INVALID_RESPONSE');
                records.push(...data.items); last = data.pages; index++;
            } while (index <= last);
            if (attempt !== listVersion) return;
            if (!records.every(/** Callback: Kiểm tra mọi phần tử đáp ứng điều kiện. */ program => positiveId(program.MaChuongTrinh) && typeof program.TenChuongTrinh === 'string' &&
                ['ACTIVE', 'UPCOMING'].includes(program.TrangThai) && /^\d{4}-\d{2}-\d{2}$/.test(program.NgayBatDau) && /^\d{4}-\d{2}-\d{2}$/.test(program.NgayKetThuc))) throw new Error('INVALID_RESPONSE');
            programs = records;
            const focused = document.activeElement?.dataset.programId;
            $('sale-programs').replaceChildren();
            for (const program of programs) {
                const li = node('li'), button = node('button', undefined, 'sale-program'); button.type = 'button';
                button.dataset.programId = program.MaChuongTrinh; button.setAttribute('aria-controls', 'sale-products');
                button.dataset.state = program.TrangThai;
                button.setAttribute('aria-label', `${program.TenChuongTrinh}, ${dateLabel(program.NgayBatDau)} đến ${dateLabel(program.NgayKetThuc)}, ${programState(program)}`);
                button.append(node('strong', program.TenChuongTrinh), node('span', `${dateLabel(program.NgayBatDau)} – ${dateLabel(program.NgayKetThuc)}`), node('span', programState(program), 'sale-program-state'));
                button.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => selectProgram(program)); li.append(button); $('sale-programs').append(li);
            }
            $('sale-programs').hidden = !programs.length;
            $('sale-program-state').textContent = programs.length ? '' : 'Chưa có chương trình khuyến mãi đang diễn ra hoặc sắp tới. Bạn có thể khám phá các danh mục bên dưới.';
            if (programs.length) {
                const program = programs.find(/** Callback: Tìm phần tử đầu tiên khớp điều kiện. */ program => program.MaChuongTrinh === selectedId) || programs[0];
                selectedId = program.MaChuongTrinh; buttons(); loadProducts();
                updateCountdowns();
            } else {
                productsVersion++; productsController?.abort(); $('sale-products').hidden = true;
            }
            if (focused) $('sale-programs').querySelector(`[data-program-id="${focused}"]`)?.focus();
        } catch (error) {
            if (attempt !== listVersion || error.code === 'REQUEST_ABORTED') return;
            $('sale-program-state').textContent = errorText(error); $('sale-program-retry').hidden = false;
        } finally { if (attempt === listVersion) $('public-sale').setAttribute('aria-busy', 'false'); }
    }
    /** loadProducts: Tải thuốc theo tìm kiếm, bộ lọc và trang hiện tại. */
    async function loadProducts() {
        const focusedArrow = [$('sale-products-prev'), $('sale-products-next')].includes(document.activeElement) ? document.activeElement : null;
        productsController?.abort(); productsController = new AbortController(); const attempt = ++productsVersion;
        const program = programs.find(/** Callback: Tìm phần tử đầu tiên khớp điều kiện. */ program => program.MaChuongTrinh === selectedId);
        if (!program) return;
        $('sale-products').hidden = false; $('sale-products').setAttribute('aria-busy', 'true');
        $('sale-program-title').textContent = program.TenChuongTrinh;
        $('sale-program-dates').textContent = `${dateLabel(program.NgayBatDau)} – ${dateLabel(program.NgayKetThuc)}`;
        updateCountdowns();
        $('sale-products-state').textContent = 'Đang tải sản phẩm ưu đãi…'; $('sale-products-retry').hidden = true;
        $('sale-products-grid').hidden = true; $('sale-products-grid').replaceChildren(); $('sale-pagination').hidden = true;
        try {
            const data = await getPromotionProducts(selectedId, { page, per_page: pageSize }, { signal: productsController.signal });
            if (attempt !== productsVersion) return;
            if (data.code !== 'PROMOTION_PRODUCTS_LISTED' || !Array.isArray(data.items) || data.promotion?.MaChuongTrinh !== selectedId ||
                !Number.isSafeInteger(data.pages) || data.pages < 0 || data.page !== page) throw new Error('INVALID_RESPONSE');
            if (page > Math.max(1, data.pages)) { page = Math.max(1, data.pages); return loadProducts(); }
            pages = data.pages;
            $('sale-products-state').textContent = data.items.length ? '' : 'Chưa có sản phẩm được công bố trong chương trình này.';
            $('sale-products-grid').replaceChildren(...data.items.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ product => productCard(product)));
            $('sale-products-grid').hidden = !data.items.length; $('sale-pagination').hidden = pages <= 1;
            $('sale-carousel').classList.toggle('has-controls', pages > 1 && data.items.length > 0);
            $('sale-products-page').textContent = `Trang ${page} / ${pages}`;
            $('sale-products-prev').disabled = page <= 1; $('sale-products-next').disabled = page >= pages;
        } catch (error) {
            if (attempt !== productsVersion || error.code === 'REQUEST_ABORTED') return;
            $('sale-products-state').textContent = errorText(error); $('sale-products-retry').hidden = false;
        } finally {
            if (attempt === productsVersion) {
                $('sale-products').setAttribute('aria-busy', 'false');
                if (focusedArrow && document.activeElement === document.body) {
                    const target = $('sale-pagination').hidden ? $('sale-products-retry')
                        : focusedArrow.disabled ? (focusedArrow === $('sale-products-next') ? $('sale-products-prev') : $('sale-products-next')) : focusedArrow;
                    if (!target.hidden && !target.disabled) target.focus({ preventScroll: true });
                }
            }
        }
    }
    $('sale-program-retry').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => loadPrograms());
    $('sale-products-retry').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => loadProducts());
    $('sale-products-prev').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (page > 1) { page--; loadProducts(); } });
    $('sale-products-next').addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => { if (page < pages) { page++; loadProducts(); } });
    window.addEventListener('resize', /** Callback: Xử lý sự kiện «resize» của phần tử. */ () => {
        const size = columns();
        if (size === pageSize) return;
        page = Math.floor((page - 1) * pageSize / size) + 1; pageSize = size;
        if (selectedId) loadProducts();
    });
    window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => { listVersion++; productsVersion++; listController?.abort(); productsController?.abort(); });
    window.addEventListener('pageshow', /** Callback: Xử lý sự kiện «pageshow» của phần tử. */ event => { if (event.persisted) { pageSize = columns(); loadPrograms(); } });
    document.addEventListener('visibilitychange', /** Callback: Xử lý sự kiện «visibilitychange» của phần tử. */ () => { if (!document.hidden) loadPrograms(); });
    let day = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Ho_Chi_Minh' }).format(new Date());
    let clock;
    /** watchDate: Theo dõi mốc đổi ngày để làm mới trạng thái khuyến mãi. */
    const watchDate = () => {
        clearInterval(clock);
        clock = setInterval(/** Callback: Thực hiện tác vụ theo chu kỳ. */ () => {
            const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Ho_Chi_Minh' }).format(new Date());
            if (today !== day && !document.hidden) { day = today; loadPrograms(); }
            else updateCountdowns();
        }, 1000);
    };
    watchDate();
    window.addEventListener('pagehide', /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => clearInterval(clock));
    window.addEventListener('pageshow', /** Callback: Xử lý sự kiện «pageshow» của phần tử. */ event => { if (event.persisted) watchDate(); });
    loadPrograms();
}
