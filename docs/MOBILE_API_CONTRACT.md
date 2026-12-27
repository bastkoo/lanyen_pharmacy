# Mobile API Contract — Lan Yến Pharmacy

## Ngưng sử dụng thuốc (27/12/2026)

Giỏ hàng và lựa chọn mua lại trả thêm Boolean `NgungSuDung`. Khi giá trị là `true`,
`ConHang=false`; giỏ trả `GiaBan=null`, `ThanhTien=null` và không áp khuyến mãi.
Các trường khả dụng hiện có tiếp tục được dùng để chặn chọn mua trên Mobile.
Thêm/cập nhật giỏ, mua lại và tạo đơn bị Backend chặn bằng HTTP 409,
`PRODUCT_DISCONTINUED`, kể cả khi client còn giữ báo giá cũ. Xóa dòng giỏ vẫn được
phép. Đơn đã tạo và lịch sử không thay đổi. Chi tiết migration/API Quản lý tại
[MODULE_02_2_PRODUCTS.md](MODULE_02_2_PRODUCTS.md#ngưng-sử-dụng-thuốc).

## Cập nhật: Mobile dùng JWT

Theo quyết định mới của chủ dự án, Flutter dùng nhóm API **/api/mobile/auth** với
Bearer access/refresh token, không dùng cookie/session của Website.
Contract mới và cách chạy tại [MOBILE_AUTH.md](MOBILE_AUTH.md).
Phần cookie/CSRF bên dưới được giữ làm tài liệu đối chiếu API Website; trạng thái
transport chưa triển khai bên dưới là lịch sử của giai đoạn nền tảng.
JWT hiện đã được triển khai trong API mới và Flutter.

Ngày đối chiếu source: 26/11/2026. Phần dưới ghi nhận giai đoạn nền tảng trước JWT.
Không khởi động Flask trong nhiệm vụ này: create_app/before_request có thể khởi động
worker hết hạn đơn. Không gọi endpoint hay truy cập PostgreSQL.

## Môi trường đã xác minh qua source

- backend/run.py: python run.py bind 127.0.0.1, port 5000; debug theo APP_ENV.
- Blueprint prefix /api; frontend/js/config/app.js cũng dùng /api đúng một lần.
- Flask CLI có thể override host/port; cấu hình process đang chạy chưa kiểm thử.
- AppConfig đọc API_BASE_URL qua dart-define, không có URL mặc định; yêu cầu
  http(s) origin + /api, không credentials/query/fragment. /api/ cũng được chuẩn hóa.
- Base URL là cấu hình công khai, không được nhúng secret bằng dart-define.

| Nền tảng | Địa chỉ cho entrypoint run.py đã đọc | Trạng thái |
|---|---|---|
| Chrome cùng máy | http://127.0.0.1:5000/api | Xác minh source, chưa kết nối |
| Android Emulator | http://10.0.2.2:5000/api | Mapping host tham khảo; run.py chỉ bind loopback, cần kiểm tra reachability riêng |
| Android thật | http://<LAN_IP>:<PORT>/api | Placeholder; run.py hiện không lắng nghe LAN |
| iOS Simulator | http://<REACHABLE_HOST>:<PORT>/api | Placeholder, chưa có môi trường macOS |
| iOS thật | https://<REACHABLE_HOST>/api | Placeholder, chưa kiểm thử |

Không sửa host/port, CORS, TLS, CSRF hoặc cookie Backend trong nhiệm vụ này.
Muốn dùng thiết bị thật cần đề xuất cấu hình development riêng và được duyệt.

## Authentication và role

Nguồn: backend/app/routes/auth_routes.py, controllers/auth_controller.py,
schemas/auth_schema.py, utils/auth.py, services/auth_service.py,
models/nguoi_dung.py, config/config.py; Website đối chiếu js/api/auth.js.

Luồng auth thực tế dùng signed Flask session cookie, không dựa trên JWT bearer.
Flask-JWT-Extended được init nhưng sự hiện diện thư viện không chứng minh auth route dùng JWT.
Cookie tên lanyen_session, HttpOnly=true; Secure lấy từ env (mặc định true),
SameSite lấy env (mặc định Lax); permanent lifetime 8 giờ; không refresh mỗi request.
Giá trị env đang có chưa đọc/không công bố; không khẳng định runtime dùng các mặc định.

Role 0=người mua/khách hàng, 1=nhân viên, 2=quản lý. TrangThai=false hoạt động,
true khóa. require_roles đọc lại user/role/status từ PostgreSQL cho request được bảo vệ.
Không có cơ chế manager tự động kế thừa endpoint role=1.

CORS ở app/__init__.py: explicit AUTH_ALLOWED_ORIGINS, supports_credentials=true,
allow headers Content-Type và X-CSRF-Token. Origin Web preview với port ngẫu nhiên
không mặc nhiên nằm trong allowlist. SameSite/Secure và browser policy phải được
kiểm chứng; native cookie handling cần transport riêng. Không vô hiệu hóa bảo mật.

## Contract auth đã đối chiếu source, chưa gọi thật

Paths dưới đây bao gồm /api; AppConfig cũng đã chứa /api nên api.dart chỉ nối auth/me.
POST dùng application/json, session cookies và X-CSRF-Token. Không gửi OTP thật.

| Method / path | Request | Response quan trọng | Quyền |
|---|---|---|---|
| GET /api/auth/me | không body | code=AUTHENTICATED, user, csrf_token | 0/1/2; lỗi anonymous 401 có csrf_token |
| POST /api/auth/otp/request | phone: string, dài 1..24 trước chuẩn hóa | JSON từ otp_service; xem phần OTP bên dưới | CSRF, chưa yêu cầu đã login |
| POST /api/auth/otp/verify | phone, otp: chuỗi 6 chữ số | AUTHENTICATED + user + csrf_token hoặc PROFILE_REQUIRED + csrf_token | session otp_binding, CSRF |
| POST /api/auth/register | ho_ten: string 1..255, không rỗng/control | AUTHENTICATED + user + csrf_token | verification_proof trong session, CSRF |
| POST /api/auth/logout | {} | code=LOGGED_OUT | CSRF; session.clear |
| PUT /api/auth/me | HoTen, AnhDaiDien (nullable) | PROFILE_UPDATED + user | 0/1/2, CSRF |
| POST /api/auth/me/avatar | multipart image | xem upload_controller | 0/1/2, CSRF; chưa đối chiếu response chi tiết |
| GET /api/auth/me/points | page/per_page theo UnitQuerySchema | POINTS_LISTED + kết quả list_points | 0/1/2, chưa đối chiếu toàn bộ payload |
| GET/POST /api/auth/me/addresses | query hoặc TinhThanh/PhuongXa/DiaChiCuThe | theo address_controller | 0/1/2; mutation CSRF; chưa model hóa |
| PUT/DELETE /api/auth/me/addresses/<id> | theo method | theo address_controller | 0/1/2 + ownership, mutation CSRF |
| PATCH /api/auth/me/addresses/<id>/primary | theo address_controller | theo address_controller | 0/1/2, CSRF |

UserSchema: MaNguoiDung integer (DB BIGINT), HoTen/SDT string, VaiTro integer,
TrangThai boolean, Email/AnhDaiDien nullable string. Mobile SessionUser chỉ đọc
id/name/role và từ chối thiếu TrangThai=false, role lạ hoặc dữ liệu sai kiểu.
BIGINT trên Flutter Web có rủi ro giới hạn chính xác JavaScript; chưa tích hợp dữ liệu
thật, cần thống nhất cách biểu diễn trước khi dùng ID/tiền lớn, không tự đổi API.

Bootstrap CSRF: Website GET auth/me, kể cả lỗi UNAUTHENTICATED vẫn lấy csrf_token
từ JSON và cookie phiên, sau đó gửi X-CSRF-Token cho mutation. CSRF_FAILED=403
cũng có thể do Origin không được phép, không đồng nghĩa phiên hết hạn.
Auth thành công clear session rồi tạo user_id và csrf_token mới; logout clear session.
Không lưu OTP/password/cookie trong Flutter source, log hoặc SharedPreferences.

Error source: JSON {code: string}; tùy nhánh có csrf_token. Auth payload có
JSON_REQUIRED=415, INVALID_REQUEST=400; UNAUTHENTICATED=401,
FORBIDDEN/ACCOUNT_LOCKED/CSRF_FAILED=403, DATABASE_UNAVAILABLE=503.
OTP có rate limit và expiry riêng cần đọc otp_service trước tích hợp; chưa mô tả
response request_otp chi tiết như đã xác minh. ApiClient không giả định response
mọi endpoint cùng envelope, không biến mọi 403 thành logout.
CSRF chỉ giữ trong RAM SessionStorage, chưa triển khai native cookie jar.

## Public catalog — source inventory

Nguồn routes/public_catalog_routes.py, controllers/public_catalog_controller.py,
schemas/public_catalog_schema.py, services/product_service.py/category_service.py/
public_promotion_service.py; Website js/api/public-catalog.js dùng credentials=omit.

| GET path | Query chính | Success envelope |
|---|---|---|
| /api/categories | search, page=1, per_page=100 (max100) | CATEGORIES_LISTED + items/page/per_page/total/pages |
| /api/products | search, category_id, ke_don=true/false, sort_order=asc/desc, page, per_page=12 (max100) | PRODUCTS_LISTED + items/page/per_page/total/pages |
| /api/products/<id> | promotion_id tùy chọn | PRODUCT_FOUND + product |
| /api/promotions | page, per_page=12 (max100) | PROMOTIONS_LISTED + items/page/per_page/total/pages/as_of |
| /api/promotions/<id>/products | page, per_page=12 (max100) | PROMOTION_PRODUCTS_LISTED + promotion/items/page/per_page/total/pages/as_of |

Không auth decorator trên public catalog. Query lặp hoặc sai schema bị INVALID_REQUEST.
PublicProductSchema chứa tên, hình, mô tả, phân loại và fields công khai; service
bổ sung DonViGia. Chưa tạo models/catalog methods hoặc UI nghiệp vụ trong Flutter.

## Protected groups — chỉ xác minh phạm vi routes

- /api/manager/categories, products, units, batches, inventory, promotions,
  accounts, uploads, dashboard: require_roles(2). Các mutation có CSRF.
- /api/employee/orders: require_roles(1); mutation có CSRF.
- /api/orders: thao tác khách đã xác thực theo role 0/1/2 và ownership trong services.
- /api/cart: có guest session, không mặc định mọi thao tác yêu cầu đăng nhập.
- /api/chat: customer routes role 0; employee thread routes role 1.

Nguồn: các file tương ứng backend/app/routes/. Đây là inventory nhóm, không phải
contract request/response hoàn chỉnh cho mọi nghiệp vụ. Không dùng để tự triển khai
Employee/Manager khi chủ dự án chưa xác định phạm vi.

## Trạng thái nền tảng Mobile

Đã có AuthApi.readSession ở api.dart, ApiClient dùng chung có JSON/timeout/error/
URL validation và điểm inject ApiTransport. Default UnconfiguredTransport luôn
báo chưa bật kết nối. Không có request tự động khi mở preview.
Test chỉ dùng stub responses; không fake API trong app và không login thật.
Chưa có transport HTTP thực, cookie persistence, request cancellation vật lý,
CSRF mutation, session lifecycle native/Web hoặc end-to-end Backend.
Timeout chỉ giới hạn chờ; không chứng minh request bị hủy phía server.

Cần xác nhận tiếp: phạm vi feature, origin dev được phép, cấu hình kết nối từng
thiết bị, transport và chính sách session. Tất cả thay đổi Backend phải đề xuất riêng.

## Trang chủ khách hàng — cập nhật 26/11/2026

Flutter sử dụng adapter chỉ đọc `/api/mobile/catalog` để có CORS cho các origin
Mobile đã cấu hình. Adapter gọi lại đúng public_catalog_controller và các service
của Website; không đổi endpoint `/api/categories`, `/api/products`, `/api/promotions`,
không đổi cookie/CSRF/JWT, không có migration hay thay đổi dữ liệu.

| Phương thức | Endpoint (sau /api) | Query | Dữ liệu chính |
|---|---|---|---|
| GET | mobile/catalog/categories | page, per_page (tối đa 100) | code CATEGORIES_LISTED, items MaLoaiThuoc/TenLoaiThuoc, page/pages/total |
| GET | mobile/catalog/promotions | page, per_page (tối đa 100) | code PROMOTIONS_LISTED, items MaChuongTrinh/TenChuongTrinh/NgayBatDau/NgayKetThuc/TrangThai |
| GET | mobile/catalog/promotions/{id}/products | page, per_page (12 trên app) | code PROMOTION_PRODUCTS_LISTED, promotion, items, page/pages/total |
| GET | mobile/catalog/products | search, category_id, page, per_page | code PRODUCTS_LISTED, items, page/pages/total |
| GET | mobile/catalog/products/{id} | không truyền filter | code PRODUCT_FOUND, product |

Các endpoint này công khai như Website, không gửi JWT, cookie hay CSRF.
CORS chỉ cho AUTH_ALLOWED_ORIGINS và MOBILE_AUTH_ALLOWED_ORIGINS trên adapter mới.
Nguồn: backend/app/routes/mobile_catalog_routes.py,
controllers/public_catalog_controller.py, schemas/public_catalog_schema.py,
services/category_service.py, product_service.py, public_promotion_service.py.

Giá lấy từ DonViGia (GiaBan, DonViTinh, ConHang); ưu đãi chỉ hiển thị giá giảm
khi chương trình ACTIVE, GiaKhuyenMai < GiaBan, còn quota SoLuongKhuyenMai
và còn hàng. Chi tiết có thể có KhuyenMai trên từng đơn vị giá. Giữ số nguyên
và định dạng VND không dùng double; từ chối số JSON vượt miền nguyên chính xác
của Flutter Web thay vì hiển thị giá bị làm tròn.

Trang chủ tải độc lập khuyến mãi/danh mục, tải tất cả trang danh mục rồi hiển thị
6 mục đầu, mở rộng/thu gọn tại chỗ. Tìm kiếm gửi khi nhấn nút hoặc Enter; có
phân trang, bỏ kết quả cũ sau khi đóng/đổi truy vấn. Sản phẩm mở bảng chi tiết
đọc API mới nhất. Hỗ trợ kéo để tải lại và tải lại khi ứng dụng trở về foreground.
FAQ chuyển các thông điệp thương hiệu hiện có ở frontend/pages/customer/home.html
thành câu hỏi; không bổ sung chứng nhận, địa chỉ hoặc công dụng thuốc giả định.

Thanh cố định có Trang chủ/Điểm thưởng/Tư vấn/Giỏ hàng/Tài khoản.
Tài khoản hiển thị người đăng nhập và đăng xuất JWT thật. Đơn của tôi, điểm thưởng,
giỏ hàng hiện chỉ thông báo đang hoàn thiện; tư vấn là giao diện chờ nhắn tin theo
yêu cầu. Không gọi API cookie của Website hoặc giả lập số điểm/số lượng giỏ hàng.

Đã kiểm tra đọc HTTP local: /api/categories trả 13 danh mục; adapter promotions
trả 2 chương trình (ACTIVE/UPCOMING); sản phẩm chương trình và tìm kiếm trả 200;
Origin http://127.0.0.1:5510 nhận CORS phù hợp. Không ghi dữ liệu qua các lần kiểm tra.
Widget tests dùng fixture cô lập; kiểm thử TalkBack/VoiceOver, Android/iOS thật
và tương tác Chrome thực tế chưa được thực hiện.

## Điều chỉnh trang chủ và giỏ hàng JWT — 26/11/2026

Phần này thay trạng thái giỏ hàng chờ triển khai ở mục trước.

- Header dùng logo hiện có và tên Lan Yến Pharmacy, cuộn ẩn nhận diện và ghim ô
  tìm kiếm bo tròn. Banner thương hiệu nhỏ, khối tư vấn gọn; footer dùng những
  thông điệp thương hiệu đã có trên Website.
- Khung ưu đãi chứa dải chương trình ngang, ngày bắt đầu/kết thúc và đếm ngược
  theo Asia/Ho_Chi_Minh (UTC+07). NgayKetThuc bao gồm trọn ngày, giống Web.
  Đồng bộ lại danh sách khi đi qua mốc bắt đầu/kết thúc, khi trở lại ứng dụng
  và khi kéo tải lại. Thẻ sản phẩm cùng chiều cao, có chọn đơn vị bán.
- PhanLoai=true là sản phẩm cần tư vấn: ẩn giá ở thẻ và chi tiết, dùng nút
  Nhắn tin; không nhầm với trường KeDon. Kênh nhắn tin vẫn chờ triển khai.
- Chọn mua lưu vào giỏ cục bộ khi chưa đăng nhập, vào Backend khi đã đăng nhập
  và có hàng, đủ điều kiện ưu đãi. Huy hiệu
  đếm MaThuoc riêng biệt, không cộng SoLuong hoặc đếm trùng cùng thuốc khác đơn vị.
  Trang giỏ có chọn sản phẩm, chỉnh số lượng/đơn vị, giảm về 0 để xóa và vuốt trái
  để mở nút xóa đỏ. Thành tiền, tiết kiệm và xu dự kiến cố định dưới cùng.
  Bấm Mua hàng khi chưa đăng nhập mở thẳng biểu mẫu đăng nhập; bước xác nhận đặt
  hàng sau đăng nhập chưa triển khai theo phạm vi hiện hành.
- Nút tư vấn nhô lên giữa thanh dưới, luân phiên icon nhắn tin/hỗ trợ/AI.
  Tên truy cập luôn là Tư vấn; ngừng đổi icon khi bật giảm chuyển động.

| Phương thức | Endpoint | Request | Response |
|---|---|---|---|
| GET | /api/mobile/cart | Bearer access token, không query | CART_LISTED, authenticated=true, items theo contract cart_service hiện có |
| POST | /api/mobile/cart/items | Bearer access token; JSON MaThuoc, MaDonGia | CART_ITEM_ADDED |
| POST | /api/mobile/cart/quote | items: [{MaThuoc, MaDonGia, SoLuong}]; JWT nếu đã đăng nhập | CART_LISTED, total, estimated_points |
| POST | /api/mobile/cart/items/update | JWT; MaDonGia, DonViMoi, SoLuong > 0 | CART_ITEM_UPDATED |
| POST | /api/mobile/cart/items/remove | JWT; MaDonGia | CART_ITEM_REMOVED |

Quote khách chỉ đọc danh mục/giá/stock, bỏ qua cookie Web, không lưu giỏ vào DB.
Quote tài khoản lấy số lượng đã lưu và owner từ JWT, chỉ dùng các mã đơn vị đã
chọn trong request. Tổng tiền/giá từ Backend được parse chính xác bằng BigInt;
số xu dự kiến theo `points_service.earned_points` (1.000đ/1 xu), không có đổi xu.
Sản phẩm đã nằm trong giỏ tài khoản đã qua kiểm tra tư vấn khi thêm/đồng bộ:
trả giá, thành tiền và xu bình thường kể cả `PhanLoai=true`; giao diện giỏ không
hiện lại yêu cầu tư vấn hoặc khóa mua chỉ vì trường này. Báo giá công khai của
khách chưa đăng nhập vẫn ẩn giá sản phẩm cần tư vấn. Nếu thiếu giá thực tế,
không xác nhận thành tiền/xu và khóa Mua hàng; vẫn kiểm tra tồn kho và quyền mua
tại Backend khi đặt hàng.
Ưu đãi có thể chỉ áp dụng một phần số lượng: dùng ThanhTien từ Backend, không
nhân GiaBan đã giảm với toàn bộ SoLuong. Các dòng đang giảm hiển thị Đang ưu đãi,
tên chương trình và % nếu LoaiGiamGia=true; giảm tiền mặt không tự suy ra %.
Giá gốc từng dòng và tổng giá gốc được gạch ngang với chữ nhỏ hơn giá hiện tại.

Các vai trò 0/1/2 dùng giỏ cá nhân, đối chiếu trạng thái tài khoản và phiên JWT trên Backend.
Không nhận owner từ client, không dùng session/cookie Web hay CSRF token Web.
Adapter gọi cart_service.add_database(..., check_stock=True) để giữ nguyên kiểm tra
đơn vị, tồn kho và quyền mua sản phẩm cần tư vấn. get_cart có tham số nội bộ
owner_id để phục vụ chủ giỏ đã xác thực JWT; lời gọi Web cũ không truyền tham số
vẫn dùng owner() như trước. Không thay endpoint Web, schema hoặc migration.
Nguồn: routes/mobile_cart_routes.py, services/cart_service.py,
services/mobile_auth_service.py, services/consultation_service.py.

Lỗi giữ nguyên mã UNAUTHENTICATED/TOKEN_EXPIRED/FORBIDDEN/ACCOUNT_LOCKED,
INVALID_REQUEST, OUT_OF_STOCK, UNIT_NOT_FOUND, UNIT_UNAVAILABLE,
CONSULTATION_REQUIRED, DATABASE_UNAVAILABLE. CORS chỉ cho các origin cấu hình.
Mobile refresh token một lần khi nhận TOKEN_EXPIRED trước khi xử lý yêu cầu;
refresh đồng thời dùng chung một Future. Không tự retry POST khi lỗi mạng/server.
Sau khi POST thành công, lỗi đọc lại giỏ không được coi là chưa thêm: giữ thông báo
đã thêm và cho tải lại giỏ, tránh hướng dẫn người dùng thêm trùng.

Kiểm thử bổ sung dùng fixture/repositories/Redis cô lập, không thêm sản phẩm vào
giỏ tài khoản thật để thử. Chưa kiểm thử thao tác trên Android/iOS hoặc Chrome thật.

### Tìm kiếm Mobile và danh sách sản phẩm

`GET /api/mobile/catalog/products?search=...` tìm không phân biệt hoa/thường trong
tên, mã thuốc/mã vạch/số đăng ký, tên danh mục, mô tả, quy cách đóng gói, dạng bào
chế, nhà sản xuất và nước sản xuất. Các bộ lọc `category_id`, `ke_don` vẫn kết hợp
với từ khóa; ký tự `%`, `_` được tìm như ký tự thường. Không thay tìm kiếm Web.
Danh sách hiển thị hai sản phẩm mỗi hàng (một khi phóng lớn chữ); tiêu đề theo
danh mục đang chọn. Nút nhà về tab Trang chủ; nút giỏ về tab Giỏ hàng với số thuốc
riêng biệt đã lưu qua JWT, không cộng tổng số lượng hoặc đếm trùng đơn vị.

### Trang chủ công khai và gộp giỏ khách

- Khi mở app, khách vào trang chủ, xem/tìm sản phẩm và thêm giỏ không cần JWT.
  Điểm thưởng, Nhắn tin/Tư vấn, Tài khoản, Đơn của tôi mở hộp thoại đăng nhập dùng
  chung tại `features/auth/login_required_dialog.dart`. Đăng xuất về trang chủ khách.
- `GuestCartStorage` dùng plugin lưu trữ đã có: localStorage trên Flutter Web,
  kho cục bộ trên native, khóa tách theo API base URL. Chỉ giỏ khách được lưu ở đây,
  JWT Web vẫn giữ trong RAM. Lưu mã sản phẩm, đơn vị, lượng và nhãn hiển thị cũ;
  không dùng giá/quyền/tồn kho cục bộ để quyết định giao dịch.
- Sau khi xác thực Customer, đóng băng một batch tối đa 50 mục với `merge_id`,
  `created_at` và owner đã xác thực, rồi gọi `POST /api/mobile/cart/merge` bằng JWT.
  Body: `{merge_id: 32 ký tự hex, created_at: Unix seconds, items: [{MaThuoc,
  MaDonGia, SoLuong}]}`. Không gửi owner trong request. Backend dùng nghiệp vụ giỏ
  hiện có, cộng theo sản phẩm + đơn vị; kiểm tra đơn vị, stock và quyền tư vấn.
- Response `CART_MERGED`: xóa batch cục bộ, đọc lại giỏ database. Lỗi giữ batch
  để tải lại; không chuyển batch đã gắn tài khoản sang tài khoản khác. Giỏ database
  không được sao chép vào giỏ khách khi đăng xuất.
- Redis giữ biên nhận theo owner + merge_id, đối chiếu fingerprint payload. Request
  nhận trong 7 ngày kể từ created_at; biên nhận tồn tại 7 ngày + 1 giờ. Retry đã
  hoàn tất trả thành công và không cộng lại. Trạng thái pending không được phát lại
  lệnh ghi khi chưa rõ commit; báo `CART_MERGE_PENDING` và giữ dữ liệu để đối chiếu.
  Batch hết hạn trả `CART_MERGE_EXPIRED`; lỗi kho biên nhận trả `CART_SYNC_UNAVAILABLE`.
  Lỗi truy vấn/flush trước commit được rollback rồi xóa biên nhận chờ để cùng batch
  có thể thử lại. Lỗi tại commit vẫn giữ biên nhận vì chưa chắc kết quả ghi.
  Khi đồng bộ lỗi, Mobile vẫn đọc giỏ CSDL để hiển thị cùng cảnh báo, giữ bản chờ
  cục bộ và chặn chuyển từ đăng nhập sang thanh toán cho đến khi đồng bộ thành công.
  Không thay schema, không thay endpoint/session/cookie giỏ Web.

### Điểm thưởng và điểm danh hằng ngày (Mobile)

- `GET /api/mobile/rewards?page=1`: Bearer JWT vai trò 0/1/2, số dư/lịch sử 20 dòng mỗi
  trang và bảng tuần hiện tại. Response `REWARDS_LISTED`: balance (chuỗi số nguyên),
  items (MaDiemThuong, SoDiem, LoaiGiaoDich, LyDo, ThoiGianTichDiem), page/pages/total,
  week_start/today (YYYY-MM-DD), server_time/next_refresh_at (ISO UTC+07), days gồm
  đúng 7 ngày thứ Hai–Chủ nhật với date/reward/status.
- `POST /api/mobile/rewards/check-in`: JWT vai trò 0/1/2, JSON rỗng `{}`; không nhận
  ngày, số xu hay mã tài khoản từ client. Mỗi ngày Thứ 2–Thứ 7 cộng 5 xu, Chủ nhật
  cộng 10 xu. Response `CHECK_IN_RECORDED` hoặc `CHECK_IN_ALREADY_RECORDED` có
  awarded (chuỗi; 0 nếu đã nhận) và date. Hai thiết bị cùng gọi không được cộng trùng.
- Dùng bảng DiemThuong hiện có, LoaiGiaoDich=true, LyDo cố định `Điểm danh hằng ngày`.
  Khóa bản ghi NguoiDung bằng FOR UPDATE, đọc giờ Việt Nam sau khi nhận khóa,
  kiểm tra lý do + người dùng + khoảng ngày [00:00, 00:00 hôm sau), rồi ghi/commit.
  Không thay cột, bảng, index, constraint hay migration. API xu Website giữ nguyên.
- Bảng tuần lấy thứ Hai của ngày Backend, không cần job xóa/reset dữ liệu. Ngày đã
  nhận là claimed (nền xanh + dấu tích), ngày đã qua chưa nhận là missed (nền xám
  + nhãn), hôm nay chưa nhận là today, các ngày sau là upcoming. Lịch sử cũ giữ nguyên.
- Flutter hiển thị số dư → điểm danh → lịch sử. Tải lại khi trở về app, kéo tải lại
  hoặc qua nửa đêm theo chênh lệch server_time/next_refresh_at; không dựa vào đồng
  hồ điện thoại để cấp xu. Sau POST tải lại số dư/lịch sử; nếu mất phản hồi chỉ GET
  để đối chiếu, không tự phát lại POST. Chỉ refresh/retry khi TOKEN_EXPIRED trước xử lý.

## Checkout Mobile JWT và SePay

- Tất cả endpoint nghiệp vụ dưới `/api/mobile/checkout` yêu cầu Bearer JWT vai trò 0/1/2;
  chủ giỏ, địa chỉ, đơn và xu lấy từ JWT, không dùng cookie/session của Website.
- `POST /quote`: `{MaDonGia: [id đơn vị đã chọn], DoiDiem: boolean}`. Trả
  `CHECKOUT_QUOTED` với `items`, `original`, `subtotal`, `product_discount`, `balance`,
  `redeemed`, `points_discount`, `total`, `estimated_points`. Tiền/xu là chuỗi số nguyên.
  Giá và lượng thực sự nhận ưu đãi lấy từ định giá hiện có; xu dùng cùng quy tắc Web.
- `GET /addresses`, `POST /addresses`, `POST /addresses/<id>/update`: dùng các trường
  `TinhThanh`, `PhuongXa`, `DiaChiCuThe` và kiểm tra chủ địa chỉ hiện có của Web.
- `POST /orders`: contract OrderCreate hiện có cộng `request_id` UUID; chỉ gửi mã đơn vị
  đã chọn, hình thức nhận, mã địa chỉ, ghi chú, phương thức thanh toán, cờ dùng xu và
  tổng tiền đã xem. Backend khóa tài khoản, tính lại giá/tồn/ưu đãi/xu và ghi cùng
  transaction. Chênh giá trả `QUOTE_CHANGED`; không lấy giá từ thiết bị.
- Khóa yêu cầu và fingerprint lưu trong JSONB `DuLieuHoanTra.mobile_request` hiện có,
  không thêm bảng/cột. Cùng tài khoản + UUID + payload trả đơn cũ; payload khác trả
  `CHECKOUT_REQUEST_CONFLICT`. `GET /requests/<uuid>` phục hồi sau mất phản hồi.
  Thiết bị chỉ lưu UUID theo tài khoản; không tự POST lại khi chưa biết kết quả.
- `GET /orders?page=1` phân trang 10 đơn của chính khách; `GET /orders/<id>` lấy trạng
  thái từ Backend. Các API Website và IPN SePay hiện có giữ nguyên contract.
- `POST /orders/<id>/payment` với `{}` cấp vé ký, hạn 5 phút, cho đơn QR còn được
  thanh toán. Client tạo URL từ API_BASE_URL tin cậy và path cố định trả về; vé ở
  fragment, JWT không xuất hiện trong URL. GET `/payment` đọc/xóa fragment rồi POST
  vé tới `/payment/open`; Backend kiểm tra lại quyền/chủ đơn/trạng thái/môi trường,
  xuất form POST đã ký tới SePay với CSP, no-store và no-referrer.
- `/payment/return` chỉ hướng dẫn quay về app; không xác nhận thanh toán bằng query.
  App dùng url_launcher mở cổng thanh toán, đọc trạng thái mỗi 5 giây khi đang mở
  app và tải lại khi resume; chỉ IPN được xác thực mới ghi nhận thanh toán.
  Flutter Web dùng Link của url_launcher để tạo liên kết trực tiếp mở tab thanh toán,
  tránh phụ thuộc window.open vốn không phát hiện được popup bị trình duyệt chặn.
  Giao diện dùng nhãn Thanh toán QR. Thanh toán thật dùng cấu hình production và IPN
  công khai tương ứng; đơn thuộc môi trường cũ không được chuyển sang thu tiền thật.
- Lưu ý giao hàng giữ nội dung Web: miễn phí trung tâm Huế, dự kiến 2–3 giờ;
  ngoài trung tâm/tỉnh khác 3–4 ngày, phí do người đặt chi trả. Backend hiện không
  tính phí giao ngoài vùng trong tổng tiền hàng; màn hình nêu phí xác nhận riêng.

### Đơn của tôi và mua lại trên Mobile — 29/11/2026

- Bổ sung `status=all|processing|shipping|delivered|cancelled|returns` cho
  `GET /api/mobile/checkout/orders?page=1`. Giữ phân trang 10 đơn và trả tổng
  `processing_count` toàn tài khoản (trạng thái 0–1), các dòng sản phẩm, ngày đặt
  và hình thức nhận. Badge chỉ hiển thị khi số này lớn hơn 0.
- `POST /orders/<id>/cancel` với `{}`: chỉ người dùng sở hữu đơn trạng thái 1 hoặc 2.
  Tái sử dụng transaction hoàn kho/xu/hạn mức hiện có; không tự hoàn tiền QR và
  không sửa trạng thái thanh toán. Giao diện xác nhận trước, đơn đã trả tiền có
  lưu ý liên hệ nhà thuốc. Quy tắc hủy của Web giữ nguyên 0–1.
- `GET /orders/<id>/reorder`: đơn sở hữu trạng thái 3/4/5, trả `REORDER_OPTIONS`
  với mã dòng, tên/quy cách, đơn vị/lượng cũ, giá hiện tại và `ConHang` tính từ
  tồn kho còn hạn sử dụng. `PhanLoai=true` không trả giá trong `GiaBan/DonGia/ThanhTien`.
  Chỉ những dòng khách chọn mới quyết định yêu cầu tư vấn.
- `POST /orders/<id>/reorder` với `{MaChiTiet: [chuỗi mã dòng]}`: thêm đúng các
  dòng chọn vào giỏ sau khi kiểm tra tồn gộp với giỏ hiện tại; trả `ORDER_REORDERED`.
- `POST /orders/<id>/reorder/quote` với `{MaChiTiet: [...], DoiDiem: boolean}`:
  trả `CHECKOUT_QUOTED` cùng contract báo giá trên. `POST /orders/<id>/reorder/checkout`
  dùng contract checkout mua lại của Web cộng `request_id` UUID, không có `MaDonGia`.
  Giá/lượng/quyền mua lấy từ Backend và đơn cũ; không thêm, đọc hoặc xóa giỏ để mua ngay.
  UUID và fingerprint bao gồm nguồn đơn để chống đặt trùng; phục hồi bằng `/requests/<uuid>`.
- Chọn dòng tư vấn hoặc không đủ tồn hợp lệ: hiển thị thông báo tư vấn và mở màn
  nhắn tin hiện có. Mất phản hồi thêm giỏ/hủy đơn không tự phát lại lệnh ghi.
  Không đổi schema, nghiệp vụ mua lại Web hoặc cơ chế xác thực.

- Danh sách ngoài Mobile xem trước tối đa 3 dòng mỗi đơn; bảng mua lại và chi tiết
  giữ toàn bộ sản phẩm. Bảng mua lại hiển thị ảnh, hai nút mua cùng hàng và thấp
  hơn ở cỡ chữ thường; chữ lớn vẫn có không gian cuộn.
- `GET /api/mobile/checkout/orders/<id>/detail` trả `ORDER_DETAIL` từ dữ liệu
  đơn sở hữu: `NgayDat`, `GhiChu`, đầy đủ dòng sản phẩm/quy cách/giá đã lưu,
  `product_discount`, `points_discount`, `estimated_points` (đơn 0–2), `XuDaCong`
  (đơn đã giao). Chi tiết giảm xu lấy từ `DuLieuHoanTra.points` đã lưu và giá trị
  xu hiện hành; nếu snapshot cũ thiếu/không nhất quán, hai phần giảm trả null,
  giao diện vẫn hiển thị tổng giảm đã lưu và không suy đoán phần tách.
- Tiến trình dùng cùng ý nghĩa trạng thái Web: 0 không tích/không chạy; 1–2
  đánh dấu các bước đã qua và có vệt chuyển sang bước kế tiếp; 3 tích đủ bốn bước.
  Tắt chuyển động với reduced motion; không tạo thời gian chuyển trạng thái giả.
  Địa chỉ/người nhận lấy từ snapshot GhiChu; phí giao hàng chưa lưu không hiện
  như đã miễn phí, và chỉ XuDaCong xác nhận số xu thực đã cộng.

## Tài khoản cá nhân chung — 29/11/2026

Theo phê duyệt, vai trò 0/1/2 đều dùng các chức năng mua hàng cá nhân, giỏ,
checkout, đơn và điểm thưởng qua JWT; không mở rộng quyền quản trị hoặc quyền
xem dữ liệu người khác. Backend lấy chủ dữ liệu từ JWT, bỏ qua cookie Web.

- `GET /api/mobile/account`: `ACCOUNT_READ`, `user` theo UserSchema và `balance`
  dạng chuỗi số nguyên. Avatar lấy từ `AnhDaiDien`; số điện thoại chỉ đọc.
- `POST /api/mobile/account/profile`: JSON `HoTen`, `AnhDaiDien` (HTTPS hoặc null),
  trả `PROFILE_UPDATED`, `user`. Dùng lại ProfileSchema/auth_service của Web.
- `POST /api/mobile/account/avatar`: multipart chỉ có `image`; JPEG/PNG/WebP,
  tối đa 5 MB, kiểm tra nội dung ảnh bằng uploader hiện có. `UPLOAD_SUCCESS`,
  `data.url` HTTPS. App chỉ lưu URL vào hồ sơ sau khi tải ảnh thành công.
- `GET /api/mobile/account/addresses`: `ADDRESSES_LISTED`, `items` theo địa chỉ
  của JWT. `MaDiaChi` dạng chuỗi để giữ chính xác BIGINT trên Flutter Web.
- `POST /api/mobile/account/addresses`: AddressSchema gồm `TinhThanh`, `PhuongXa`,
  `DiaChiCuThe`; trả `ADDRESS_CREATED`, `address`.
- `POST /api/mobile/account/addresses/<id>/update`: cùng schema, trả
  `ADDRESS_UPDATED`, `address`.
- `POST /api/mobile/account/addresses/<id>/delete` và `/primary`: JSON `{}`,
  trả `ADDRESS_DELETED` hoặc `ADDRESS_UPDATED`. AddressService kiểm tra ownership,
  khóa chủ địa chỉ và duy trì địa chỉ mặc định như Web.

Không nhận query hoặc trường owner/role/giá từ client; JSON giới hạn 16 KB.
Các API dùng no-store, Bearer JWT và CORS Mobile như xác thực hiện có.
Mất phản hồi ghi: UI yêu cầu đọc lại dữ liệu trước khi ghi tiếp, không tự gửi lại.
Checkout mở cùng trang quản lý địa chỉ và tải lại danh sách khi quay về.

Trang Tài khoản ở tab khách hàng và nút Tài khoản trong shell nhân viên/quản lý.
Shortcut đơn truyền bộ lọc `processing/shipping/delivered/returns`, Xem tất cả
truyền `all`. Sửa hồ sơ cập nhật AuthController từ phản hồi server đã xác nhận.
Cài đặt cỡ chữ/sáng tối chưa triển khai. Hướng dẫn mua hàng, Chính sách bảo mật,
Điều khoản sử dụng có nội dung trong `pharmacy_information_screen.dart`, được
bổ sung theo yêu cầu ngày 29/11/2026; không tự đặt mức phí/thời hạn đổi trả.
Tham khảo quyền dữ liệu: https://vanban.chinhphu.vn/?docid=214590&pageid=27160.
Không thay schema, migration hay API Web.

### Tinh chỉnh Tài khoản / Điểm thưởng — 29/11/2026

- Appbar Tài khoản gọn hơn; số điện thoại +84 hiển thị đầu 0, giữ nguyên số lưu/API.
- Điểm thưởng dùng thẻ nền kem, số thưởng kèm biểu tượng xu và nút quay lại theo
  stack Navigator hoặc tab trước khi mở Điểm thưởng.
- Flutter Web chọn ảnh bằng HTML input trực tiếp trong platform view; hủy hộp
  chọn không khóa nút, hỗ trợ focus bàn phím. Chỉ đọc tệp người dùng chọn, kiểm
  tra JPEG/PNG/WebP tối đa 5 MB rồi giữ preview trong RAM đến khi Lưu. Native vẫn
  dùng file_selector. URL ảnh vẫn được Backend kiểm tra/lưu qua Cloudinary.
- `ProvinceApi` chỉ GET công khai tại https://provinces.open-api.vn/api/v2/p/ và
  `/api/v2/p/<code>?depth=2`; dùng transport riêng, không JWT/cookie hoặc thông tin
  cá nhân. Dùng v2 theo tài liệu https://provinces.open-api.vn/ và Web hiện có.
- Danh mục cache RAM, kiểm tra code/tên và quan hệ tỉnh-xã, timeout 15 giây,
  bỏ phản hồi xã cũ nếu đổi tỉnh. Form dùng bảng chọn có tìm kiếm, lỗi/thử lại,
  không cho thêm mới khi chưa chọn đủ; giữ nguyên giá trị địa chỉ cũ khi danh mục
  lỗi hoặc tên cũ không còn trong danh mục. API lưu địa chỉ giữ nguyên ba tên trường.
- Browser regression: build `test/avatar_picker_browser.dart` vào
  `build/avatar-picker-check` với `--no-web-resources-cdn --no-wasm-dry-run`, chạy
  `node test/avatar_picker_browser.mjs`; Chrome test riêng, chỉ tệp fixture,
  dùng ProfileScreen thật: mở/hủy/chọn lại, từ chối tệp sai, giải mã PNG để xem trước, rồi xác nhận đúng bytes và URL được gửi khi Lưu qua transport giả; không upload thật.
#### Nhận ảnh trong trang hồ sơ

ProfileScreen chờ bước đọc/giải mã ảnh kết thúc trước khi nhận và mở lại nút Lưu.
Ảnh hỏng có thông báo rõ, ảnh hợp lệ có preview và tên tệp đã chọn; chỉ tải lên
khi nhấn Lưu thay đổi. Trong lúc xử lý không cho xóa ảnh giữa chừng.
Appbar Tài khoản cao 80px ở cỡ chữ thường, co giãn với cỡ chữ lớn.
### Sửa vòng đời khi quay lại từ bộ chọn ảnh

`PharmacyApp` kiểm tra lại phiên bằng `restoreSession(background: true)` khi
`resumed`. Trong lúc chờ phản hồi, tài khoản đang xác thực giữ nguyên stage/user
và route đang mở; tránh xóa state hồ sơ/ảnh rồi pop các trang con vì trạng thái
`checking` tạm thời. Khởi động app vẫn dùng kiểm tra ban đầu như trước. Backend
vẫn kiểm tra JWT, và 401/403/khóa tài khoản vẫn xóa phiên và đóng trang cá nhân.

Regression `account_lifecycle_test.dart`: kiểm tra Back Android ở sáu trang con
Tài khoản cho vai trò 0/1/2, phiên bị từ chối, và giữ tên/ảnh đã chọn qua chuỗi
inactive-hidden-paused-hidden-inactive-resumed khi phản hồi xác thực đang chờ.
Browser fixture nay dùng `PharmacyApp` và `DioTransport` thật, HTTP server local
cô lập kiểm tra multipart đúng byte, JSON lưu URL đúng, trở lại Tài khoản và tải
URL avatar qua CDN giả; không có upload Cloudinary hoặc ghi dữ liệu thật.
### Android: lỗi HeroController khi pop trang sau lưu

Log `HeroController._maybeStartHeroTransition` → `findRenderObject` trên
`RepaintBoundary` inactive được xử lý ở cấp Navigator ứng dụng: app hiện không
có Hero, nên `MaterialApp.builder` đặt `HeroControllerScope.none` để Navigator
không nhận HeroController mặc định. Giữ transition MaterialPageRoute và các
kiểm tra quyền/phiên. Không sửa Flutter SDK hoặc nuốt exception framework.
API Flutter: https://api.flutter.dev/flutter/widgets/HeroControllerScope/HeroControllerScope.none.html.

ProfileScreen chặn submit trong khi đang đóng, đợi endOfFrame sau phản hồi lưu
và chỉ pop nếu route hồ sơ còn current. Không pop trang dưới nếu có thao tác
đóng khác trùng thời điểm ACK. Test Android bao phủ lưu ảnh + bấm Back khi đang
upload, ACK lưu trùng một lệnh pop khác, và Back các trang tài khoản 0/1/2.
### Điều hướng Android: Back, Home và Giỏ hàng

Android dùng `FadeUpwardsPageTransitionsBuilder` tại AppTheme, giữ builder mặc
định của các nền tảng khác. Điều này tránh nhánh delegated/predictive transition
trong các lỗi subtree inactive trên Android đang kiểm tra.
CustomerShell và AccountScreen lấy Navigator khi `didChangeDependencies` còn
hoạt động rồi dùng NavigatorState đã giữ cho callback từ trang con. Home/cart
không tìm ancestor Navigator/ModalRoute/ScaffoldMessenger/Focus qua shell đang
bị trang khác che; tham số owner được chụp trước khi tạo route.

`navigation_android_test.dart` bao phủ Back sáu trang Tài khoản, lưu hồ sơ,
Sản phẩm → Giỏ hàng → trở lại đúng danh sách → Home. Đã chạy thành công trên
RMX1929, Android 10 (API 29), với mã production và fixture RAM.
Có thể lặp lại bằng `tool/test_android_navigation.ps1 -DeviceId DEVICE_ID` từ
mobile: script tạo host trong build/navigation_fixture, dùng application ID
`vn.lanyenpharmacy.navigation_fixture`, assets giống app và SDK integration_test.
Không sửa pubspec/Gradle của app chính, không gọi Backend hoặc dùng dữ liệu thật.

## Xử lý đơn khách hàng cho nhân viên Mobile — 01/12/2026

Các endpoint mới dưới đây chỉ dùng `Authorization: Bearer <access_token>`.
Mỗi request kiểm tra lại tài khoản đang hoạt động và `VaiTro=1` trong Backend;
không nhận phiên cookie Web, không cấp quyền kế thừa cho vai trò 2.
API Web `/api/employee/orders` và nghiệp vụ ghi đơn không thay đổi.

| Method | Endpoint | Dữ liệu trả về |
|---|---|---|
| GET | `/api/mobile/employee/home` | `EMPLOYEE_HOME`, `pending_count` tổng đơn trạng thái 1 và `items` tối đa 5 đơn trạng thái 1 mới nhất |
| GET | `/api/mobile/employee/orders?status=processing&page=1&per_page=20` | `EMPLOYEE_ORDERS_LISTED`, `items`, `total`, `page`, `per_page`, `pages`, `status` |
| GET | `/api/mobile/employee/orders/<id>/detail` | `EMPLOYEE_ORDER_DETAIL`, `order` chứa đầy đủ dòng sản phẩm và giá đã lưu |
| POST | `/api/mobile/employee/orders/<id>/status` | JSON `from_status`, `to_status`; trả `EMPLOYEE_ORDER_UPDATED`, `order` |
| POST | `/api/mobile/employee/orders/<id>/cancel` | JSON `{}`; trả `EMPLOYEE_ORDER_CANCELLED`, `order` |

`status` nhận `processing` (0, 1), `shipping` (2), `delivered` (3) hoặc
`returns` (5). Hai bộ lọc cuối được bổ sung ngày 05/12/2026 cho đổi trả. `page` từ 1 đến
2147483647, `per_page` từ 1 đến 50; mặc định 20. Danh sách sắp xếp mới nhất trước
theo `NgayDat`, sau đó `MaDonHang`. Từ chối query lặp/trường lạ và mọi query của
home/detail. `search` tùy chọn, tối đa 100 ký tự, tìm tên, SĐT hoặc mã đơn;
giá trị được bind và escape ký tự wildcard. Không thêm migration.

POST status chỉ cho phép 0→3 khi snapshot nhận tại nhà thuốc, 1→2 và 2→3.
Đơn 0 giao theo địa chỉ chỉ được hủy. Khi sang 3, Backend xác nhận đã thanh toán
và cộng xu theo nghiệp vụ hiện có; 1→2 giữ trạng thái thanh toán. Backend khóa
đơn/người mua và đối chiếu `from_status`, không tin trạng thái từ client.
Hủy dùng lại dịch vụ Web để hoàn xu, tồn kho và số lượng ưu đãi trong cùng giao dịch.
Client yêu cầu xác nhận, chặn ghi trùng, không tự phát lại POST khi timeout;
chỉ đọc GET đối chiếu và khóa thao tác khi chưa xác minh được kết quả.
Các nút xử lý nằm cố định cuối trang chi tiết đơn, theo trạng thái Backend trả về.

Mỗi đơn dùng serializer nghiệp vụ nhân viên hiện có: `MaDonHang`, các số tiền
truyền dạng chuỗi để giữ BIGINT; `NgayDat` ISO có offset +07:00; `KhachHang`
chứa `HoTen`, `SDT`; trạng thái đơn/thanh toán và phương thức thanh toán giữ
nguyên mã hiện hành. `GhiChu` giữ snapshot người nhận, địa chỉ và ghi chú đã lưu.
Chi tiết có `items` gồm tên, ảnh `HinhAnh`, đơn vị, số lượng, `DonGia`, `ThanhTien`.
Mobile hiển thị giá lịch sử, không thay bằng giá bán hiện tại.

Mọi phản hồi dùng `Cache-Control: no-store`. Lỗi gồm `UNAUTHENTICATED`,
`TOKEN_EXPIRED`, `FORBIDDEN`, `ACCOUNT_LOCKED`, `INVALID_REQUEST`,
`ORDER_NOT_FOUND`, `DATABASE_UNAVAILABLE`; không trả lỗi DB thô.
Mobile dùng cơ chế refresh JWT chung, bỏ phản hồi bộ lọc/phiên cũ, hỗ trợ tải lại
và tải thêm.

## Dashboard quản lý Mobile — 07/12/2026

VaiTro=2 qua Bearer JWT, kiểm tra tài khoản hiện hành mỗi request; cookie Web
không được dùng và các vai trò khác không kế thừa quyền. Theo phê duyệt,
các API mới chỉ đọc và dùng lại dịch vụ Dashboard/Inventory của Web.

| Method | Endpoint | Kết quả |
|---|---|---|
| GET | `/api/mobile/manager/dashboard/revenue?days=7` | `MANAGER_REVENUE`, items theo ngày, total chuỗi tiền, period; days nhận 7/30/90 |
| GET | `/api/mobile/manager/dashboard/summary?days=7` | `MANAGER_SUMMARY`: orders theo kỳ 7/30/90 ngày như Web, customers tổng tài khoản vai trò khách hàng, products tổng danh mục thuốc, period |
| GET | `/api/mobile/manager/inventory/low-stock` | `LOW_STOCK_LISTED`, items theo InventorySummarySchema, total/page/per_page/pages |
| GET | `/api/mobile/manager/inventory/expiring` | `EXPIRING_BATCHES_LISTED`, items theo ExpirySchema, total/page/per_page/pages, as_of, days=30, status=expiring |

Kho mặc định page=1/per_page=5 cho preview; danh sách đầy đủ dùng 20 dòng mỗi
trang, giới hạn per_page 1–50. Query lặp/lạ bị từ chối. Không có mutation.
Doanh thu giữ nguyên tiêu chí đơn 3/thanh toán 1, TongThanhToan theo NgayDat,
khoảng ngày tính theo giờ Việt Nam; ngày không có doanh thu có amount=0.
Kho thấp và lô còn tồn sắp hết hạn dùng nguyên quy tắc, cách sắp xếp của Web.
Hai danh sách kho Mobile bổ sung `HinhAnh` nullable theo MaThuoc, lấy ảnh cho cả
trang trong một truy vấn. Không đổi dữ liệu trả về của API kho Web.
Không đổi schema/migration. Mọi phản hồi no-store/CORS theo cơ chế Mobile.

Thanh dưới quản lý gồm Khuyến mãi – Dashboard – Tài khoản, mặc định Dashboard.
Biểu đồ Flutter không thêm dependency, có bảng doanh thu từng ngày để đọc chính
xác và hỗ trợ tiếp cận. Bảng mở từ dưới lên, mặc định 65% và tối đa 90% chiều cao,
có thể kéo/đóng, danh sách ngày cuộn độc lập. Tài khoản tái sử dụng màn hình chung.

### Khuyến mãi quản lý Mobile — 07/12/2026

API JWT role 2 dùng lại service/schema khuyến mãi Web theo phê duyệt, không đổi
database hoặc quy tắc giảm giá. Prefix `/api/mobile/manager`:

| Method | Đường dẫn | Kết quả |
|---|---|---|
| GET | `/promotions` | PROMOTIONS_LISTED, items/page/pages/total/as_of |
| POST | `/promotions` | PROMOTION_CREATED, promotion/as_of (201) |
| GET | `/promotions/{id}` | PROMOTION_FOUND, promotion/as_of |
| POST | `/promotions/{id}/update` | PROMOTION_UPDATED, promotion/as_of |
| GET | `/promotions/products` | PROMOTION_PRODUCTS, danh sách thuốc |
| GET | `/promotions/{id}/items` | PROMOTION_ITEMS_LISTED, thuốc đã chọn |
| GET | `/promotions/{id}/items/{productId}` | PROMOTION_ITEM_FOUND, item/as_of |
| POST | `/promotions/{id}/items` | PROMOTION_ITEM_CREATED (201) |
| POST | `/promotions/{id}/items/{productId}/update` | PROMOTION_ITEM_UPDATED |

Danh sách chương trình dùng page/per_page tối đa 50; thuốc dùng ProductQuerySchema,
thuốc đã chọn dùng page/per_page. Trạng thái dựa vào ngày máy chủ as_of: trước ngày
bắt đầu là sắp diễn ra, sau ngày kết thúc là hết hạn, còn lại đang diễn ra.
Danh sách quản lý sắp xếp trước phân trang: đang/sắp diễn ra chung một nhóm,
ngày bắt đầu gần ngày máy chủ nhất trước (khoảng cách tuyệt đối); đã kết thúc
luôn ở sau, ngày kết thúc mới nhất trước. Khi trùng, ngày bắt đầu rồi mã chương
trình giảm dần giúp thứ tự ổn định. Thứ tự danh sách quản lý Web giữ nguyên.

Chương trình gửi TenChuongTrinh/NgayBatDau/NgayKetThuc. Thuốc gửi LoaiGiamGia
(boolean, true là phần trăm), GiaTriGiam (number), SoLuong (integer); thêm mới gửi
MaThuoc. Phần trăm nguyên 1–100; tiền giảm tối đa hai chữ số thập phân; số lượng 0
được giữ theo nghiệp vụ Web. Không giới hạn quota theo tồn kho. Metadata bổ sung
HinhAnh, TongSoLuongTon, TonConHan, HanGanNhat; HSD gần nhất chỉ lấy lô còn tồn,
còn hạn theo ngày máy chủ. Không thay dữ liệu trả về của API Web.

Giao diện có vùng Chọn thuốc và Đã chọn; dấu cộng mở bottom sheet cấu hình.
Đọc lại cấu hình trước khi thêm/sửa. Không tự gửi lại mutation khi mất phản hồi;
người dùng đóng và tải lại để kiểm tra trước khi tiếp tục.

## Bán tại quầy cho nhân viên Mobile — 06/12/2026

Theo phê duyệt, tab Tạo đơn dùng lại `counter_order_service` qua JWT role 1;
không đổi database, quy tắc thanh toán hoặc API Web. Luồng gồm kiểm tra khách
theo SĐT (khách có tài khoản hiện xu, khách mới nhập tên), chọn thuốc/quy cách/
số lượng, chọn tiền mặt hoặc chuyển khoản. Nhận hàng luôn tại nhà thuốc.

Các endpoint dưới `/api/mobile/employee/counter`:

Tra cứu khách bổ sung `AnhDaiDien` nullable để hiển thị avatar thật trong thẻ
khách hàng. Icon xu tái sử dụng AccountCoin; điều hướng bước trước và giỏ kéo
lên chỉ thay đổi trình bày Mobile, không thay quy tắc giá/thanh toán.

| Method | Suffix | Kết quả |
|---|---|---|
| GET | `/customer?phone=...` | `COUNTER_CUSTOMER`: `SDT`, `exists`, `HoTen`, `SoXu` chuỗi |
| GET | `/products` | `COUNTER_PRODUCTS`: filters theo PublicProductQuerySchema; items, total, page, per_page |
| POST | `/quote` | `COUNTER_QUOTE`: CounterQuoteSchema; items, TongTien, TongThanhToan, SoXu, XuSuDung, XuSeCong |
| POST | rỗng | `COUNTER_CREATED`: CounterCreateSchema, order chi tiết |
| GET | `/pending` | `COUNTER_PENDING`: items theo danh sách đơn tại quầy đang chờ của Web |
| GET | `/<id>` | `COUNTER_ORDER`: order chi tiết |
| POST | `/<id>/complete` | JSON `{}`; `COUNTER_COMPLETED`, order |
| POST | `/<id>/payment` | JSON `{}`; `PAYMENT_LINK_CREATED`, ticket ngắn hạn, path `mobile/checkout/payment` |

Theo cập nhật ngày 06/12/2026, đơn tạo qua Mobile được ghi dấu nội bộ
`counter_request.auto_complete=true` trong snapshot hiện có. IPN SePay hợp lệ
hoàn thành những đơn tại quầy này ngay trong cùng giao dịch xác nhận thanh toán,
cộng xu một lần; không thay luồng đơn online hoặc đơn tại quầy Web.
Sau tạo đơn QR, app tự mở vé thanh toán và đọc lại trạng thái khi quay về.
Appbar dùng dấu cộng tạo đơn mới, bỏ hai nút điều hướng ở cuối kết quả.

Tiền mặt chỉ xác nhận tạo sau khi nhân viên đã thu tiền: dịch vụ Web hoàn thành
đơn trạng thái 3, thanh toán 1. Chuyển khoản tạo trạng thái 0, thanh toán 0;
callback máy chủ xác nhận thanh toán 1 và hoàn thành sang 3 cho đơn Mobile mới.
Đơn Web/đơn cũ vẫn dùng bước hoàn tất hiện có từ trạng thái 1.
Không tin query trả về từ cổng hoặc khai báo thanh toán của client.
Vé thanh toán dùng bridge Mobile hiện có, được cấp sau kiểm tra quyền nhân viên,
đơn tại quầy và chủ đơn thật; không đưa JWT vào URL.

Client giữ nguyên payload và UUID khi mất phản hồi tạo đơn; chỉ kiểm tra lại
bằng thao tác người dùng với cùng khóa chống trùng của Web. Bản nháp và kết quả
giữ trong shell nhân viên khi chuyển tab, xóa khi kết thúc phiên.
No-store, CORS và giới hạn JSON 16 KB dùng cấu hình Mobile hiện có.

## Đổi trả từng món cho nhân viên Mobile — 05/12/2026

Được phép bổ sung cổng JWT dùng lại `employee_return_service` của Web;
không đổi schema, xác thực, quy tắc tính tiền hoặc giao dịch tồn kho.

- `GET /api/mobile/employee/orders/<id>/returns`: `EMPLOYEE_RETURN_DETAIL`,
  `order` gồm thông tin đơn, `CanReturn`, `items`, `history`. Chỉ đơn 3 hoặc 5.
- Mỗi dòng có `MaChiTiet` dạng chuỗi, `SoLuong`, `DaTra`, `ConLai`,
  `TienSauGiam` dạng chuỗi khi dữ liệu đã được kiểm tra. Khi `CanReturn=false`,
  UI báo cần kiểm tra dữ liệu, không hiển thị các số lượng fallback như đã xác minh.
- `POST` cùng URL nhận `MaChiTiet`, `SoLuong` nguyên dương, `DaTra` nguyên
  không âm và `request_id` UUID. Dùng nguyên `ReturnOrderSchema` và dịch vụ Web.
  Trả `EMPLOYEE_RETURNED`, `order` mới nhất và `receipt`.
- Mỗi lần gửi trả một món; có thể trả một phần số lượng. Giá trị lần trả được tính
  bằng hiệu hai phần nguyên lũy kế trên `TienSauGiam / SoLuong` của dòng gốc.
  Backend kiểm tra lại snapshot và số lượng, ghi lịch sử, cập nhật trạng thái 5.
- `history` gồm `request_id`, `MaChiTiet`, `SoLuong`, `DaTra`, `amount` chuỗi,
  `actor`, `at` ISO. Mobile dùng lịch sử xác minh kết quả sau mất phản hồi;
  không tự gửi lại POST, khóa ghi khi kết quả chưa rõ.
- Lỗi nghiệp vụ giữ nguyên: `ORDER_NOT_RETURNABLE`, `ORDER_REFUND_REVIEW_REQUIRED`,
  `RETURN_QUANTITY_CHANGED`, `RETURN_REQUEST_CONFLICT`, `ORDER_NOT_FOUND`.
  JWT role 1, no-store, giới hạn JSON 16 KB và CORS dùng cơ chế Mobile hiện có.

## Nhắn tin Mobile cho khách hàng và dược sĩ — 01/12/2026

Các endpoint `/api/mobile/chat` chỉ nhận access JWT, kiểm tra tài khoản hiện tại
ở Backend. Cookie/CSRF Web không cấp quyền cho Mobile. Web giữ nguyên API và UI.
Các endpoint `/threads...` chỉ dành cho vai trò 1; các endpoint còn lại chỉ dành
cho vai trò 0. Vai trò 2 không kế thừa quyền. Dùng `Cache-Control: no-store`
và CORS Mobile hiện có; không đổi schema hoặc migration.

| Method | Đường dẫn sau `/api/mobile/chat` | Nội dung |
|---|---|---|
| GET | `/messages?before=<id>` | Lịch sử dược sĩ của chính khách; tối đa 50 tin, `items`, `has_more`, `thread` gần nhất |
| POST | `/messages` | Gửi tin khách vào cuộc trò chuyện đang mở; tạo lượt chờ mới nếu lượt cũ đã kết thúc |
| GET | `/ai/messages?before=<id>` | Lịch sử AI riêng của chính khách, tối đa 50 tin |
| POST | `/ai` | `text` (1–2000 ký tự), `request_id` UUID; trả `messages` đã lưu và thẻ sản phẩm từ danh mục thật |
| GET | `/unread` | Số tin dược sĩ chưa đọc của chính khách |
| POST | `/read` | `last_id` dạng chuỗi BIGINT; đánh dấu tin khách đã đọc |
| POST | `/images` | Multipart duy nhất trường `image`, JPEG/PNG/WebP tối đa 5 MB; trả `data.url` |
| GET | `/threads?search=...&page=1` | Hộp thư dược sĩ: lượt chờ chưa ai nhận và lượt đang được chính mình tư vấn; 20 lượt/trang |
| GET | `/threads/unread` | Số tin khách chưa đọc trong các lượt chờ hoặc lượt được giao cho dược sĩ hiện tại |
| GET/POST | `/threads/<id>/messages` | Đọc/gửi trong lượt có quyền truy cập; chỉ dược sĩ tiếp nhận mới được gửi |
| POST | `/threads/<id>/claim` | `{}`; khóa và tiếp nhận độc quyền bằng dịch vụ Web hiện có |
| POST | `/threads/<id>/finish` | `{}`; chỉ người đang tiếp nhận được kết thúc |
| POST | `/threads/<id>/read` | `last_id`; đánh dấu đã đọc trong lượt có quyền truy cập |
| POST | `/threads/<id>/images` | Cùng giới hạn ảnh; yêu cầu đã tiếp nhận |
| POST | `/offers/<message_id>/cart` | `{}`; thêm các dòng thẻ do dược sĩ gửi cho chính khách vào giỏ, định giá/kiểm tồn lại |
| POST | `/offers/<message_id>/quote` | `DoiDiem` boolean; báo giá Mobile `CHECKOUT_QUOTED` từ thẻ, không sửa giỏ |
| POST | `/offers/<message_id>/checkout` | Các trường đặt hàng Mobile và `request_id`, không nhận `MaDonGia`; trả `ORDER_CREATED` |

Các phản hồi chat dùng `code=CHAT_OK`. ID tin/lượt dạng chuỗi BIGINT. Tin gửi
dùng `request_id` UUID và `kind`: `text` với `text` (1–4000 ký tự), `image` với
URL đã upload, hoặc `offer` với các dòng `MaThuoc`, `MaDonGia`, `SoLuong`.
Khách không được phát hành `offer`; AI không cấp quyền mua thuốc cần tư vấn.
Dược sĩ chọn tối đa 30 đơn vị trong một thẻ. Tên/ảnh/giá luôn lấy từ Backend.

AI dùng cùng cấu hình và dịch vụ Web: lưu vào `TinNhan`/`NoiDungTinNhan`, phân
loại hội thoại AI riêng và lưu cặp hỏi/đáp cùng giao dịch. Không gửi ảnh cho AI.
Lịch sử AI không xuất hiện trong hộp thư dược sĩ. Thẻ AI chỉ mở chi tiết sản phẩm.
Thẻ dược sĩ có thêm giỏ và Mua ngay; Mua ngay dùng quy trình xác nhận đơn, kiểm
giá/ưu đãi/tồn kho/quyền tư vấn và phục hồi theo request ID của Mobile. Mã thẻ
được đưa vào fingerprint để không tái sử dụng cùng request cho thẻ khác.

Mobile polling 5 giây ở tiền cảnh; dừng khi rời màn/ứng dụng hoặc mất phiên.
Phản hồi phiên/kênh cũ không được ghi vào màn mới. Không tự POST lại khi timeout.
Gửi lại tin theo lựa chọn người dùng giữ nguyên UUID và nội dung để Backend chống
trùng. Gửi ảnh phải upload thành công trước khi lưu tin. Nếu thêm giỏ mất phản hồi,
yêu cầu kiểm tra giỏ và khóa thao tác thẻ trong khung chat hiện tại.
