// session_storage.dart — Lưu phiên JWT theo nền tảng: bộ nhớ cho Web, vùng bảo mật cho native.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/auth_session.dart';

// Web chỉ giữ token trong RAM; không dùng localStorage/cookie cho JWT.
/// Hợp đồng đọc, ghi và xóa token theo nền tảng.
abstract interface class TokenStore {
  /// read: Đọc dữ liệu theo khóa hoặc tham số của thành phần.
  Future<String?> read();

  /// write: Ghi dữ liệu theo định dạng lưu trữ hoặc quy trình của thành phần.
  Future<void> write(String value);

  /// clear: Xóa dữ liệu tạm hoặc dữ liệu lưu trữ thuộc đối tượng.
  Future<void> clear();
}

/// Giữ token trong RAM cho Web, không dùng cookie hay localStorage cho JWT.
class MemoryTokenStore implements TokenStore {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  String? _value;

  /// read: Đọc dữ liệu theo khóa hoặc tham số của thành phần.
  @override
  Future<String?> read() async => _value;

  /// write: Ghi dữ liệu theo định dạng lưu trữ hoặc quy trình của thành phần.
  @override
  Future<void> write(String value) async => _value = value;

  /// clear: Xóa dữ liệu tạm hoặc dữ liệu lưu trữ thuộc đối tượng.
  @override
  Future<void> clear() async => _value = null;
}

// Android Keystore/iOS Keychain qua plugin; không lưu OTP hoặc họ tên.
/// Lưu token bằng vùng bảo mật của hệ điều hành native.
class SecureTokenStore implements TokenStore {
  /// Khởi tạo SecureTokenStore với các dữ liệu và phụ thuộc được truyền vào.
  SecureTokenStore(String apiBaseUrl)
    : _key = 'lanyen.mobile.jwt.${Uri.encodeComponent(apiBaseUrl)}';
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String _key;
  final _storage = const FlutterSecureStorage();

  /// read: Đọc dữ liệu theo khóa hoặc tham số của thành phần.
  @override
  Future<String?> read() => _storage.read(key: _key);

  /// write: Ghi dữ liệu theo định dạng lưu trữ hoặc quy trình của thành phần.
  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);

  /// clear: Xóa dữ liệu tạm hoặc dữ liệu lưu trữ thuộc đối tượng.
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// Quản lý token đang dùng và đồng bộ với TokenStore.
class SessionStorage {
  /// Khởi tạo SessionStorage với các dữ liệu và phụ thuộc được truyền vào.
  SessionStorage({TokenStore? store}) : _store = store ?? MemoryTokenStore();

  /// Khởi tạo SessionStorage.forPlatform với các dữ liệu và phụ thuộc được truyền vào.
  factory SessionStorage.forPlatform(String baseUrl) => SessionStorage(
    store: kIsWeb ? MemoryTokenStore() : SecureTokenStore(baseUrl),
  );
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final TokenStore _store;
  TokenPair? _tokens;

  /// tokens: Lấy cặp JWT hiện đang giữ trong bộ nhớ của phiên.
  TokenPair? get tokens => _tokens;

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() async {
    final value = await _store.read();
    if (value == null) return;
    try {
      final json = jsonDecode(value);
      if (json is! Map<String, dynamic>) throw const FormatException();
      _tokens = TokenPair.fromJson(json);
    } on FormatException {
      await clear();
    }
  }

  /// save: Kiểm tra dữ liệu và lưu thay đổi, đồng thời quản lý trạng thái chờ và lỗi.
  Future<void> save(TokenPair tokens) async {
    await _store.write(jsonEncode(tokens.toJson()));
    _tokens = tokens;
  }

  /// clear: Xóa dữ liệu tạm hoặc dữ liệu lưu trữ thuộc đối tượng.
  Future<void> clear() async {
    _tokens = null;
    await _store.clear();
  }
}
