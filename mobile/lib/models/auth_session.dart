// auth_session.dart — Model cặp JWT, thời hạn OTP và kết quả xác thực.
import 'session_user.dart';

// Token là thông tin nhạy cảm, không đưa vào toString hoặc log.
/// Model TokenPair dùng cho model cặp JWT, thời hạn OTP và kết quả xác thực.
class TokenPair {
  /// Khởi tạo TokenPair với các dữ liệu và phụ thuộc được truyền vào.
  const TokenPair(this.accessToken, this.refreshToken);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String accessToken;
  final String refreshToken;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo TokenPair theo cấu trúc model.
  factory TokenPair.fromJson(Map<String, dynamic> json) {
    final access = json['access_token'];
    final refresh = json['refresh_token'];
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      throw const FormatException('Token không hợp lệ.');
    }
    return TokenPair(access, refresh);
  }

  /// toJson: Chuyển đối tượng sang JSON theo contract đang dùng.
  Map<String, String> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
  };
}

/// Model OtpDelivery dùng cho model cặp JWT, thời hạn OTP và kết quả xác thực.
class OtpDelivery {
  /// Khởi tạo OtpDelivery với các dữ liệu và phụ thuộc được truyền vào.
  const OtpDelivery(this.challengeToken, this.expiresIn, this.retryAfter);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String challengeToken;
  final int expiresIn;
  final int retryAfter;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo OtpDelivery theo cấu trúc model.
  factory OtpDelivery.fromJson(Map<String, dynamic> json) {
    if (json['code'] != 'OTP_SENT' ||
        json['challenge_token'] is! String ||
        (json['challenge_token'] as String).isEmpty ||
        json['expires_in'] is! int ||
        (json['expires_in'] as int) < 1 ||
        json['retry_after'] is! int ||
        (json['retry_after'] as int) < 0) {
      throw const FormatException('Phản hồi OTP không hợp lệ.');
    }
    return OtpDelivery(
      json['challenge_token'] as String,
      json['expires_in'] as int,
      json['retry_after'] as int,
    );
  }
}

/// Model AuthResult dùng cho model cặp JWT, thời hạn OTP và kết quả xác thực.
class AuthResult {
  /// Khởi tạo AuthResult với các dữ liệu và phụ thuộc được truyền vào.
  const AuthResult({this.user, this.tokens, this.registrationToken});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final SessionUser? user;
  final TokenPair? tokens;
  final String? registrationToken;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo AuthResult theo cấu trúc model.
  factory AuthResult.fromJson(Map<String, dynamic> json) {
    if (json['code'] == 'PROFILE_REQUIRED' &&
        json['registration_token'] is String &&
        (json['registration_token'] as String).isNotEmpty) {
      return AuthResult(
        registrationToken: json['registration_token'] as String,
      );
    }
    if (json['code'] != 'AUTHENTICATED' ||
        json['token_type'] != 'Bearer' ||
        json['user'] is! Map<String, dynamic>) {
      throw const FormatException('Kết quả xác thực không hợp lệ.');
    }
    return AuthResult(
      user: SessionUser.fromJson(json['user'] as Map<String, dynamic>),
      tokens: TokenPair.fromJson(json),
    );
  }
}
