// Full profile browser fixture. All auth, upload and save responses are in RAM.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:web/web.dart' as web;
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/storage/session_storage.dart';
import 'package:lan_yen_pharmacy/core/storage/guest_cart_storage.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/models/auth_session.dart';
import 'package:lan_yen_pharmacy/models/session_user.dart';
import 'package:lan_yen_pharmacy/features/auth/auth_controller.dart';
import 'package:lan_yen_pharmacy/features/account/profile_screen.dart';

late SemanticsHandle fixtureSemantics;
const fixtureUser = {
  'MaNguoiDung': 42,
  'HoTen': 'Profile fixture',
  'SDT': '+84901234567',
  'VaiTro': 0,
  'TrangThai': false,
  'AnhDaiDien': null,
};

class FixtureTransport implements ApiTransport, ImageUploadTransport {
  @override
  Future<ApiResponse> sendImage(
    Uri uri,
    Map<String, String> headers,
    UploadImage image,
  ) async {
    web.document.documentElement!.setAttribute(
      'data-upload-bytes',
      '${image.bytes.length}',
    );
    return const ApiResponse(
      200,
      '{"code":"UPLOAD_SUCCESS","data":{"url":"https://res.cloudinary.com/fixture/image/upload/v1/avatar.png"}}',
    );
  }

  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (uri.path.endsWith('/profile')) {
      web.document.documentElement!.setAttribute(
        'data-saved-avatar',
        '${body!['AnhDaiDien']}',
      );
      return ApiResponse(
        200,
        jsonEncode({
          'code': 'PROFILE_UPDATED',
          'user': {...fixtureUser, ...body},
        }),
      );
    }
    return const ApiResponse(404, '{"code":"NOT_FOUND"}');
  }

  @override
  void close() {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  fixtureSemantics = SemanticsBinding.instance.ensureSemantics();
  final session = SessionStorage(store: MemoryTokenStore());
  await session.save(
    const TokenPair('isolated-fixture-access', 'isolated-fixture-refresh'),
  );
  final auth = AuthController(
    api: AuthApi(
      ApiClient(
        baseUrl: 'http://127.0.0.1:8123/api',
        session: session,
        transport: FixtureTransport(),
      ),
    ),
    guestCart: GuestCartStorage(MemoryTokenStore()),
    checkoutStore: MemoryTokenStore(),
  );
  auth.user = SessionUser.fromJson(fixtureUser);
  auth.stage = AuthStage.authenticated;
  runApp(
    MaterialApp(
      theme: AppTheme.light,
      initialRoute: '/profile',
      home: const Scaffold(body: Text('Profile saved')),
      routes: {'/profile': (_) => ProfileScreen(auth: auth)},
    ),
  );
}
