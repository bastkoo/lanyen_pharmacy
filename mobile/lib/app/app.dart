// app.dart — Ứng dụng gốc, khôi phục phiên và áp dụng Theme, cỡ chữ theo tùy chọn.
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/network/api.dart';
import '../core/network/api_client.dart';
import '../core/storage/session_storage.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_preferences.dart';
import '../features/auth/auth_controller.dart';
import 'app_router.dart';

// Một nguồn state xác thực; khôi phục JWT khi mở và kiểm tra lại khi quay về app.
/// Thành phần PharmacyApp dùng cho ứng dụng gốc, khôi phục phiên và áp dụng Theme, cỡ chữ theo tùy chọn.
class PharmacyApp extends StatefulWidget {
  /// Khởi tạo PharmacyApp với các dữ liệu và phụ thuộc được truyền vào.
  const PharmacyApp({super.key, this.controller, this.preferences});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController? controller;
  final AppPreferences? preferences;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<PharmacyApp> createState() => _PharmacyAppState();
}

/// Trạng thái và vòng đời của widget PharmacyApp.
class _PharmacyAppState extends State<PharmacyApp> with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final AuthController _auth;
  late final AppPreferences _preferences =
      widget.preferences ?? AppPreferences();
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    unawaited(_preferences.load());
    _auth =
        widget.controller ??
        AuthController(
          api: AuthApi(
            ApiClient.fromEnvironment(
              session: SessionStorage.forPlatform(AppConfig.apiBaseUrl),
            ),
          ),
        );
    WidgetsBinding.instance.addObserver(this);
    unawaited(_auth.restoreSession());
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _auth.stage == AuthStage.authenticated &&
        !_auth.busy) {
      unawaited(_auth.restoreSession(background: true));
    }
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.preferences == null) _preferences.dispose();
    if (widget.controller == null) {
      _auth.api.client.close();
      _auth.dispose();
    }
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ứng dụng gốc, khôi phục phiên và áp dụng Theme, cỡ chữ theo tùy chọn.
  @override
  Widget build(BuildContext context) => AppPreferencesScope(
    preferences: _preferences,
    child: ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) => MaterialApp(
        title: 'Lan Yến',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _preferences.dark ? ThemeMode.dark : ThemeMode.light,
        // App không có Hero. Ngăn HeroController mặc định đo subtree của route
        // inactive khi Android đóng trang; vẫn giữ transition của MaterialPageRoute.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: AppTextScaler(
              MediaQuery.textScalerOf(context),
              _preferences.textSize.factor,
            ),
          ),
          child: HeroControllerScope.none(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              AppRouter(controller: _auth, route: settings.name ?? '/'),
        ),
      ),
    ),
  );
}
