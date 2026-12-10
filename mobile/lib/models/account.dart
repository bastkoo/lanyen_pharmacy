// account.dart — Model tổng hợp thông tin tài khoản từ phản hồi Backend.
import 'customer_cart.dart';
import 'session_user.dart';

/// Model AccountSummary dùng cho model tổng hợp thông tin tài khoản từ phản hồi Backend.
class AccountSummary {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo AccountSummary theo cấu trúc model.
  AccountSummary.fromJson(Map<String, dynamic> data)
    : user = SessionUser.fromJson(_record(data['user'])),
      balance = cartMoney(data['balance']) ?? (throw const FormatException()) {
    if (data['code'] != 'ACCOUNT_READ') throw const FormatException();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final SessionUser user;
  final BigInt balance;
}

/// _record: Yêu cầu giá trị đầu vào là một đối tượng JSON hợp lệ.
Map<String, dynamic> _record(dynamic value) =>
    value is Map<String, dynamic> ? value : (throw const FormatException());
