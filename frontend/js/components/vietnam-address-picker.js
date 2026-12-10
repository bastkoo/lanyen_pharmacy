/** Thành phần dùng lại cho bộ chọn tỉnh thành và phường xã. */
import { getProvinces, getWards } from '../api/vietnam-addresses.js';

/** normalize: Chuẩn hóa chuỗi phục vụ tìm kiếm hoặc so sánh. */
const normalize = value => value.trim().toLocaleLowerCase('vi-VN').replace(/^(tỉnh|thành phố|tp\.?|phường|xã)\s+/u, '');
/** match: Tìm mục khớp với giá trị địa chỉ được cung cấp. */
function match(items, name) {
    if (!name) return undefined;
    const exact = items.find(/** Callback: Tìm phần tử đầu tiên khớp điều kiện. */ item => item.name === name);
    const similar = items.filter(/** Callback: Giữ các phần tử đáp ứng điều kiện. */ item => normalize(item.name) === normalize(name));
    return exact || (similar.length === 1 ? similar[0] : undefined);
}
/** setupVietnamAddressPicker: Khởi tạo bộ chọn tỉnh thành, phường xã và khôi phục địa chỉ đã lưu. */
export function setupVietnamAddressPicker({ province, ward, status, retry, changed }) {
    let controller, version = 0, loading = false, disabled = false, available = false, saved, retryWork;
    /** reset: Đưa lựa chọn và thành phần về trạng thái ban đầu. */
    const reset = (element, label) => element.replaceChildren(new Option(label, ''));
    /** legacy: Khôi phục địa chỉ đã lưu theo định dạng cũ. */
    const legacy = (element, name) => { if (name) { const option = new Option(name, `saved:${name}`); option.selected = true; element.append(option); } };
    /** sync: Đồng bộ điều khiển với lựa chọn và trạng thái hiện tại. */
    function sync() {
        province.disabled = disabled || loading || province.options.length < 2;
        ward.disabled = disabled || loading || ward.options.length < 2;
        changed();
    }
    /** begin: Bắt đầu lượt xử lý mới, vô hiệu kết quả của lượt trước. */
    function begin() { controller?.abort(); controller = new AbortController(); loading = true; retry.hidden = true; sync(); return ++version; }
    /** finish: Kết thúc lượt xử lý và đồng bộ điều khiển. */
    function finish(attempt) { if (attempt === version) { loading = false; sync(); } }
    /** wards: Tải phường xã của tỉnh thành đang chọn. */
    async function wards(code, oldName) {
        const attempt = begin(); reset(ward, 'Chọn phường / xã'); status.textContent = 'Đang tải phường / xã…';
        retryWork = /** Callback: Thực hiện bước xử lý được truyền cho thành phần hiện tại. */ () => wards(code, oldName);
        try {
            const items = await getWards(code, { signal: controller.signal });
            if (attempt !== version) return;
            for (const item of items) ward.append(new Option(item.name, String(item.code)));
            const selected = match(items, oldName);
            if (selected) ward.value = String(selected.code); else legacy(ward, oldName);
            status.textContent = oldName && !selected ? 'Đang giữ phường/xã đã lưu. Bạn có thể chọn lại theo danh sách hiện tại.' : items.length ? '' : 'Chưa có phường/xã cho tỉnh/thành phố này.';
            available = Boolean(items.length || oldName);
        } catch (error) {
            if (attempt !== version || error.code === 'REQUEST_ABORTED') return;
            legacy(ward, oldName); available = Boolean(oldName);
            status.textContent = 'Chưa tải được phường/xã. Vui lòng thử lại.'; retry.hidden = false;
        } finally { finish(attempt); }
    }
    /** open: Mở vùng nội dung hoặc hộp thoại với dữ liệu cần thiết. */
    async function open(row) {
        saved = row; available = false;
        reset(province, 'Chọn tỉnh / thành phố'); reset(ward, 'Chọn phường / xã');
        const attempt = begin(); status.textContent = 'Đang tải tỉnh / thành phố…'; retryWork = /** Callback: Thực hiện bước xử lý được truyền cho thành phần hiện tại. */ () => open(saved);
        try {
            const items = await getProvinces({ signal: controller.signal });
            if (attempt !== version) return;
            for (const item of items) province.append(new Option(item.name, String(item.code)));
            const selected = match(items, row?.TinhThanh);
            available = true;
            if (selected) { province.value = String(selected.code); await wards(selected.code, row?.PhuongXa); return; }
            legacy(province, row?.TinhThanh); legacy(ward, row?.PhuongXa);
            status.textContent = row ? 'Đang giữ địa chỉ đã lưu. Chọn lại tỉnh/thành và phường/xã nếu cần cập nhật.' : '';
        } catch (error) {
            if (attempt !== version || error.code === 'REQUEST_ABORTED') return;
            legacy(province, row?.TinhThanh); legacy(ward, row?.PhuongXa); available = Boolean(row);
            status.textContent = 'Chưa tải được tỉnh/thành phố. Vui lòng thử lại.'; retry.hidden = false;
        } finally { finish(attempt); }
    }
    province.addEventListener('change', /** Callback: Xử lý sự kiện «change» của phần tử. */ () => {
        saved = null; reset(ward, 'Chọn phường / xã');
        const code = Number(province.value);
        if (Number.isSafeInteger(code) && code > 0) wards(code);
        else { controller?.abort(); version++; loading = false; status.textContent = ''; sync(); }
    });
    retry.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => retryWork?.());
    reset(province, 'Chọn tỉnh / thành phố'); reset(ward, 'Chọn phường / xã');
    return {
        open,
        /** close: Đóng vùng nội dung hoặc hộp thoại theo điều kiện hiện tại. */
        close() { controller?.abort(); version++; loading = false; saved = null; },
        /** setDisabled: Bật hoặc khóa điều khiển chọn địa chỉ. */
        setDisabled(value) { disabled = value; sync(); },
        /** canSubmit: Kiểm tra địa chỉ đủ điều kiện gửi biểu mẫu. */
        canSubmit: () => !loading && available,
        /** values: Lấy các giá trị địa chỉ đang chọn. */
        values: () => ({ TinhThanh: province.value ? province.selectedOptions[0].textContent : '', PhuongXa: ward.value ? ward.selectedOptions[0].textContent : '' })
    };
}
