import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppTextSize {
  small('Nhỏ', .9),
  medium('Vừa', 1),
  large('Lớn', 1.15);

  const AppTextSize(this.label, this.factor);
  final String label;
  final double factor;
}

// Cài đặt trên thiết bị, dùng chung cho mọi vai trò và độc lập với phiên JWT.
class AppPreferences extends ChangeNotifier {
  AppPreferences({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _key = 'lanyen.appearance.v1';
  AppTextSize textSize = AppTextSize.medium;
  bool dark = false, saving = false;
  String? error;
  bool _disposed = false;
  int _version = 0;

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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class AppPreferencesScope extends InheritedNotifier<AppPreferences> {
  const AppPreferencesScope({
    super.key,
    required AppPreferences preferences,
    required super.child,
  }) : super(notifier: preferences);
  static AppPreferences of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppPreferencesScope>()!
      .notifier!;
}

// Nhân mức chữ của app với TextScaler hệ thống, giữ hỗ trợ phóng chữ của máy.
class AppTextScaler extends TextScaler {
  const AppTextScaler(this.system, this.factor);
  final TextScaler system;
  final double factor;
  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;
  @override
  double get textScaleFactor => scale(16) / 16;
}
