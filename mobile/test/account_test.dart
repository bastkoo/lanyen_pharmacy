import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/account/account_screen.dart';
import 'package:lan_yen_pharmacy/features/account/account_controller.dart';
import 'package:lan_yen_pharmacy/features/account/profile_screen.dart';
import 'package:lan_yen_pharmacy/features/account/address_book_screen.dart';

import 'auth_test_support.dart';
import 'province_test_support.dart';

import 'package:lan_yen_pharmacy/features/account/pharmacy_information_screen.dart';

class AccountStub extends AuthStubTransport implements ImageUploadTransport {
  AccountStub({super.role});
  String name = 'Nguyễn An';
  String balance = '922';
  String? avatar;
  int uploads = 0, writes = 0;
  bool loseWrite = false, readFails = false;
  Completer<void>? uploadHold;
  final addresses = <Map<String, dynamic>>[];
  @override
  Map<String, dynamic> get user => {
    ...super.user,
    'HoTen': name,
    'SDT': '+84901234567',
    'AnhDaiDien': avatar,
  };
  @override
  Future<ApiResponse> sendImage(
    Uri uri,
    Map<String, String> headers,
    UploadImage image,
  ) async {
    expect(uri.toString(), 'http://127.0.0.1:8123/api/mobile/account/avatar');
    expect(headers['Authorization'], 'Bearer access-fixture-$role');
    expect(headers.containsKey('Content-Type'), false);
    uploads++;
    if (uploadHold != null) await uploadHold!.future;
    return const ApiResponse(
      200,
      '{"code":"UPLOAD_SUCCESS","data":{"url":"https://images.example/avatar.png"}}',
    );
  }

  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (!uri.path.startsWith('/api/mobile/account')) {
      return super.send(uri, method, headers, body: body);
    }
    requests.add((uri: uri, method: method, headers: headers, body: body));
    ApiResponse result(Map<String, dynamic> data) =>
        ApiResponse(200, jsonEncode(data));
    if (method == 'GET') {
      if (readFails) {
        return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
      }
      if (uri.path.endsWith('/addresses')) {
        return result({'code': 'ADDRESSES_LISTED', 'items': addresses});
      }
      return result({'code': 'ACCOUNT_READ', 'user': user, 'balance': balance});
    }
    writes++;
    if (loseWrite) throw TimeoutException('isolated response loss');
    if (uri.path.endsWith('/profile')) {
      name = body!['HoTen'] as String;
      avatar = body['AnhDaiDien'] as String?;
      return result({'code': 'PROFILE_UPDATED', 'user': user});
    }
    if (uri.path.endsWith('/delete')) {
      addresses.clear();
      return result({'code': 'ADDRESS_DELETED'});
    }
    if (uri.path.endsWith('/primary')) {
      return result({'code': 'ADDRESS_UPDATED'});
    }
    if (uri.path.endsWith('/update')) {
      addresses[0] = {...addresses[0], ...body!};
      return result({'code': 'ADDRESS_UPDATED'});
    }
    addresses.add({'MaDiaChi': '9', 'DiaChiGiao': true, ...body!});
    return result({'code': 'ADDRESS_CREATED'});
  }
}

void main() {
  testWidgets(
    'Hồ sơ nhận ảnh hợp lệ, báo lỗi nội dung hỏng và hiển thị ảnh đã chọn',
    (tester) async {
      final auth = testController(AccountStub());
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final bytes = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(const Color(0xFF16865B), BlendMode.src);
        final picture = recorder.endRecording();
        final image = await picture.toImage(48, 48);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        picture.dispose();
        return data!.buffer.asUint8List();
      });
      var picks = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProfileScreen(
            auth: auth,
            pickImage: () async {
              return UploadImage(
                picks++ == 0 ? Uint8List.fromList([1, 2, 3]) : bytes!,
                'test.png',
                'image/png',
              );
            },
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('profile-choose-image')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Không đọc được nội dung ảnh'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('profile-selected-image')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('profile-choose-image')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đã chọn: test.png'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Chọn tỉnh xã có tìm kiếm ở 320px, chữ lớn và bàn phím', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final auth = testController(AccountStub());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: AddressBookScreen(
          api: AccountApi(auth.api),
          locations: ProvinceApi(transport: ProvinceStub()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-add')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('address-field-city')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('address-field-city')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('address-location-search')),
      'Huế',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('address-location-1')), findsNothing);
    await tester.ensureVisible(
      find.byKey(const ValueKey('address-location-46')),
    );
    await tester.tap(find.byKey(const ValueKey('address-location-46')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('address-field-ward')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('address-field-ward')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-location-19807')));
    await tester.pumpAndSettle();
    expect(find.text('Phường Vỹ Dạ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final document in PharmacyDocument.values) {
    testWidgets('Nội dung ${document.title} ở màn hẹp chữ lớn', (tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: PharmacyInformationScreen(document: document),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(document.description), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(document.sections.last.$1),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('account visual review', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final font = FontLoader('BeVietnamPro');
    for (final weight in [400, 500, 600]) {
      font.addFont(rootBundle.load('assets/fonts/be-vietnam-pro-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    final auth = testController(AccountStub());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: AccountScreen(
            auth: auth,
            locations: ProvinceApi(transport: ProvinceStub()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    Future<void> capture(String name) async => tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/review').create(recursive: true);
      await File('build/review/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await capture('account');
    await tester.tap(find.byKey(const ValueKey('account-profile-entry')));
    await tester.pumpAndSettle();
    await capture('account-profile');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-addresses-entry')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-add')));
    await tester.pumpAndSettle();
    await capture('account-address-form');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final role in [0, 1, 2]) {
    testWidgets(
      'role $role account and status shortcuts at narrow large text',
      (tester) async {
        final transport = AccountStub(role: role);
        if (role == 2) transport.balance = '9223372036854775807';
        final auth = testController(transport);
        addTearDown(auth.dispose);
        await loginFixture(auth);
        tester.view.physicalSize = const Size(320, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? status;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: AccountScreen(
              auth: auth,
              onOrders: (value) => status = value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(transport.balance), findsOneWidget);
        expect(find.text('Nguyễn An'), findsOneWidget);
        expect(find.text('0901234567'), findsOneWidget);
        final header = tester.getRect(
          find.byKey(const ValueKey('account-header-content')),
        );
        final coin = tester.getRect(
          find.byKey(const ValueKey('account-header-coin')),
        );
        expect(coin.center.dy, closeTo(header.center.dy, .1));
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('account-header-phone')))
              .style!
              .fontWeight,
          FontWeight.w400,
        );
        expect(
          tester
              .getTopLeft(find.byKey(const ValueKey('account-header-name')))
              .dy,
          greaterThanOrEqualTo(header.top + 8),
        );
        for (final filter in [
          'processing',
          'shipping',
          'delivered',
          'returns',
        ]) {
          await tester.ensureVisible(
            find.byKey(ValueKey('account-orders-$filter')),
          );
          await tester.tap(find.byKey(ValueKey('account-orders-$filter')));
          expect(status, filter);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  test('profile uploads then saves acknowledged server profile; logout blocks second write', () async {
    final transport = AccountStub();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = ProfileController(auth);
    addTearDown(controller.dispose);
    controller.selectImage(
      UploadImage(Uint8List.fromList([1, 2]), 'avatar.png', 'image/png'),
    );
    expect(await controller.save('Tên mới'), true);
    expect(auth.user!.name, 'Tên mới');
    expect(auth.user!.avatar, 'https://images.example/avatar.png');
    expect(transport.uploads, 1);
    expect(transport.writes, 1);
    transport.uploadHold = Completer<void>();
    controller.selectImage(
      UploadImage(Uint8List.fromList([1]), 'avatar.png', 'image/png'),
    );
    final pending = controller.save('Must not save');
    await Future<void>.delayed(Duration.zero);
    await auth.logout();
    transport.uploadHold!.complete();
    expect(await pending, false);
    expect(transport.writes, 1);
  });
  test(
    'ambiguous address write blocks duplication until read recovery',
    () async {
      final transport = AccountStub()..loseWrite = true;
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = AddressBookController(AccountApi(auth.api));
      addTearDown(controller.dispose);
      final values = {
        'TinhThanh': 'Huế',
        'PhuongXa': 'Vỹ Dạ',
        'DiaChiCuThe': 'Nhà 1',
      };
      expect(await controller.save(values), false);
      expect(controller.uncertain, true);
      expect(await controller.save(values), false);
      expect(transport.writes, 1);
      transport.loseWrite = false;
      expect(await controller.load(), true);
      expect(await controller.save(values), true);
      expect(controller.items.single.street, 'Nhà 1');
      transport.readFails = true;
      expect(await controller.save(values, id: '9'), true);
      expect(controller.error, contains('đã được lưu'));
    },
  );
  testWidgets('profile edit updates auth and address add form saves', (
    tester,
  ) async {
    final transport = AccountStub();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => ProfileScreen(auth: auth)),
              ),
              child: const Text('Open profile'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Tên mới');
    await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(auth.user!.name, 'Tên mới');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AddressBookScreen(
          api: AccountApi(auth.api),
          locations: ProvinceApi(transport: ProvinceStub()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-field-city')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-location-46')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-field-ward')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('address-location-19807')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('address-field-street')),
      '126 Văn An',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('address-save')));
    await tester.tap(find.byKey(const ValueKey('address-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('address-9')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('address-edit-9')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('address-field-street')),
      'Updated street',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('address-save')));
    await tester.tap(find.byKey(const ValueKey('address-save')));
    await tester.pumpAndSettle();
    expect(transport.addresses.single['DiaChiCuThe'], 'Updated street');
    final beforeDelete = transport.writes;
    await tester.tap(find.byKey(const ValueKey('address-delete-9')));
    await tester.pumpAndSettle();
    expect(transport.writes, beforeDelete);
    await tester.tap(find.byKey(const ValueKey('address-confirm-delete')));
    await tester.pumpAndSettle();
    expect(transport.addresses, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
