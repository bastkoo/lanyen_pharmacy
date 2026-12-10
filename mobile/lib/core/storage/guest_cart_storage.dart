// guest_cart_storage.dart — Lưu giỏ khách và mã đồng bộ để hợp nhất vào tài khoản.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session_storage.dart';

// Chỉ lưu giỏ khách; Web dùng localStorage của plugin, native dùng kho cục bộ.
// JWT Web vẫn chỉ nằm trong RAM, không dùng kho này.
/// Lớp GuestCartStorage phục vụ lưu giỏ khách và mã đồng bộ để hợp nhất vào tài khoản.
class GuestCartStorage {
  /// Khởi tạo GuestCartStorage với các dữ liệu và phụ thuộc được truyền vào.
  GuestCartStorage(this.store);

  /// Khởi tạo GuestCartStorage.local với các dữ liệu và phụ thuộc được truyền vào.
  factory GuestCartStorage.local(String baseUrl) =>
      GuestCartStorage(_LocalCartStore(baseUrl));
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final TokenStore store;

  /// read: Đọc dữ liệu theo khóa hoặc tham số của thành phần.
  Future<Map<String, dynamic>> read() async {
    final raw = await store.read();
    if (raw == null) return {'items': <dynamic>[]};
    final value = jsonDecode(raw);
    if (value is! Map<String, dynamic> || value['items'] is! List) {
      throw const FormatException('Giỏ cục bộ không hợp lệ');
    }
    return value;
  }

  /// save: Kiểm tra dữ liệu và lưu thay đổi, đồng thời quản lý trạng thái chờ và lỗi.
  Future<void> save(Map<String, dynamic> value) =>
      (value['items'] as List).isEmpty && value['pending'] == null
      ? store.clear()
      : store.write(jsonEncode(value));

  /// newId: Tạo mã nhận diện cho lượt đồng bộ giỏ khách.
  static String newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

/// Lớp _LocalCartStore phục vụ lưu giỏ khách và mã đồng bộ để hợp nhất vào tài khoản.
class _LocalCartStore implements TokenStore {
  /// Khởi tạo _LocalCartStore với các dữ liệu và phụ thuộc được truyền vào.
  _LocalCartStore(String baseUrl)
    : key = 'lanyen.guest-cart.v1.${Uri.encodeComponent(baseUrl)}';
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String key;
  final storage = const FlutterSecureStorage();

  /// read: Đọc dữ liệu theo khóa hoặc tham số của thành phần.
  @override
  Future<String?> read() => storage.read(key: key);

  /// write: Ghi dữ liệu theo định dạng lưu trữ hoặc quy trình của thành phần.
  @override
  Future<void> write(String value) => storage.write(key: key, value: value);

  /// clear: Xóa dữ liệu tạm hoặc dữ liệu lưu trữ thuộc đối tượng.
  @override
  Future<void> clear() => storage.delete(key: key);
}
