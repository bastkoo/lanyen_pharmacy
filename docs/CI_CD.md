# CI/CD trên GitHub Actions

[Workflow](../.github/workflows/ci-cd.yml) chạy khi push lên nhánh, khi mở hoặc
cập nhật pull request vào `main`, hoặc khi chọn **Actions → Lan Yen CI and delivery
→ Run workflow**. GitHub chỉ hiển thị nút chạy thủ công sau khi workflow có trên
nhánh mặc định. Lần chạy mới thay thế lần đang chạy cùng ref.

| Job | Kiểm tra |
| --- | --- |
| backend | Python 3.14, biên dịch mã, unittest discovery với fixture và fakeredis |
| web | Node 24, kiểm tra cú pháp JavaScript, các tệp test*.mjs |
| mobile | Flutter 3.47.0, Java 17, lockfile, analyze, widget/unit test và build APK debug |
| delivery | Chỉ chạy trên main sau khi ba job trên thành công, trừ pull request |

Trong trang của lần chạy thành công trên `main`, tải **Artifacts → lan-yen-<SHA>**.
Gói lưu 14 ngày gồm mã Web trong `web.zip`, mã Flask và migration trong
`backend.zip`, `app-debug.apk` để thử trên Android và `SHA256SUMS`.
Sau khi giải nén gói ngoài, chạy `sha256sum -c SHA256SUMS` trên Linux để kiểm tra.
Artifact `android-build-<SHA>` là tệp trung gian, lưu một ngày.

APK dùng URL API công khai của Web trên Render theo mặc định. Để thử trên môi
trường riêng, đặt biến repository `MOBILE_API_BASE_URL` thành URL HTTPS kết thúc
bằng `/api` trước khi chạy. Giá trị được đưa vào APK nên không chứa khóa hay mật khẩu.
APK debug không dùng để phát hành lên Google Play.

Workflow không cần secret triển khai, không khởi động Flask, chạy migration,
gửi SMS hay thay đổi cấu hình Render. Các kịch bản browser_*, check_*_live,
kiểm thử Flutter chỉ chạy trên trình duyệt và kiểm thử HTTP cần máy chủ fixture
không thuộc bộ kiểm tra mặc định. Nếu job lỗi, xem bước đầu tiên bị lỗi trong
Actions và chạy lại lệnh tương ứng trong thư mục của job.

## GitHub Releases cho Android

Trang `frontend/pages/customer/download.html` dùng [APK mới nhất](https://github.com/bastkoo/lanyen_pharmacy/releases/latest/download/LanYenPharmacy.apk).
Giữ tên tệp này cho mọi bản phát hành ổn định. Trang tự yêu cầu tải khi mở trên
Android. Trình duyệt có thể yêu cầu người dùng xác nhận.

Trước khi phát hành tự động, đưa workflow và cấu hình ký Gradle lên GitHub.
Sao lưu an toàn `mobile/android/lanyen-release.jks` và `mobile/android/key.properties`
ngoài Git. Trong Actions secrets, cấu hình `ANDROID_KEYSTORE_BASE64` bằng nội dung
nhị phân của keystore mã hóa Base64 và `ANDROID_KEYSTORE_PASSWORD` bằng mật khẩu
keystore. Không đưa hai giá trị này vào Git, log hoặc biến công khai.

Tăng cả phiên bản và mã bản dựng trong pubspec.yaml, ví dụ `1.0.1+2`.
Khi push tag tương ứng `v1.0.1` cho commit đã có trên main, job android-release chạy
sau ba nhóm kiểm thử. Job xác minh chữ ký của bản 1.0.0 trước khi phát hành APK
và SHA256SUMS. APK công khai dùng API Render. Nếu thiếu khóa, job sẽ dừng.
