// app_preferences.dart — Lưu tùy chọn giao diện, Theme và cỡ chữ người dùng.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Các giá trị trạng thái hoặc lựa chọn dùng cho lưu tùy chọn giao diện, Theme và cỡ chữ người dùng.
enum AppTextSize {
  small('Nhỏ', .9),
  medium('Vừa', 1),
  large('Lớn', 1.15);

  /// Khởi tạo AppTextSize với các dữ liệu và phụ thuộc được truyền vào.
  const AppTextSize(this.label, this.factor);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final double factor;
}

// Cài đặt trên thiết bị, dùng chung cho mọi vai trò và độc lập với phiên JWT.
/// Lớp AppPreferences phục vụ lưu tùy chọn giao diện, Theme và cỡ chữ người dùng.
class AppPreferences extends ChangeNotifier {
  /// Khởi tạo AppPreferences với các dữ liệu và phụ thuộc được truyền vào.
  AppPreferences({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final FlutterSecureStorage _storage;
  static const _key = 'lanyen.appearance.v1';
  AppTextSize textSize = AppTextSize.medium;
  bool dark = false, saving = false;
  String? error;
  bool _disposed = false;
  int _version = 0;

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() async {
    final version = _version;
    try {
      final raw = await _storage.read(key: _key);
      if (_disposed || version != _version || raw == null) return;
      final data = jsonDecode(raw);
      if (data is! Map) throw const FormatException();
      textSize =
          AppTextSize.values
              .where((size) => size.name == data['size'])
              .firstOrNull ??
          AppTextSize.medium;
      dark = data['dark'] == true;
    } catch (_) {
      if (_disposed || version != _version) return;
      error = 'Chưa thể đọc cài đặt trên thiết bị. Bạn có thể chọn và lưu lại.';
    }
    if (!_disposed) notifyListeners();
  }

  /// update: Cập nhật tùy chọn Theme hoặc cỡ chữ, lưu và thông báo thành phần lắng nghe.
  Future<void> update({AppTextSize? size, bool? darkMode}) async {
    if (saving || _disposed) return;
    _version++;
    final nextSize = size ?? textSize;
    final nextDark = darkMode ?? dark;
    saving = true;
    error = null;
    notifyListeners();
    try {
      await _storage.write(
        key: _key,
        value: jsonEncode({'size': nextSize.name, 'dark': nextDark}),
      );
      if (_disposed) return;
      textSize = nextSize;
      dark = nextDark;
    } catch (_) {
      if (_disposed) return;
      error = 'Chưa thể lưu cài đặt trên thiết bị. Vui lòng thử lại.';
    } finally {
      saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Lớp AppPreferencesScope phục vụ lưu tùy chọn giao diện, Theme và cỡ chữ người dùng.
class AppPreferencesScope extends InheritedNotifier<AppPreferences> {
  /// Khởi tạo AppPreferencesScope với các dữ liệu và phụ thuộc được truyền vào.
  const AppPreferencesScope({
    super.key,
    required AppPreferences preferences,
    required super.child,
  }) : super(notifier: preferences);

  /// of: Đọc cấu hình tùy chọn gần nhất trong cây widget.
  static AppPreferences of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppPreferencesScope>()!
      .notifier!;
}

// Nhân mức chữ của app với TextScaler hệ thống, giữ hỗ trợ phóng chữ của máy.
/// Lớp AppTextScaler phục vụ lưu tùy chọn giao diện, Theme và cỡ chữ người dùng.
class AppTextScaler extends TextScaler {
  /// Khởi tạo AppTextScaler với các dữ liệu và phụ thuộc được truyền vào.
  const AppTextScaler(this.system, this.factor);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final TextScaler system;
  final double factor;

  /// scale: Áp dụng hệ số cỡ chữ đã chọn lên kích thước chữ.
  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;

  /// textScaleFactor: Lấy hệ số cỡ chữ dùng cho cơ chế text scaling.
  @override
  double get textScaleFactor => scale(16) / 16;
}
