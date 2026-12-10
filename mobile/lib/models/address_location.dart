// address_location.dart — Model tỉnh thành, phường xã và kiểm tra phản hồi danh mục địa chỉ.
// Danh mục địa giới công khai; không chứa địa chỉ hoặc dữ liệu cá nhân.
/// Model AddressLocation dùng cho model tỉnh thành, phường xã và kiểm tra phản hồi danh mục địa chỉ.
class AddressLocation {
  /// Khởi tạo AddressLocation với các dữ liệu và phụ thuộc được truyền vào.
  const AddressLocation(this.code, this.name);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int code;
  final String name;

  /// parse: Kiểm tra cấu trúc phản hồi và chuyển sang dữ liệu có kiểu.
  static List<AddressLocation> parse(Object? value, {int? province}) {
    if (value is! List || value.isEmpty) throw const FormatException();
    final codes = <int>{};
    return value
        .map((item) {
          if (item is! Map || item['code'] is! int || item['name'] is! String) {
            throw const FormatException();
          }
          final code = item['code'] as int,
              name = (item['name'] as String).trim();
          if (code < 1 ||
              !codes.add(code) ||
              name.isEmpty ||
              name.length > 255 ||
              name.runes.any((c) => c < 32) ||
              (province != null && item['province_code'] != province)) {
            throw const FormatException();
          }
          return AddressLocation(code, name);
        })
        .toList(growable: false);
  }
}
