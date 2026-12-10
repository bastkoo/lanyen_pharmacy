// auth_controller.dart — Quản lý phiên JWT, luồng OTP, đăng ký và đăng xuất.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/auth_session.dart';
import '../../models/session_user.dart';
import '../../core/storage/guest_cart_storage.dart';
import '../../core/storage/checkout_storage.dart';
import '../../core/storage/session_storage.dart';

/// Các giá trị trạng thái hoặc lựa chọn dùng cho quản lý phiên JWT, luồng OTP, đăng ký và đăng xuất.
enum AuthStage { checking, sessionError, phone, otp, profile, authenticated }

// State đăng nhập chỉ tin user đã được Backend xác thực, không chọn vai trò cục bộ.
/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho quản lý phiên JWT, luồng OTP, đăng ký và đăng xuất.
class AuthController extends ChangeNotifier {
  /// Khởi tạo AuthController với các dữ liệu và phụ thuộc được truyền vào.
  AuthController({
    required this.api,
    DateTime Function()? now,
    GuestCartStorage? guestCart,
    TokenStore? checkoutStore,
  }) : guestCart = guestCart ?? GuestCartStorage.local(api.client.baseUrl),
       checkoutStore = checkoutStore ?? CheckoutTokenStore(api.client.baseUrl),
       _now = now ?? DateTime.now;
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi api;
  final GuestCartStorage guestCart;
  final TokenStore checkoutStore;
  final DateTime Function() _now;
  AuthStage stage = AuthStage.checking;
  SessionUser? user;
  // Phản hồi hồ sơ chỉ được áp dụng cho chính phiên đang tồn tại, không khôi phục phiên đã thoát.
  /// acceptProfile: Đồng bộ hồ sơ người dùng sau khi cập nhật thành công.
  bool acceptProfile(SessionUser value) {
    if (_disposed || stage != AuthStage.authenticated || user?.id != value.id) {
      return false;
    }
    user = value;
    _notify();
    return true;
  }

  bool busy = false;
  String? error;
  String phone = '';
  String? _challenge;

  /// challenge: Lấy thông tin thử thách OTP hiện có của luồng xác thực.
  String? get challenge => _challenge;
  String? _registrationToken;
  DateTime? _expiresAt;
  DateTime? _retryAt;
  Timer? _timer;
  bool _disposed = false;

  /// _remaining: Tính thời gian còn lại tới hạn của một bước xác thực.
  int _remaining(DateTime? deadline) => deadline == null
      ? 0
      : ((deadline.difference(_now()).inMilliseconds / 1000).ceil()).clamp(
          0,
          86400,
        );

  /// otpRemaining: Lấy thời gian OTP còn hiệu lực để cập nhật đếm ngược.
  int get otpRemaining => _remaining(_expiresAt);

  /// resendRemaining: Lấy thời gian cần chờ trước khi yêu cầu gửi lại OTP.
  int get resendRemaining => _remaining(_retryAt);

  /// validatePhone: Kiểm tra và chuẩn hóa số điện thoại trước khi yêu cầu OTP.
  static String? validatePhone(String? value) {
    final phone = (value ?? '').trim().replaceAll(RegExp(r'[\s().-]'), '');
    return RegExp(r'^(0|\+84)[35789][0-9]{8}$').hasMatch(phone)
        ? null
        : 'Nhập số điện thoại Việt Nam hợp lệ, ví dụ 09xxxxxxxx.';
  }

  /// validateOtp: Kiểm tra mã OTP đáp ứng định dạng yêu cầu.
  static String? validateOtp(String? value) =>
      RegExp(r'^[0-9]{6}$').hasMatch(value ?? '')
      ? null
      : 'Vui lòng nhập đủ 6 chữ số.';

  /// validateName: Kiểm tra tên khách hàng trước khi hoàn tất đăng ký.
  static String? validateName(String? value) {
    final name = (value ?? '').trim();
    return name.isEmpty || name.length > 255 || name.runes.any((v) => v < 32)
        ? 'Vui lòng nhập họ và tên hợp lệ, tối đa 255 ký tự.'
        : null;
  }

  /// _notify: Thông báo trạng thái xác thực mới cho các thành phần lắng nghe.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// restoreSession: Khôi phục token đã lưu và đối chiếu tài khoản với Backend.
  Future<void> restoreSession({bool background = false}) async {
    if (busy) return;
    // Mở bộ chọn ảnh hoặc chuyển ứng dụng cũng phát sinh resumed. Giữ nguyên
    // trang đã xác thực trong lúc kiểm tra; chỉ thay trạng thái khi có kết quả.
    if (!background || stage != AuthStage.authenticated || user == null) {
      stage = AuthStage.checking;
    }
    await _perform(() async {
      try {
        final restored = await api.restoreSession();
        if (_disposed) return;
        user = restored;
        stage = restored == null ? AuthStage.phone : AuthStage.authenticated;
      } on ApiException catch (failure) {
        if (_disposed) return;
        stage = failure.status == 401 || failure.status == 403
            ? AuthStage.phone
            : AuthStage.sessionError;
        if (stage == AuthStage.phone) user = null;
        rethrow;
      }
    });
  }

  /// requestOtp: Yêu cầu OTP và cập nhật thử thách xác minh, thời hạn gửi lại.
  Future<void> requestOtp(String value) async {
    if (busy || (stage != AuthStage.phone && stage != AuthStage.otp)) return;
    final validation = validatePhone(value);
    if (validation != null) {
      error = validation;
      _notify();
      return;
    }
    if (stage == AuthStage.otp && resendRemaining > 0) return;
    await _perform(() async {
      final delivery = await api.requestOtp(value.trim());
      if (_disposed) return;
      phone = value.trim();
      _challenge = delivery.challengeToken;
      _registrationToken = null;
      _expiresAt = _now().add(Duration(seconds: delivery.expiresIn));
      _retryAt = _now().add(Duration(seconds: delivery.retryAfter));
      stage = AuthStage.otp;
      _startTimer();
    });
  }

  /// verifyOtp: Xác minh mã OTP rồi chuyển sang đăng nhập hoặc bổ sung hồ sơ.
  Future<void> verifyOtp(String otp) async {
    if (busy || stage != AuthStage.otp || _challenge == null) return;
    final validation = validateOtp(otp);
    if (validation != null) {
      error = validation;
      _notify();
      return;
    }
    if (otpRemaining == 0) {
      error = 'Mã đã hết hạn. Vui lòng gửi lại mã xác thực.';
      _notify();
      return;
    }
    await _perform(() async {
      final result = await api.verifyOtp(_challenge!, otp);
      if (_disposed) return;
      _apply(result);
    });
  }

  /// register: Hoàn tất đăng ký từ token xác minh và tên khách hàng.
  Future<void> register(String name) async {
    if (busy || stage != AuthStage.profile || _registrationToken == null) {
      return;
    }
    final validation = validateName(name);
    if (validation != null) {
      error = validation;
      _notify();
      return;
    }
    await _perform(() async {
      final result = await api.register(_registrationToken!, name.trim());
      if (_disposed) return;
      _apply(result);
    });
  }

  /// _apply: Áp dụng kết quả xác thực vào trạng thái phiên của controller.
  void _apply(AuthResult result) {
    _timer?.cancel();
    if (result.user != null && result.tokens != null) {
      user = result.user;
      stage = AuthStage.authenticated;
      _challenge = null;
      _registrationToken = null;
      phone = '';
    } else if (result.registrationToken != null) {
      _registrationToken = result.registrationToken;
      _challenge = null;
      stage = AuthStage.profile;
    }
  }

  /// logout: Kết thúc phiên trên Backend và dọn trạng thái đăng nhập cục bộ.
  Future<void> logout() async {
    if (busy || user == null) return;
    await _perform(() async {
      await api.logout();
      if (_disposed) return;
      user = null;
      _reset();
    });
  }

  /// changePhone: Quay lại bước số điện thoại và xóa trạng thái xác minh không còn phù hợp.
  void changePhone() {
    if (busy) return;
    _reset();
    _notify();
  }

  /// _reset: Đưa luồng xác thực về trạng thái ban đầu.
  void _reset() {
    _timer?.cancel();
    _challenge = null;
    _registrationToken = null;
    _expiresAt = null;
    _retryAt = null;
    stage = AuthStage.phone;
    error = null;
  }

  /// _startTimer: Khởi động lịch cập nhật thời gian chờ OTP và gửi lại mã.
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed ||
          stage != AuthStage.otp ||
          (otpRemaining == 0 && resendRemaining == 0)) {
        timer.cancel();
      }
      _notify();
    });
  }

  /// _perform: Bao thao tác xác thực bằng trạng thái đang xử lý và chuyển lỗi an toàn.
  Future<void> _perform(Future<void> Function() work) async {
    if (_disposed || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await work();
    } on ApiException catch (failure) {
      if (_disposed) return;
      if (failure.code == 'OTP_EXPIRED' ||
          failure.code == 'OTP_ATTEMPTS_EXCEEDED') {
        _expiresAt = _now();
        _retryAt = _now();
      }
      if (failure.code == 'VERIFICATION_EXPIRED' ||
          (failure.code == 'TOKEN_EXPIRED' &&
              (stage == AuthStage.profile || stage == AuthStage.otp))) {
        _reset();
      }
      error = errorMessage(failure);
    } on Exception {
      if (!_disposed) error = 'Không thể hoàn tất đăng nhập. Vui lòng thử lại.';
    } finally {
      if (!_disposed) {
        busy = false;
        _notify();
      }
    }
  }

  /// errorMessage: Chuyển mã lỗi thành thông báo tiếng Việt phù hợp.
  static String errorMessage(ApiException failure) => switch (failure.code) {
    'INVALID_PHONE' => 'Số điện thoại chưa hợp lệ. Vui lòng kiểm tra lại.',
    'OTP_INVALID' => 'Mã xác thực chưa đúng. Vui lòng kiểm tra và nhập lại.',
    'OTP_EXPIRED' => 'Mã đã hết hạn. Vui lòng gửi lại mã xác thực.',
    'OTP_ATTEMPTS_EXCEEDED' =>
      'Bạn đã nhập sai quá số lần cho phép. Vui lòng gửi lại mã.',
    'RATE_LIMITED' => 'Bạn thao tác quá nhiều lần. Vui lòng thử lại sau.',
    'VERIFICATION_EXPIRED' ||
    'TOKEN_EXPIRED' => 'Phiên xác thực đã hết hạn. Vui lòng xác thực lại.',
    'ACCOUNT_LOCKED' => 'Tài khoản đã bị khóa. Vui lòng liên hệ nhà thuốc.',
    'FORBIDDEN' => 'Tài khoản chưa có quyền truy cập ứng dụng.',
    'AUTH_UNAVAILABLE' =>
      'Dịch vụ xác thực chưa sẵn sàng. Vui lòng thử lại sau.',
    'DATABASE_UNAVAILABLE' =>
      'Chưa thể kiểm tra tài khoản. Vui lòng thử lại sau.',
    'UNAUTHENTICATED' || 'INVALID_TOKEN' =>
      'Phiên đăng nhập không còn hợp lệ. Vui lòng đăng nhập lại.',
    _ => failure.message,
  };

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
