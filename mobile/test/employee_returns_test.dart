import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_returns_controller.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_returns_screen.dart';
import 'package:lan_yen_pharmacy/models/employee_return.dart';

import 'auth_test_support.dart';
import 'employee_orders_api_test.dart' show serverOrder;

Map<String, dynamic> returnOrder({
  int returned = 0,
  List<Map<String, dynamic>> history = const [],
  bool canReturn = true,
  String image = '',
}) => {
  ...serverOrder('10', returned > 0 ? 5 : 3, detail: true),
  'CanReturn': canReturn,
  'items': [
    {
      'MaChiTiet': '9007199254740993',
      'TenThuoc': 'Sản phẩm kiểm thử đổi trả',
      'HinhAnh': image,
      'SoLuong': 3,
      'DonViTinh': 'Hộp',
      'DonGia': '10000',
      'DaTra': returned,
      'ConLai': canReturn ? 3 - returned : 0,
      if (canReturn) 'TienSauGiam': '20000',
    },
  ],
  'history': history,
};

class ReturnsTransport extends AuthStubTransport {
  ReturnsTransport() : super(role: 1);
  int returned = 0, writes = 0;
  String productImage = '';
  bool loseResponse = false, readFails = false, hideHistory = false;
  Completer<void>? holdWrite;
  final history = <Map<String, dynamic>>[];
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (uri.path.endsWith('/orders')) {
      final status = uri.queryParameters['status']!;
      return ApiResponse(
        200,
        jsonEncode({
          'code': 'EMPLOYEE_ORDERS_LISTED',
          'status': status,
          'page': 1,
          'pages': 1,
          'total': 1,
          'items': [serverOrder('10', status == 'delivered' ? 3 : 5)],
        }),
      );
    }
    if (!uri.path.endsWith('/returns')) {
      return super.send(uri, method, headers, body: body);
    }
    expect(headers['Authorization'], startsWith('Bearer '));
    expect(headers.containsKey('Cookie'), false);
    if (method == 'POST') {
      writes++;
      if (holdWrite != null) await holdWrite!.future;
      expect(body!.keys.toSet(), {
        'MaChiTiet',
        'SoLuong',
        'DaTra',
        'request_id',
      });
      expect(body['DaTra'], returned);
      expect(body['MaChiTiet'], '9007199254740993');
      final quantity = body['SoLuong'] as int;
      history.add({
        'request_id': body['request_id'],
        'MaChiTiet': body['MaChiTiet'],
        'SoLuong': quantity,
        'DaTra': returned,
        'amount': '6666',
        'actor': 42,
        'at': '2026-12-05T10:00:00+07:00',
      });
      returned += quantity;
      if (loseResponse) throw TimeoutException('fixture only');
    } else if (readFails) {
      return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
    }
    return ApiResponse(
      200,
      jsonEncode({
        'code': method == 'POST'
            ? 'EMPLOYEE_RETURNED'
            : 'EMPLOYEE_RETURN_DETAIL',
        'order': returnOrder(
          returned: returned,
          history: hideHistory ? [] : history,
          image: productImage,
        ),
      }),
    );
  }
}

void main() {
  testWidgets('Trả toàn bộ cần xác nhận và gửi hết số lượng còn lại', (
    tester,
  ) async {
    final transport = ReturnsTransport();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EmployeeReturnDetailScreen(auth: auth, id: '10'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Đổi trả toàn bộ sản phẩm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi trả toàn bộ sản phẩm'));
    await tester.pumpAndSettle();
    expect(transport.writes, 0);
    await tester.tap(find.text('Xác nhận trả toàn bộ'));
    await tester.pumpAndSettle();
    expect(transport.returned, 3);
    expect(transport.writes, 1);
    expect(find.text('Đổi trả toàn bộ sản phẩm'), findsNothing);
  });
  test('Hoàn từng phần giữ chính xác tiền và phần lẻ theo API', () {
    final detail = EmployeeReturnDetail.fromJson(returnOrder());
    expect(detail.lines.single.refund(1), BigInt.from(6666));
    final next = EmployeeReturnDetail.fromJson(returnOrder(returned: 1));
    expect(next.lines.single.refund(1), BigInt.from(6667));
    expect(next.lines.single.refund(2), BigInt.from(13334));
    expect(() => next.lines.single.refund(3), throwsFormatException);
    expect(
      EmployeeReturnDetail.fromJson(returnOrder(canReturn: false)).canReturn,
      false,
    );
  });

  test(
    'Chặn gửi trùng, đối soát lịch sử sau mất phản hồi và khóa khi đọc lỗi',
    () async {
      final transport = ReturnsTransport()..holdWrite = Completer<void>();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = EmployeeReturnController(auth, '10');
      addTearDown(controller.dispose);
      await controller.load();
      final line = controller.data!.lines.single;
      final first = controller.submit(line, 1);
      await controller.submit(line, 1);
      expect(transport.writes, 1);
      transport.holdWrite!.complete();
      await first;
      expect(controller.data!.lines.single.remaining, 2);
      expect(controller.message, contains('Đã ghi nhận'));
      transport.holdWrite = null;
      transport.loseResponse = true;
      await controller.submit(controller.data!.lines.single, 1);
      expect(controller.blocked, true);
      await controller.submit(controller.data!.lines.single, 1);
      expect(transport.writes, 2);
      transport.readFails = true;
      await controller.load();
      expect(controller.blocked, true);
      transport.readFails = false;
      transport.hideHistory = true;
      await controller.load();
      expect(controller.blocked, true);
      await controller.submit(controller.data!.lines.single, 1);
      expect(transport.writes, 2);
      transport.hideHistory = false;
      await controller.load();
      expect(controller.blocked, false);
      expect(controller.data!.lines.single.returned, 2);
      expect(controller.message, contains('đối soát'));
      expect(transport.writes, 2);
      await auth.logout();
      expect(controller.data, isNull);
    },
  );

  testWidgets('Chi tiết và sheet số lượng không tràn ở 320px, chữ 200%', (
    tester,
  ) async {
    final transport = ReturnsTransport()
      ..productImage = 'https://example.invalid/return-product.png';
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: EmployeeReturnDetailScreen(auth: auth, id: '10'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đơn #10'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('return-product-image-9007199254740993')),
      250,
    );
    await tester.pumpAndSettle();
    final photo = tester.widget<Image>(find.byType(Image).first);
    expect((photo.image as NetworkImage).url, transport.productImage);
    // HTTP ảnh bị test binding chặn: fallback hiển thị, không văng lỗi UI.
    expect(find.byIcon(Icons.medication_outlined), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chọn số lượng trả'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn số lượng trả'));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận món trả'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '4');
    await tester.pump();
    expect(find.text('Nhập số nguyên từ 1 đến 3.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(transport.writes, 0);
  });

  testWidgets('Danh sách đổi bộ lọc, mở đơn và dựng ảnh bằng fixture', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final loader = FontLoader('BeVietnamPro');
    for (final weight in [400, 500, 600]) {
      loader.addFont(
        rootBundle.load('assets/fonts/be-vietnam-pro-$weight.ttf'),
      );
    }
    await loader.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    final auth = testController(ReturnsTransport());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final key = GlobalKey();
    Future<void> capture(String name) => tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final picture = await boundary.toImage();
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      picture.dispose();
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: EmployeeReturnsScreen(auth: auth),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đã giao'), findsNWidgets(2));
    expect(find.text('Tiếp nhận đổi trả'), findsNothing);
    expect(find.text('Xem đơn & tiếp nhận'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );
    final delivered = find.widgetWithText(TextButton, 'Đã giao');
    final returned = find.widgetWithText(TextButton, 'Đã đổi trả');
    expect(tester.getSize(delivered).width, 195);
    expect(tester.getSize(returned).width, 195);
    await capture('employee-returns-list');
    await tester.tap(find.text('Đã đổi trả'));
    await tester.pumpAndSettle();
    expect(find.text('Đổi trả'), findsOneWidget);
    await tester.tap(find.text('Đơn hàng #10'));
    await tester.pumpAndSettle();
    await capture('employee-return-detail');
    expect(find.text('Đơn #10'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Đơn #10')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Chọn số lượng trả'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn số lượng trả'));
    await tester.pumpAndSettle();
    await capture('employee-return-confirm');
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 900.0]) {
    testWidgets('Danh sách và chi tiết ${width}px, chữ 200%, giao diện tối', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = testController(ReturnsTransport());
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: EmployeeReturnsScreen(auth: auth),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đơn hàng #10'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Chọn số lượng trả'), 250);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn số lượng trả'));
      await tester.pumpAndSettle();
      expect(find.text('Xác nhận món trả'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
