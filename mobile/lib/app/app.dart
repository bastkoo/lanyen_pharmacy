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
class PharmacyApp extends StatefulWidget {
  const PharmacyApp({super.key, this.controller, this.preferences});
  final AuthController? controller;
  final AppPreferences? preferences;
  @override
  State<PharmacyApp> createState() => _PharmacyAppState();
}

class _PharmacyAppState extends State<PharmacyApp> with WidgetsBindingObserver {
  late final AuthController _auth;
  late final AppPreferences _preferences =
      widget.preferences ?? AppPreferences();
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _auth.stage == AuthStage.authenticated &&
        !_auth.busy) {
      unawaited(_auth.restoreSession(background: true));
    }
  }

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

  @override
  Widget build(BuildContext context) => AppPreferencesScope(
    preferences: _preferences,
    child: ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) => MaterialApp(
        title: 'Lan Yến Pharmacy',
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
