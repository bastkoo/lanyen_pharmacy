import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/app/app_router.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_home_screen.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_shell.dart';

import 'account_test.dart' show AccountStub;
import 'auth_test_support.dart';

// Chỉ fixture cô lập để kiểm tra bố cục; app không nạp các số liệu này.
EmployeeHomeData employeeFixture() => EmployeeHomeData(
  pendingOrderCount: 7,
  incomingMessageCount: 3,
  orders: [
    for (var i = 1; i <= 7; i++)
      EmployeeOrderPreview(
        reference: 'DH-TEST-0$i',
        customerName: 'Khách hàng kiểm thử $i',
        createdAt: DateTime(2026, 12, 1, 9, i),
        status: 1,
      ),
    EmployeeOrderPreview(
      reference: 'KHONG-CHO-XU-LY',
      customerName: 'Dữ liệu kiểm thử',
      createdAt: DateTime(2026, 12, 1, 12),
      status: 2,
    ),
  ],
);

void main() {
  test(
    'Giao diện chỉ lấy 5 đơn trạng thái 1 mới nhất, không sửa dữ liệu đầu vào',
    () {
      final data = employeeFixture();
      final waiting = data.waitingOrders!;
      expect(waiting.length, 7);
      expect(waiting.take(5).map((order) => order.reference), [
        'DH-TEST-07',
        'DH-TEST-06',
        'DH-TEST-05',
        'DH-TEST-04',
        'DH-TEST-03',
      ]);
      expect(data.orders!.first.reference, 'DH-TEST-01');
      expect(data.orders!.length, 8);
    },
  );

  testWidgets('Vai trò 1 vào trang chủ nhân viên và điều hướng đủ 5 mục', (
    tester,
  ) async {
    final transport = AccountStub(role: 1);
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppRouter(controller: auth),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('employee-home')), findsOneWidget);
    expect(find.byKey(const ValueKey('employee-brand-logo')), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
    expect(find.text('—'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('employee-message-count')))
          .data,
      '0',
    );
    expect(find.text('Chưa có dữ liệu đơn hàng'), findsOneWidget);
    final initialRequests = transport.requests.length;
    await tester.ensureVisible(
      find.byKey(const ValueKey('employee-view-all-orders')),
    );
    await tester.tap(find.byKey(const ValueKey('employee-view-all-orders')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('employee-orders')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('employee-home')), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(ValueKey('employee-tab-$i')));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.home_outlined), findsNothing);
      expect(
        find.byKey(
          ValueKey(
            [
              'employee-messages',
              'employee-orders',
              'employee-create-order',
              'employee-returns',
            ][i],
          ),
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('employee-home')), findsOneWidget);
    }
    // Các tab có thể đọc dữ liệu JWT mới; không gửi thao tác ghi nghiệp vụ.
    expect(
      transport.requests
          .skip(initialRequests)
          .every(
            (request) =>
                request.method == 'GET' &&
                (request.uri.path.startsWith('/api/mobile/employee/') ||
                    request.uri.path.startsWith('/api/mobile/chat/threads')),
          ),
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('employee-tab-4')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('customer-account')), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
    final employeeHome = find.byKey(
      const ValueKey('account-employee-home-entry'),
    );
    await tester.ensureVisible(employeeHome);
    await tester.tap(employeeHome);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('employee-home')), findsOneWidget);
    expect(find.byKey(const ValueKey('employee-brand-logo')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Trang chủ hiển thị đúng 5 đơn mới nhất và Xem tất cả mở toàn bộ',
    (tester) async {
      final auth = testController(AccountStub(role: 1));
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: EmployeeShell(controller: auth, homeData: employeeFixture()),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('employee-pending-count')))
            .data,
        '7',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('employee-message-count')))
            .data,
        '3',
      );
      expect(
        find.byKey(const ValueKey('employee-order-DH-TEST-07')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('employee-order-DH-TEST-03')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('employee-order-DH-TEST-02')),
        findsNothing,
      );
      expect(find.text('KHONG-CHO-XU-LY'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('employee-view-all-orders')),
      );
      await tester.tap(find.byKey(const ValueKey('employee-view-all-orders')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('employee-processing-order-DH-TEST-01')),
        findsOneWidget,
      );
      expect(find.text('KHONG-CHO-XU-LY'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.3]) {
      testWidgets('Nhân viên 320px, tối=$dark, cỡ chữ=$scale: không tràn', (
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
                homeData: employeeFixture(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (var i = 0; i < 5; i++) {
          final tab = find.byKey(ValueKey('employee-tab-$i'));
          await tester.ensureVisible(tab);
          await tester.pumpAndSettle();
          await tester.tap(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (i == 2) {
            await tester.tap(find.byTooltip('Quay lại bước trước'));
            await tester.pumpAndSettle();
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('Ảnh dựng giao diện nhân viên sáng và tối bằng fixture cô lập', (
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
    final boundaryKey = GlobalKey();
    for (final dark in [false, true]) {
      for (final fixture in [false, true]) {
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: dark ? AppTheme.dark : AppTheme.light,
              home: EmployeeShell(
                controller: auth,
                homeData: fixture
                    ? employeeFixture()
                    : const EmployeeHomeData(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final picture = await boundary.toImage();
          final bytes = await picture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File(
            'build/review/employee-${dark ? 'dark' : 'light'}-${fixture ? 'fixture' : 'empty'}.png',
          );
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          picture.dispose();
        });
      }
    }
    await tester.pumpWidget(const SizedBox());
  });
}
