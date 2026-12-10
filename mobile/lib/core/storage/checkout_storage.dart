// checkout_storage.dart — Lưu và khôi phục yêu cầu đặt hàng đang chờ đối soát.
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session_storage.dart';

// Chỉ lưu mã yêu cầu theo tài khoản để khôi phục khi mất phản hồi; không lưu JWT/địa chỉ/ghi chú.
/// Lớp CheckoutStorage phục vụ lưu và khôi phục yêu cầu đặt hàng đang chờ đối soát.
class CheckoutStorage {
  /// Khởi tạo CheckoutStorage với các dữ liệu và phụ thuộc được truyền vào.
  const CheckoutStorage(this.store, this.userId);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final TokenStore store;
  final int userId;

  /// read: Đọc dữ liệu theo khóa hoặc tham số của thành phần.
  Future<String?> read() async {
    final raw = await store.read();
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) throw const FormatException();
    final value = data['$userId'];
    if (value == null) return null;
    if (value is! String || !RegExp(r'^[a-f0-9-]{36}$').hasMatch(value)) {
      throw const FormatException();
    }
    return value;
  }

  /// save: Kiểm tra dữ liệu và lưu thay đổi, đồng thời quản lý trạng thái chờ và lỗi.
  Future<void> save(String? id) async {
    final raw = await store.read();
    final data = raw == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (id == null) {
      data.remove('$userId');
    } else {
      data['$userId'] = id;
    }
    await store.write(jsonEncode(data));
  }
}

/// Lớp CheckoutTokenStore phục vụ lưu và khôi phục yêu cầu đặt hàng đang chờ đối soát.
class CheckoutTokenStore implements TokenStore {
  /// Khởi tạo CheckoutTokenStore với các dữ liệu và phụ thuộc được truyền vào.
  CheckoutTokenStore(String baseUrl)
    : key = 'lanyen.checkout-request.v1.${Uri.encodeComponent(baseUrl)}';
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
