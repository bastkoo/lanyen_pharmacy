/** Thành phần dùng lại cho hộp thoại đăng nhập OTP. */
import { requestOtp, verifyOtp, registerProfile, getSession } from "../api/auth.js";
import { normalizePhone, validOtp, validName } from "../utils/auth-validation.js";

const messages = {
    CONNECTION_FAILED: 'Không thể kết nối máy chủ. Kiểm tra kết nối rồi thử lại.',
    ACCOUNT_LOCKED: 'Tài khoản đã bị khóa. Bạn không thể đăng nhập bằng số này.',
    CSRF_FAILED: 'Phiên bảo mật đã thay đổi. Vui lòng thử lại.',
    AUTH_UNAVAILABLE: 'Dịch vụ xác thực chưa sẵn sàng. Vui lòng thử lại sau.',
    DATABASE_UNAVAILABLE: 'Chưa thể truy cập tài khoản. Vui lòng xác thực lại sau.',
    UNIT_NOT_FOUND: 'Một đơn vị trong giỏ khách không còn tồn tại. Đóng hộp thoại, xóa sản phẩm không khả dụng trong giỏ rồi đăng nhập lại. Giỏ khách vẫn được giữ.',
    UNIT_UNAVAILABLE: 'Một đơn vị trong giỏ khách chưa có giá hợp lệ. Xóa sản phẩm đó trong giỏ rồi đăng nhập lại. Giỏ khách vẫn được giữ.',
    CART_QUANTITY_LIMIT: 'Tổng số lượng khi gộp giỏ vượt giới hạn lưu trữ. Xóa bớt sản phẩm trong giỏ khách rồi đăng nhập lại.',
    FORBIDDEN: 'Tài khoản chưa được phép truy cập.',
    INVALID_PHONE: 'Nhập số di động Việt Nam hợp lệ.',
    OTP_INVALID: 'Mã OTP chưa đúng. Vui lòng nhập lại.',
    OTP_EXPIRED: 'Mã đã hết hạn hoặc đã dùng. Hãy gửi mã mới.',
    OTP_ATTEMPTS_EXCEEDED: 'Đã nhập sai quá nhiều lần. Hãy gửi mã mới.',
    VERIFICATION_EXPIRED: 'Xác minh đã hết hạn. Vui lòng bắt đầu lại.',
    RATE_LIMITED: 'Có quá nhiều yêu cầu. Vui lòng chờ rồi thử lại.',
    INVALID_REQUEST: 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.'
};
/** authMessage: Chuyển mã lỗi đăng nhập sang thông báo tiếng Việt. */
export function authMessage(error) { return messages[error.code] || "Chưa thể hoàn tất xác thực. Vui lòng thử lại."; }

/** setupAuthDialog: Liên kết các bước số điện thoại, OTP, hồ sơ và thời gian gửi lại mã. */
export function setupAuthDialog(onAuthenticated, { notice = /** notice: Thông báo kết quả xác thực qua hàm do bên gọi cung cấp. */ () => {} } = {}) {
    /** $: Tra phần tử DOM theo mã để các hàm trong module tái sử dụng. */
    const $ = id => document.getElementById(id);
    const dialog = $("auth-dialog");
    const closeButton = $("close-auth");
    const background = document.querySelectorAll("body > header, body > main, body > footer, body > .skip-link, body > [data-auth-background]");
    let step = "phone", phone = "", busy = false, generation = 0, resendAt = 0;
    let opener;
    const forms = { phone: $("phone-form"), otp: $("otp-form"), profile: $("profile-form") };
    const inputs = { phone: $("phone"), otp: $("otp"), profile: $("full-name") };
    const otpDigits = [inputs.otp, ...Array.from({ length: 5 }, /** Callback: Cung cấp bước xử lý cho from trong luồng hiện tại. */ (_, index) => $(`otp-${index + 2}`))];
    /** otpValue: Ghép các ô OTP thành chuỗi mã xác minh. */
    const otpValue = () => otpDigits.map(/** Callback: Chuyển từng phần tử thành dữ liệu dùng cho bước xử lý tiếp theo. */ input => input.value).join('');
    /** resetOtp: Xóa nội dung các ô OTP để nhập lại. */
    function resetOtp() { for (const input of otpDigits) input.value = ''; }
    /** fillOtp: Phân phối chuỗi OTP vào các ô nhập tương ứng. */
    function fillOtp(index, value) {
        const digits = value.replace(/\D/g, '').slice(0, 6 - index);
        if (!digits) { otpDigits[index].value = ''; return; }
        for (let offset = 0; offset < digits.length; offset++) otpDigits[index + offset].value = digits[offset];
        otpDigits[Math.min(index + digits.length, 5)].focus();
    }
    for (const [index, input] of otpDigits.entries()) {
        input.addEventListener('focus', /** Callback: Xử lý sự kiện «focus» của phần tử. */ () => input.select());
        input.addEventListener('input', /** Callback: Xử lý sự kiện «input» của phần tử. */ () => {
            inputs.otp.removeAttribute('aria-invalid'); $('otp-error').textContent = '';
            fillOtp(index, input.value);
        });
        input.addEventListener('paste', /** Callback: Xử lý sự kiện «paste» của phần tử. */ event => {
            event.preventDefault();
            inputs.otp.removeAttribute('aria-invalid'); $('otp-error').textContent = '';
            fillOtp(index, event.clipboardData.getData('text'));
        });
        input.addEventListener('keydown', /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => {
            if (event.key === 'Backspace' && !input.value && index > 0) {
                event.preventDefault(); otpDigits[index - 1].focus();
            } else if (event.key === 'ArrowLeft' && index > 0) {
                event.preventDefault(); otpDigits[index - 1].focus();
            } else if (event.key === 'ArrowRight' && index < 5) {
                event.preventDefault(); otpDigits[index + 1].focus();
            }
        });
    }

    /** status: Cập nhật thông báo và trạng thái của thành phần. */
    function status(message = "", error = false) {
        $("auth-status").textContent = message;
        $("auth-status").dataset.error = String(error);
        if (error && message) notice(message, 'error');
    }
    /** fieldError: Hiển thị lỗi tại trường nhập tương ứng. */
    function fieldError(field, errorId, message) {
        field.setAttribute("aria-invalid", "true");
        $(errorId).textContent = message;
        notice(message, 'error');
        field.focus();
    }
    /** showStep: Chuyển giao diện sang bước đang thực hiện. */
    function showStep(next) {
        step = next;
        for (const [name, form] of Object.entries(forms)) form.hidden = name !== next;
        const labels = { phone: ["", "Vui lòng nhập số điện thoại để đăng nhập."],
            otp: ["", `Nhập mã xác thực cho ${phone}.`],
            profile: ["Hoàn tất hồ sơ", "Lần đầu gặp bạn. Hãy cho Lan Yến biết tên của bạn."] };
        $("auth-progress").textContent = labels[next][0];
        $("auth-progress").hidden = next !== 'profile';
        $("auth-description").textContent = labels[next][1];
        inputs[next].focus();
    }
    /** setBusy: Khóa hoặc mở điều khiển khi đang xử lý tác vụ. */
    function setBusy(value) {
        busy = value;
        dialog.setAttribute("aria-busy", String(value));
        dialog.querySelectorAll("form button, form input").forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ control => { control.disabled = value; });
        updateResend();
    }
    /** updateResend: Cập nhật thời gian chờ và nút gửi lại OTP. */
    function updateResend() {
        const seconds = Math.max(0, Math.ceil((resendAt - Date.now()) / 1000));
        $("resend-otp").disabled = busy || seconds > 0;
        $("resend-otp").textContent = seconds > 0 ? `Gửi lại sau ${seconds}s` : "Gửi lại mã";
    }
    const timer = setInterval(updateResend, 1000);
    window.addEventListener("pagehide", /** Callback: Xử lý sự kiện «pagehide» của phần tử. */ () => clearInterval(timer), { once: true });

    /** run: Thực hiện tác vụ khi các điều kiện hiện tại cho phép. */
    async function run(task, loading, sendingOtp = false) {
        if (busy) return;
        const attempt = generation;
        setBusy(true);
        status(loading);
        try { await task(/** Callback: Cung cấp bước xử lý cho task trong luồng hiện tại. */ () => attempt === generation && dialog.open); }
        catch (error) {
            if (attempt !== generation) return;
            status(sendingOtp && error.code === 'AUTH_UNAVAILABLE'
                ? 'Hiện tại không thể gửi mã OTP. Vui lòng thử lại sau ít phút.'
                : authMessage(error), true);
            if (error.code === "CSRF_FAILED") {
                try { await getSession(); } catch (sessionError) {
                    if (sessionError.code !== "UNAUTHENTICATED") status(authMessage(sessionError), true);
                }
            }
            if (["VERIFICATION_EXPIRED", "DATABASE_UNAVAILABLE", "UNIT_NOT_FOUND", "UNIT_UNAVAILABLE", "CART_QUANTITY_LIMIT"].includes(error.code)) {
                showStep("phone");
            }
            if (step === "otp" && error.code === "OTP_INVALID") {
                fieldError(inputs.otp, "otp-error", authMessage(error));
            }
        } finally {
            if (attempt === generation) {
                setBusy(false); closeButton.disabled = false;
                if (dialog.open) inputs[step].focus();
            }
        }
    }

    /** acceptResult: Tiếp nhận kết quả xác thực và chọn bước đăng nhập tiếp theo. */
    function acceptResult(result) {
        if (result.code === 'PROFILE_REQUIRED') {
            showStep('profile');
            status('Số điện thoại đã xác thực. Vui lòng bổ sung họ tên trong 5 phút.');
            notice('Xác thực số điện thoại thành công. Vui lòng bổ sung họ tên.');
        } else if (result.code === 'AUTHENTICATED') {
            const destination = result.user?.VaiTro === 1 ? '../../pages/employee/index.html#orders' :
                result.user?.VaiTro === 2 ? '../../pages/manager/index.html#overview' : null;
            if (destination) {
                dialog.close();
                window.location.assign(new URL(destination, import.meta.url).href);
                return;
            }
            onAuthenticated(result.user);
            dialog.close();
        } else throw new Error('Unexpected authentication response');
    }
    forms.phone.addEventListener("submit", /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        event.preventDefault();
        try { phone = normalizePhone(inputs.phone.value); }
        catch (error) { fieldError(inputs.phone, "phone-error", error.message); return; }
        run(/** Callback: Cung cấp bước xử lý cho run trong luồng hiện tại. */ async alive => {
            const result = await requestOtp(phone);
            if (!alive()) return;
            resendAt = Date.now() + result.retry_after * 1000;
            showStep("otp");
            status("Mã OTP đã được tạo. Mã có hiệu lực trong 5 phút.");
            notice('Mã OTP đã được tạo. Mã có hiệu lực trong 5 phút.');
        }, "Đang xác minh và gửi mã OTP…", true);
    });
    forms.otp.addEventListener("submit", /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        event.preventDefault();
        if (!validOtp(otpValue())) {
            fieldError(inputs.otp, "otp-error", "Vui lòng nhập đủ 6 chữ số OTP."); return;
        }
        run(/** Callback: Cung cấp bước xử lý cho run trong luồng hiện tại. */ async alive => {
            closeButton.disabled = true;
            const result = await verifyOtp(phone, otpValue());
            if (alive()) acceptResult(result);
        }, "Đang kiểm tra mã OTP…");
    });
    forms.profile.addEventListener("submit", /** Callback: Xử lý sự kiện «submit» của phần tử. */ event => {
        event.preventDefault();
        if (!validName(inputs.profile.value)) {
            fieldError(inputs.profile, "name-error", "Nhập họ tên từ 1 đến 255 ký tự, không chứa ký tự điều khiển."); return;
        }
        run(/** Callback: Cung cấp bước xử lý cho run trong luồng hiện tại. */ async alive => {
            closeButton.disabled = true;
            const result = await registerProfile(inputs.profile.value.trim());
            if (alive()) acceptResult(result);
        }, "Đang hoàn tất hồ sơ…");
    });
    $("resend-otp").addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ () => {
        if (Date.now() < resendAt) return;
        run(/** Callback: Cung cấp bước xử lý cho run trong luồng hiện tại. */ async alive => {
            const result = await requestOtp(phone);
            if (!alive()) return;
            resetOtp();
            resendAt = Date.now() + result.retry_after * 1000;
            status("Mã OTP đã được tạo. Mã có hiệu lực trong 5 phút.");
            notice('Mã OTP đã được tạo. Mã có hiệu lực trong 5 phút.');
        }, "Đang gửi lại mã OTP…", true);
    });
    $("change-phone").addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ async () => {
        resetOtp(); status(); showStep("phone");
    });
    for (const [name, input] of Object.entries(inputs)) {
        if (name === 'otp') continue;
        input.addEventListener("input", /** Callback: Xử lý sự kiện «input» của phần tử. */ () => {
            input.removeAttribute("aria-invalid");
            $({ phone: "phone-error", otp: "otp-error", profile: "name-error" }[name]).textContent = "";
        });
    }
    closeButton.addEventListener("click", /** Callback: Xử lý sự kiện «click» của phần tử. */ () => dialog.close());
    document.addEventListener("keydown", /** Callback: Xử lý sự kiện «keydown» của phần tử. */ event => {
        if (!dialog.open) return;
        if (event.key === "Escape" && !closeButton.disabled) { event.preventDefault(); dialog.close(); }
        if (event.key !== "Tab") return;
        const controls = [...dialog.querySelectorAll("button:not(:disabled), input:not(:disabled), iframe, a[href]")]
            .filter(/** Callback: Giữ các phần tử đáp ứng điều kiện. */ control => control.getClientRects().length > 0);
        const first = controls[0], last = controls.at(-1);
        if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last?.focus(); }
        else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first?.focus(); }
    });
    dialog.addEventListener("cancel", /** Callback: Xử lý sự kiện «cancel» của phần tử. */ event => { if (closeButton.disabled) event.preventDefault(); });
    dialog.addEventListener("close", /** Callback: Xử lý sự kiện «close» của phần tử. */ () => {
        if (dialog.open) return; // Ignore a queued close event after the dialog reopened.
        background.forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ element => { element.inert = false; });
        $("auth-backdrop").hidden = true;
        document.body.classList.remove("auth-open");
        generation += 1; setBusy(false); closeButton.disabled = false;
        opener?.focus();
    });
    return /** openAuth: Mở hộp thoại đăng nhập với trạng thái phù hợp. */ function openAuth(source) {
        opener = source; generation += 1; status();
        Object.values(forms).forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ form => form.reset());
        resetOtp();
        dialog.querySelectorAll("[aria-invalid]").forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ input => input.removeAttribute("aria-invalid"));
        ["phone-error", "otp-error", "name-error"].forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ id => { $(id).textContent = ""; });
        background.forEach(/** Callback: Thực hiện thao tác trên từng phần tử. */ element => { element.inert = true; });
        $("auth-backdrop").hidden = false;
        document.body.classList.add("auth-open");
        dialog.show(); showStep("phone");
    };
}
