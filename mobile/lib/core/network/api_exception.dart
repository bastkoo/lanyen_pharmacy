// api_exception.dart — Phân loại lỗi API và thông báo an toàn cho giao diện.
/// Các giá trị trạng thái hoặc lựa chọn dùng cho phân loại lỗi API và thông báo an toàn cho giao diện.
enum ApiFailure {
  configuration,
  connection,
  timeout,
  response,
  authentication,
  forbidden,
  server,
  storage,
}

// Không đưa raw body, cookie hoặc lỗi nội bộ lên UI.
/// Lỗi có phân loại, mã Backend và trạng thái HTTP để controller xử lý.
class ApiException implements Exception {
  /// Khởi tạo ApiException với các dữ liệu và phụ thuộc được truyền vào.
  const ApiException(this.failure, {this.status, this.code});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ApiFailure failure;
  final int? status;
  final String? code;

  /// message: Lấy thông báo phù hợp với loại lỗi để hiển thị cho người dùng.
  String get message => switch (failure) {
    ApiFailure.storage =>
      'Không thể truy cập nơi lưu phiên an toàn. Vui lòng thử lại.',
    ApiFailure.configuration => 'Chưa thể kết nối dịch vụ đăng nhập. Vui lòng kiểm tra cấu hình khi chạy ứng dụng.',
    ApiFailure.connection => 'Không thể kết nối đến máy chủ.',
    ApiFailure.timeout => 'Kết nối quá thời gian chờ.',
    ApiFailure.authentication => 'Vui lòng xác thực lại phiên đăng nhập.',
    ApiFailure.forbidden => 'Không thể thực hiện yêu cầu với quyền hiện tại.',
    ApiFailure.server => 'Máy chủ đang gặp sự cố.',
    ApiFailure.response => 'Phản hồi không hợp lệ.',
  };

  /// toString: Tạo biểu diễn chuỗi của đối tượng để mô tả kết quả hoặc lỗi.
  @override
  String toString() => 'ApiException(${failure.name}, status: $status)';
}
