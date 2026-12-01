import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/auth/auth_controller.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_home_screen.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_shell.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_order_detail_screen.dart';
import 'package:lan_yen_pharmacy/models/checkout.dart';

import 'account_test.dart' show AccountStub;
import 'auth_test_support.dart';

EmployeeOrderPreview orderFixture(int status) => EmployeeOrderPreview(
  reference: 'DON-TEST-$status',
  customerName: 'Khách hàng kiểm thử $status',
  customerPhone: '0900000000',
  recipient: 'Người nhận kiểm thử',
  recipientPhone: '0900000001',
  createdAt: DateTime(2026, 12, 1, 10, 20 + status),
  status: status,
  original: BigInt.from(360000),
  discount: BigInt.from(20000),
  total: BigInt.from(340000),
  paymentMethod: status == 0 ? 1 : 0,
  paymentStatus: 0,
  receipt: 'delivery',
  address: 'Địa chỉ nhận hàng trong fixture kiểm thử, không phải dữ liệu thật.',
  note: 'Ghi chú kiểm thử: gọi người nhận trước khi giao.',
  items: List.generate(
    2,
    (index) => OrderLine.fromJson({
      'MaChiTiet': '${index + 1}',
      'TenThuoc': 'Sản phẩm kiểm thử ${index + 1}',
      'QuyCachDongGoi': 'Hộp kiểm thử',
      'DonViTinh': 'Hộp',
      'SoLuong': index == 0 ? 2 : 1,
      'DonGia': '120000',
      'GiaBan': '999999',
      'ConHang': false,
      'HinhAnh': index == 0
          ? 'https://example.invalid/employee-product-test.png'
          : '',
    }),
  ),
);

void main() {
  testWidgets(
    'Lọc 0–1 / 2, thẻ có dữ liệu và mở chi tiết giữ đúng bộ lọc khi trở lại',
    (tester) async {
      final auth = testController(AccountStub(role: 1));
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: EmployeeShell(
            controller: auth,
            homeData: EmployeeHomeData(
              orders: [
                for (var status = 0; status <= 3; status++)
                  orderFixture(status),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('employee-tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('DON-TEST-0'), findsOneWidget);
      expect(find.text('DON-TEST-1'), findsOneWidget);
      expect(find.text('DON-TEST-2'), findsNothing);
      expect(find.text('DON-TEST-3'), findsNothing);
      expect(find.text('10:20 · 01/12/2026'), findsOneWidget);
      expect(find.text('Khách hàng kiểm thử 0'), findsOneWidget);
      expect(find.text('340.000đ'), findsNWidgets(2));
      expect(find.text('Chuyển khoản (QR)'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('employee-filter-shipping')));
      await tester.pumpAndSettle();
      expect(find.text('DON-TEST-0'), findsNothing);
      expect(find.text('DON-TEST-2'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('employee-processing-order-DON-TEST-2')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('employee-order-detail')),
        findsOneWidget,
      );
      for (final text in [
        'Khách hàng kiểm thử 2',
        '0900000000',
        'Người nhận kiểm thử',
        '0900000001',
        'Sản phẩm kiểm thử 1 (Hộp kiểm thử)',
        'Số lượng: 2 Hộp',
        'Thành tiền: 240.000đ',
        'Chưa thanh toán',
        'Ghi chú kiểm thử: gọi người nhận trước khi giao.',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.text('340.000đ'), findsNWidgets(2));
      expect(find.text('Đơn giá: 120.000đ'), findsNWidgets(2));
      expect(find.textContaining('999.999'), findsNothing);
      final image = tester.widget<Image>(
        find.descendant(
          of: find.byKey(const ValueKey('employee-product-image-1')),
          matching: find.byType(Image),
        ),
      );
      expect(
        (image.image as NetworkImage).url,
        'https://example.invalid/employee-product-test.png',
      );
      expect(
        find.byKey(const ValueKey('employee-product-image-2')),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('DON-TEST-2'), findsOneWidget);
      expect(find.text('DON-TEST-0'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Đóng chi tiết khách hàng khi kết thúc phiên nhân viên', (
    tester,
  ) async {
    final auth = testController(AccountStub(role: 1));
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ListenableBuilder(
          listenable: auth,
          builder: (_, _) => auth.stage == AuthStage.authenticated
              ? EmployeeShell(
                  controller: auth,
                  homeData: EmployeeHomeData(orders: [orderFixture(1)]),
                )
              : const Text('Phiên đã kết thúc'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('employee-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('employee-processing-order-DON-TEST-1')),
    );
    await tester.pumpAndSettle();
    await auth.logout();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('employee-order-detail')), findsNothing);
    expect(find.text('Khách hàng kiểm thử 1'), findsNothing);
    expect(find.text('Phiên đã kết thúc'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.3]) {
      testWidgets('Thẻ và chi tiết đơn 320px, tối=$dark, chữ=$scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 1000);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = testController(AccountStub(role: 1));
        addTearDown(auth.dispose);
        await loginFixture(auth);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(320, 1000),
                textScaler: TextScaler.linear(scale),
              ),
              child: EmployeeShell(
                controller: auth,
                homeData: EmployeeHomeData(
                  orders: [orderFixture(0), orderFixture(2)],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final tab = find.byKey(const ValueKey('employee-tab-1'));
        await tester.ensureVisible(tab);
        await tester.tap(tab);
        await tester.pumpAndSettle();
        final card = find.byKey(
          const ValueKey('employee-processing-order-DON-TEST-0'),
        );
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(find.text('DON-TEST-0'));
        await tester.pumpAndSettle();
        for (final label in [
          'Thông tin nhận hàng',
          'Sản phẩm đã đặt (2)',
          'Thanh toán',
          'Ghi chú',
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('Ảnh dựng thẻ và chi tiết đơn bằng dữ liệu kiểm thử cô lập', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1100);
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
    final auth = testController(AccountStub(role: 1));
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
          home: EmployeeShell(
            controller: auth,
            homeData: EmployeeHomeData(
              orders: [orderFixture(0), orderFixture(1), orderFixture(2)],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('employee-tab-1')));
    await tester.pumpAndSettle();
    await capture('employee-processing-orders');
    await tester.tap(
      find.byKey(const ValueKey('employee-processing-order-DON-TEST-1')),
    );
    await tester.pumpAndSettle();
    await capture('employee-order-detail-top');
    await tester.ensureVisible(
      find.byKey(const ValueKey('employee-product-image-1')),
    );
    await tester.pumpAndSettle();
    await capture('employee-order-detail-products');
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: const ValueKey('actions-preview-app'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: EmployeeOrderDetailScreen(
            order: orderFixture(1),
            onUpdate: (_) async {},
            onCancel: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture('employee-order-detail-actions');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
