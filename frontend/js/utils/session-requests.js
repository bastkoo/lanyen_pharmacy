/** Hàm hỗ trợ cho tuần tự hóa yêu cầu dùng cookie phiên. */
// Cookie sessions must not be changed by overlapping cart/auth responses.
// Web Locks also coordinate tabs of the same storefront origin where supported.
let pending = Promise.resolve();
/** withSessionRequest: Xếp hàng yêu cầu dùng cookie; phối hợp giữa tab bằng Web Locks khi có hỗ trợ. */
export function withSessionRequest(work) {
    const task = pending.then(/** Callback: Xử lý kết quả tác vụ bất đồng bộ. */ () => typeof navigator !== 'undefined' && navigator.locks
        ? navigator.locks.request('lanyen-session', /** Callback: Cung cấp bước xử lý cho request trong luồng hiện tại. */ async () => work()) : work());
    pending = task.catch(/** Callback: Callback rỗng: không thực hiện thêm thao tác ở nhánh này. */ () => {});
    return task;
}
