import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/app/app.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_counter_controller.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_counter_screen.dart';

import 'auth_test_support.dart';
import 'employee_orders_api_test.dart' show serverOrder;

class CounterTransport extends AuthStubTransport {
  CounterTransport() : super(role: 1);
  bool existing = true, loseResponse = false;
  bool paid = false, completed = false;
  bool cancelled = false, loseCancel = false;
  int cancelRequests = 0;
  int method = 0, creations = 0;
  final keys = <String>[];
  final product = <String, dynamic>{
    'MaThuoc': 1,
    'TenThuoc': 'Thuốc kiểm thử tại quầy',
    'HinhAnh': '',
    'DonViGia': [
      {'MaDonGia': 2, 'DonViTinh': 'Hộp', 'GiaBan': 10000, 'ConHang': true},
    ],
  };
  Map<String, dynamic> get order => {
    ...serverOrder(
      '90',
      cancelled
          ? 4
          : method == 0 || completed
          ? 3
          : paid
          ? 1
          : 0,
      detail: true,
    ),
    'PhuongThucThanhToan': method,
    'TrangThaiThanhToan': method == 0 || paid ? 1 : 0,
    'GhiChu': 'Người nhận: Khách kiểm thử · 0900000000\nNhận tại nhà thuốc: Nhà thuốc Lan Yến',
  };
  @override
  Future<ApiResponse> send(
    Uri uri,
    String verb,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (uri.path.endsWith('/orders/90/cancel')) {
      cancelRequests++;
      cancelled = true;
      if (loseCancel) {
        return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
      }
      return ApiResponse(
        200,
        jsonEncode({'code': 'EMPLOYEE_ORDER_CANCELLED', 'order': order}),
      );
    }
    if (!uri.path.startsWith('/api/mobile/employee/counter')) {
      return super.send(uri, verb, headers, body: body);
    }
    expect(headers['Authorization'], startsWith('Bearer '));
    expect(headers.containsKey('Cookie'), false);
    ApiResponse json(Map<String, dynamic> data) =>
        ApiResponse(200, jsonEncode(data));
    if (uri.path.endsWith('/payment')) {
      return json({
        'code': 'PAYMENT_LINK_CREATED',
        'ticket': 'fixture-only',
        'path': 'mobile/checkout/payment',
      });
    }
    if (uri.path.endsWith('/complete')) {
      if (!paid) return const ApiResponse(409, '{"code":"PAYMENT_PENDING"}');
      completed = true;
      return json({'code': 'COUNTER_COMPLETED', 'order': order});
    }
    if (uri.path.endsWith('/customer')) {
      return json({
        'code': 'COUNTER_CUSTOMER',
        'SDT': '+84900000000',
        'HoTen': existing ? 'Khách kiểm thử' : '',
        'exists': existing,
        'SoXu': '120',
      });
    }
    if (uri.path.endsWith('/products')) {
      return json({
        'code': 'COUNTER_PRODUCTS',
        'items': [product],
        'total': 1,
        'page': 1,
      });
    }
    if (uri.path.endsWith('/quote')) {
      return json({
        'code': 'COUNTER_QUOTE',
        'TongTien': '20000',
        'TongThanhToan': '20000',
        'SoXu': '120',
        'XuSeCong': '20',
        'XuSuDung': 0,
        'items': [
          {
            'MaThuoc': 1,
            'MaDonGia': 2,
            'TenThuoc': 'Thuốc kiểm thử tại quầy',
            'DonViTinh': 'Hộp',
            'SoLuong': 2,
            'GiaBan': '10000',
            'GiaGoc': '10000',
            'ThanhTien': '20000',
            'ConHang': true,
          },
        ],
      });
    }
    if (verb == 'POST' && uri.path.endsWith('/counter')) {
      final key = body!['request_id'] as String;
      if (!keys.contains(key)) creations++;
      keys.add(key);
      method = body['PhuongThucThanhToan'];
      if (loseResponse) {
        loseResponse = false;
        return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
      }
      return json({'code': 'COUNTER_CREATED', 'order': order});
    }
    if (uri.path.endsWith('/pending')) {
      return json({'code': 'COUNTER_PENDING', 'items': []});
    }
    return json({'code': 'COUNTER_ORDER', 'order': order});
  }
}

void main() {
  testWidgets('Android mở bàn phím nhập SĐT trong app đầy đủ', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final auth = testController(CounterTransport());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(PharmacyApp(controller: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('employee-tab-2')));
    await tester.pumpAndSettle();
    final field = find.byType(TextField).first;
    await tester.tap(field);
    await tester.showKeyboard(field);
    for (final inset in [100.0, 300.0, 600.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.enterText(field, '0900000000');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'Tạo QR tự mở liên kết, dấu cộng tạo đơn mới và không còn nút cuối',
    (tester) async {
      final auth = testController(CounterTransport());
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final state = EmployeeCounterController(auth);
      addTearDown(state.dispose);
      await state.lookup('0900000000');
      await state.catalog();
      state.add(state.products.single, state.products.single.prices.single);
      state.go(2);
      await state.pricing();
      state.paymentMethod(1);
      Uri? opened;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: EmployeeCounterScreen(
            auth: auth,
            controller: state,
            openPayment: (uri) async {
              opened = uri;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tạo đơn chờ chuyển khoản'),
        200,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tạo đơn chờ chuyển khoản'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(opened!.path, '/api/mobile/checkout/payment');
      expect(find.text('Tạo đơn khác'), findsNothing);
      expect(find.text('Quay lại'), findsNothing);
      await tester.tap(find.byTooltip('Tạo đơn mới'));
      await tester.pumpAndSettle();
      expect(state.order, isNull);
      expect(state.cart, isEmpty);
      expect(state.step, 0);
      expect(tester.takeException(), isNull);
    },
  );
  test('Hủy đơn mất phản hồi phải đọc lại, không gửi trùng', () async {
    final transport = CounterTransport()..loseCancel = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final state = EmployeeCounterController(auth);
    addTearDown(state.dispose);
    await state.lookup('0900000000');
    await state.catalog();
    state.add(state.products.single, state.products.single.prices.single);
    await state.pricing();
    state.paymentMethod(1);
    await state.create();
    await state.cancel();
    expect(state.verifyRequired, true);
    await state.cancel();
    expect(transport.cancelRequests, 1);
    await state.readOrder();
    expect(state.order!.status, 4);
    expect(state.verifyRequired, false);
  });
  testWidgets('Cuối đơn có xác nhận hủy và nút quay lại', (tester) async {
    final transport = CounterTransport();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final state = EmployeeCounterController(auth);
    addTearDown(state.dispose);
    await state.lookup('0900000000');
    await state.catalog();
    state.add(state.products.single, state.products.single.prices.single);
    await state.pricing();
    state.paymentMethod(1);
    await state.create();
    var returned = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EmployeeCounterScreen(
          auth: auth,
          controller: state,
          onExit: () => returned = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Hủy đơn'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy đơn'));
    await tester.pumpAndSettle();
    expect(transport.cancelRequests, 0);
    await tester.tap(find.text('Xác nhận hủy đơn'));
    await tester.pumpAndSettle();
    expect(state.order!.status, 4);
    expect(find.text('Hủy đơn'), findsNothing);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(returned, true);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Chọn đơn vị tính trên thẻ nhỏ và thêm đúng quy cách', (
    tester,
  ) async {
    final transport = CounterTransport();
    (transport.product['DonViGia'] as List).add({
      'MaDonGia': 3,
      'DonViTinh': 'Vỉ',
      'GiaBan': 2000,
      'ConHang': true,
    });
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeCounterController(auth);
    addTearDown(controller.dispose);
    await controller.lookup('0900000000');
    controller.go(1);
    await controller.catalog();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EmployeeCounterScreen(auth: auth, controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vỉ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Thêm'));
    await tester.pumpAndSettle();
    expect(controller.cart.single.unit.id, 3);
    expect(controller.cart.single.quantity, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Giỏ kéo lên sửa/xóa món và bấm bước trước', (tester) async {
    final auth = testController(CounterTransport());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeCounterController(auth);
    addTearDown(controller.dispose);
    await controller.lookup('0900000000');
    controller.go(1);
    await controller.catalog();
    controller.add(
      controller.products.single,
      controller.products.single.prices.single,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EmployeeCounterScreen(auth: auth, controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thuốc đã chọn · 1 món'));
    await tester.pumpAndSettle();
    expect(find.text('Thuốc đã chọn'), findsOneWidget);
    await tester.tap(find.byTooltip('Tăng số lượng'));
    await tester.pumpAndSettle();
    expect(controller.cart.single.quantity, 2);
    await tester.tap(find.text('Bỏ món'));
    await tester.pumpAndSettle();
    expect(controller.cart, isEmpty);
    await tester.tap(find.byTooltip('Đóng giỏ thuốc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. Khách hàng'));
    await tester.pumpAndSettle();
    expect(controller.step, 0);
    await tester.tap(find.byTooltip('Quay lại bước trước'));
    await tester.pumpAndSettle();
    expect(controller.step, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Quay lại khách hàng để sửa SĐT và tra cứu lại', (tester) async {
    final auth = testController(CounterTransport());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeCounterController(auth);
    addTearDown(controller.dispose);
    await controller.lookup('0900000000');
    controller.go(1);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EmployeeCounterScreen(auth: auth, controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại bước trước'));
    await tester.pumpAndSettle();
    expect(controller.step, 0);
    await tester.scrollUntilVisible(
      find.byTooltip('Kiểm tra / sửa số điện thoại'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kiểm tra / sửa số điện thoại'));
    await tester.pumpAndSettle();
    expect(controller.customer, isNull);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '0900000000',
    );
  });
  test('Chuyển khoản chờ xác nhận máy chủ rồi mới hoàn thành', () async {
    final transport = CounterTransport();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeCounterController(auth);
    addTearDown(controller.dispose);
    await controller.lookup('0900000000');
    await controller.catalog();
    controller.add(
      controller.products.single,
      controller.products.single.prices.single,
    );
    await controller.pricing();
    controller.paymentMethod(1);
    await controller.create();
    expect(controller.order!.status, 0);
    expect(controller.order!.paymentStatus, 0);
    await controller.preparePayment();
    expect(controller.payment!.path, '/api/mobile/checkout/payment');
    expect(controller.payment!.fragment, 'fixture-only');
    await controller.complete();
    expect(controller.order!.status, 0);
    expect(controller.error, isNotNull);
    transport.paid = true;
    await controller.readOrder();
    expect(controller.order!.status, 1);
    await controller.complete();
    expect(controller.order!.status, 3);
  });
  test(
    'Khách mới, báo giá và tạo đơn không ghi trùng khi mất phản hồi',
    () async {
      final transport = CounterTransport()..existing = false;
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = EmployeeCounterController(auth);
      addTearDown(controller.dispose);
      await controller.lookup('0900000000');
      expect(controller.customer!.exists, false);
      controller.name = 'Khách mới';
      await controller.catalog();
      final product = controller.products.single;
      controller.add(product, product.prices.single);
      controller.add(product, product.prices.single);
      await controller.pricing();
      expect(controller.quote!.total, BigInt.from(20000));
      transport.loseResponse = true;
      await controller.create();
      expect(controller.submitted, isNotNull);
      expect(controller.editable, false);
      await controller.create();
      expect(transport.creations, 1);
      expect(transport.keys[0], transport.keys[1]);
      expect(controller.order!.status, 3);
      expect(controller.order!.paymentStatus, 1);
      await auth.logout();
      expect(controller.order, isNull);
      expect(controller.customer, isNull);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('Ba bước tại quầy 320px, chữ $scale không tràn', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = testController(CounterTransport());
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = EmployeeCounterController(auth);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: EmployeeCounterScreen(auth: auth, controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      await controller.lookup('0900000000');
      await tester.pumpAndSettle();
      controller.go(1);
      await controller.catalog();
      await tester.pumpAndSettle();
      controller.add(
        controller.products.single,
        controller.products.single.prices.single,
      );
      controller.go(2);
      await controller.pricing();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Kiểm tra & thanh toán'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Kiểm tra & thanh toán'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final method in [0, 1]) {
        controller.paymentMethod(method);
        await controller.pricing();
        await tester.pumpAndSettle();
        final create = find.text(
          method == 0
              ? 'Đã thu tiền · Hoàn thành đơn'
              : 'Tạo đơn chờ chuyển khoản',
        );
        await tester.scrollUntilVisible(
          create,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(create);
        await tester.pumpAndSettle();
        final back = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Quay lại'),
        );
        final confirm = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        );
        expect(
          tester.getCenter(back).dy,
          closeTo(tester.getCenter(confirm).dy, 1),
        );
        expect(tester.takeException(), isNull);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(controller.order, isNull);
      }
    });
  }

  testWidgets('Ảnh dựng ba bước tạo đơn với fixture cô lập', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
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
    final auth = testController(CounterTransport());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeCounterController(auth);
    addTearDown(controller.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: EmployeeCounterScreen(auth: auth, controller: controller),
        ),
      ),
    );
    await controller.lookup('0900000000');
    for (final step in [0, 1, 2, 3]) {
      if (step < 3) controller.go(step);
      if (step == 1) {
        await controller.catalog();
        controller.add(
          controller.products.single,
          controller.products.single.prices.single,
        );
      }
      if (step == 2) await controller.pricing();
      if (step == 3) {
        controller.paymentMethod(1);
        await controller.create();
      }
      await tester.pumpAndSettle();
      if (step == 2) {
        await tester.scrollUntilVisible(
          find.text('Tóm tắt thanh toán'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final picture = await boundary.toImage();
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/review/employee-counter-step-$step.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        picture.dispose();
      });
    }
    expect(tester.takeException(), isNull);
  });
}
