/** Thành phần dùng lại cho hộp thoại dùng chung của nhân viên. */
// Native dialogs provide keyboard containment; restore focus after dismissal.
/** setupEmployeeDialog: Liên kết hộp thoại native, kiểm soát đóng, giữ focus và trả focus về nơi mở. */
export function setupEmployeeDialog(dialog, { closeButton, canClose = /** canClose: Kiểm tra hộp thoại có được đóng ở trạng thái hiện tại. */ () => true, onClose = /** onClose: Dọn trạng thái khi hộp thoại đóng. */ () => {}, fallback } = {}) {
    let opener;
    /** close: Đóng vùng nội dung hoặc hộp thoại theo điều kiện hiện tại. */
    const close = (force = false) => { if (!force && !canClose()) return; if (dialog.open) dialog.close(); dialog.hidden = true; };
    closeButton?.addEventListener('click', /** Callback: Xử lý sự kiện «click» của phần tử. */ () => close());
    dialog.addEventListener('cancel', /** Callback: Xử lý sự kiện «cancel» của phần tử. */ event => { if (!canClose()) event.preventDefault(); });
    dialog.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => {
        if (event.key !== 'Tab' || event.defaultPrevented) return;
        const controls = [...dialog.querySelectorAll('button:not(:disabled),input:not(:disabled),select:not(:disabled),textarea:not(:disabled),a[href],[tabindex]')]
            .filter(/** Callback: Giữ các phần tử đáp ứng điều kiện. */ control => control.tabIndex >= 0 && control.getClientRects().length > 0);
        const first = controls[0], last = controls.at(-1);
        if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
        else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    });
    dialog.addEventListener('close', /** Callback: Xử lý sự kiện «close» của phần tử. */ () => {
        if (dialog.open) return;
        dialog.hidden = true; onClose();
        if (!document.querySelector('dialog[open]')) {
            const target = opener?.isConnected && opener.getClientRects().length ? opener : fallback;
            target?.focus();
        }
    });
    return {
        /** open: Mở vùng nội dung hoặc hộp thoại với dữ liệu cần thiết. */
        open(focusTarget) {
            if (!dialog.open) { opener = document.activeElement; dialog.hidden = false; dialog.showModal(); }
            focusTarget?.focus();
        },
        close
    };
}
