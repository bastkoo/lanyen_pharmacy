/** Hàm hỗ trợ cho tìm kiếm có độ trễ, hỗ trợ bộ gõ tiếng Việt. */
// Share the delay and Vietnamese IME handling across manager search controls.
/** setupLiveSearch: Khởi tạo tìm kiếm trễ 300 ms, chờ kết thúc bộ gõ tiếng Việt và trả hàm hủy lịch. */
export function setupLiveSearch({ input, form, onSearch = /** onSearch: Gửi biểu mẫu để thực hiện tìm kiếm. */ () => form.requestSubmit(), isActive, filters = [] }) {
    let timer, composing = false;
    /** cancel: Hủy bộ hẹn giờ tìm kiếm đang chờ. */
    const cancel = () => { clearTimeout(timer); timer = undefined; };
    /** run: Tìm ngay khi bộ gõ kết thúc và màn hình còn hoạt động. */
    const run = () => { cancel(); if (!composing && isActive()) onSearch(); };
    /** schedule: Đợi 300 ms sau nhập liệu; bỏ qua khi bộ gõ đang ghép ký tự. */
    const schedule = event => {
        cancel();
        if (composing || event.isComposing || !isActive()) return;
        timer = setTimeout(run, 300);
    };
    input.addEventListener('input', schedule);
    input.addEventListener('compositionstart', /** Callback: Xử lý sự kiện «compositionstart» của phần tử. */ () => { composing = true; cancel(); });
    input.addEventListener('compositionend', /** Callback: Xử lý sự kiện «compositionend» của phần tử. */ event => { composing = false; schedule(event); });
    form?.addEventListener('submit', /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        cancel();
        if (composing) { event.preventDefault(); event.stopImmediatePropagation(); }
    }, true);
    form?.addEventListener('reset', cancel);
    for (const filter of filters) filter.addEventListener('change', run);
    return /** Callback: Thực hiện bước xử lý được truyền cho thành phần hiện tại. */ () => { cancel(); composing = false; };
}
