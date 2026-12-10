// app_roles.dart — Các vai trò khách hàng, nhân viên và quản lý theo Backend.
// Giá trị trùng VaiTro của Backend; không suy ra thứ bậc quyền.
/// Các giá trị trạng thái hoặc lựa chọn dùng cho các vai trò khách hàng, nhân viên và quản lý theo Backend.
enum AppRole {
  customer(0, 'Khách hàng'),
  employee(1, 'Nhân viên'),
  manager(2, 'Quản lý');

  /// Khởi tạo AppRole với các dữ liệu và phụ thuộc được truyền vào.
  const AppRole(this.value, this.label);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int value;
  final String label;

  /// fromValue: Chuyển giá trị vai trò từ Backend sang enum được ứng dụng hỗ trợ.
  static AppRole? fromValue(Object? value) {
    for (final role in values) {
      if (value is int && role.value == value) return role;
    }
    return null;
  }
}
