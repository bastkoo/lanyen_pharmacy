// session_user.dart — Model người dùng hiện tại và định dạng số điện thoại hiển thị.
import '../core/constants/app_roles.dart';

// Chỉ đọc các trường cần cho nền tảng từ UserSchema thực tế của Flask.
/// Model SessionUser dùng cho model người dùng hiện tại và định dạng số điện thoại hiển thị.
class SessionUser {
  /// Khởi tạo SessionUser với các dữ liệu và phụ thuộc được truyền vào.
  const SessionUser({
    required this.id,
    required this.name,
    required this.role,
    this.phone = '',
    this.avatar,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id;
  final String name;
  final AppRole role;
  final String phone;
  final String? avatar;

  /// displayPhone: Định dạng số điện thoại Việt Nam để hiển thị cho người dùng.
  String get displayPhone =>
      phone.startsWith('+84') ? '0${phone.substring(3)}' : phone;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo SessionUser theo cấu trúc model.
  factory SessionUser.fromJson(Map<String, dynamic> json) {
    final role = AppRole.fromValue(json['VaiTro']);
    if (json['MaNguoiDung'] is! int ||
        json['HoTen'] is! String ||
        (json['HoTen'] as String).trim().isEmpty ||
        role == null ||
        json['TrangThai'] != false) {
      throw const FormatException('Thông tin phiên không hợp lệ.');
    }
    return SessionUser(
      id: json['MaNguoiDung'] as int,
      name: json['HoTen'] as String,
      role: role,
      phone: json['SDT'] is String ? json['SDT'] as String : '',
      avatar: json['AnhDaiDien'] is String
          ? json['AnhDaiDien'] as String
          : null,
    );
  }
}
