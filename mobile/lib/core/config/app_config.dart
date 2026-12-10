// app_config.dart — Cấu hình biên dịch, URL Backend và thời gian chờ yêu cầu.
// Cấu hình công khai khi biên dịch; tuyệt đối không chứa secret.
/// Lớp AppConfig phục vụ cấu hình biên dịch, URL Backend và thời gian chờ yêu cầu.
abstract final class AppConfig {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const requestTimeout = Duration(seconds: 20);

  /// parseApiBaseUrl: Kiểm tra URL gốc Backend đúng định dạng /api và chuẩn hóa dấu gạch cuối.
  static Uri parseApiBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.path.replaceAll(RegExp(r'/+$'), '') != '/api') {
      throw const FormatException(
        'API_BASE_URL phải là URL gốc có prefix /api.',
      );
    }
    return uri.replace(path: '/api/');
  }
}
