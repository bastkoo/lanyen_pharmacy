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
import 'package:lan_yen_pharmacy/features/manager/manager_shell.dart';
import 'package:lan_yen_pharmacy/features/manager/manager_dashboard_controller.dart';
import 'package:lan_yen_pharmacy/models/manager_dashboard.dart';

import 'auth_test_support.dart';

Map<String, dynamic> revenueFixture(int days) {
  final start = DateTime(2026, 12, 7).subtract(Duration(days: days - 1));
  String date(DateTime v) => v.toIso8601String().substring(0, 10);
  return {
    'code': 'MANAGER_REVENUE',
    'total': '${days * (days + 1) ~/ 2 * 10000}',
    'order_status': 3,
    'payment_status': 1,
    'has_data': true,
    'period': {
      'days': days,
      'start_date': date(start),
      'end_date': '2026-12-07',
      'timezone': 'Asia/Ho_Chi_Minh',
    },
    'items': [
      for (var i = 0; i < days; i++)
        {
          'date': date(start.add(Duration(days: i))),
          'amount': '${(i + 1) * 10000}',
        },
    ],
  };
}

class ManagerTransport extends AuthStubTransport {
  ManagerTransport() : super(role: 2);
  Completer<void>? holdWeek;
  bool revenueFails = false, forbidden = false;
  final managerRequests = <Uri>[];
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (!uri.path.startsWith('/api/mobile/manager/')) {
      return super.send(uri, method, headers, body: body);
    }
    managerRequests.add(uri);
    expect(method, 'GET');
    expect(headers['Authorization'], startsWith('Bearer '));
    expect(headers.containsKey('Cookie'), false);
    if (forbidden) return const ApiResponse(403, '{"code":"FORBIDDEN"}');
    if (uri.path.endsWith('/summary')) {
      return ApiResponse(
        200,
        jsonEncode({
          'code': 'MANAGER_SUMMARY',
          'orders': 12,
          'customers': 45,
          'products': 180,
          'period': {'days': int.parse(uri.queryParameters['days']!)},
        }),
      );
    }
    if (uri.path.endsWith('/revenue')) {
      final days = int.parse(uri.queryParameters['days']!);
      if (days == 7 && holdWeek != null) await holdWeek!.future;
      if (revenueFails) {
        return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
      }
      return ApiResponse(200, jsonEncode(revenueFixture(days)));
    }
    final expiry = uri.path.endsWith('/expiring');
    final page = int.parse(uri.queryParameters['page']!);
    final per = int.parse(uri.queryParameters['per_page']!);
    final start = (page - 1) * per;
    return ApiResponse(
      200,
      jsonEncode({
        'code': expiry ? 'EXPIRING_BATCHES_LISTED' : 'LOW_STOCK_LISTED',
        'total': 27,
        'page': page,
        'pages': (27 + per - 1) ~/ per,
        'per_page': per,
        if (expiry) ...{
          'as_of': '2026-12-07',
          'days': 30,
          'status': 'expiring',
        },
        'items': [
          for (var i = start; i < start + per && i < 27; i++)
            {
              'MaThuoc': i + 1,
              'TenThuoc':
                  '${expiry ? 'Thuốc theo dõi hạn' : 'Thuốc tồn thấp'} ${i + 1}',
              if (expiry) ...{
                'MaLo': i + 100,
                'SoLoSanXuat': 'LO-${i + 1}',
                'SoLuongTon': 12,
                'HanSuDung': '2026-12-20',
                'TrangThaiHan': 'EXPIRING',
              } else ...{
                'TongSoLuongTon': 2,
                'NguongTonKho': 10,
                'TonKhoThap': true,
              },
            },
        ],
      }),
    );
  }
}

void main() {
  testWidgets(
    'Doanh thu 90 ngày mở bảng giới hạn chiều cao và cuộn tới ngày đầu',
    (tester) async {
      final auth = testController(ManagerTransport());
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ManagerShell(controller: auth),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('90 ngày'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Doanh thu theo ngày'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Doanh thu theo ngày'));
      await tester.pumpAndSettle();
      final sheet = find.byType(DraggableScrollableSheet);
      expect(sheet, findsOneWidget);
      final config = tester.widget<DraggableScrollableSheet>(sheet);
      expect(config.maxChildSize, .9);
      final first = managerDateLabel(
        ManagerRevenue.fromJson(revenueFixture(90), 90).points.first.date,
      );
      await tester.scrollUntilVisible(
        find.text(first),
        250,
        scrollable: find
            .descendant(of: sheet, matching: find.byType(Scrollable))
            .first,
        maxScrolls: 100,
      );
      await tester.pumpAndSettle();
      expect(find.text(first), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng bảng doanh thu'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'Doanh thu bảo toàn tiền, từ chối tổng không khớp và đủ 7/30/90 ngày',
    () {
      for (final days in [7, 30, 90]) {
        final data = ManagerRevenue.fromJson(revenueFixture(days), days);
        expect(data.points.length, days);
        expect(
          () => ManagerRevenue.fromJson({
            ...revenueFixture(days),
            'total': '1',
          }, days),
          throwsFormatException,
        );
      }
    },
  );
  test('Bộ lọc cũ không ghi đè mới; lỗi doanh thu không giả dữ liệu kho rỗng; xóa khi thoát', () async {
    final transport = ManagerTransport()..holdWeek = Completer<void>();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final state = ManagerDashboardController(auth);
    addTearDown(state.dispose);
    final old = state.loadRevenue(7);
    await state.loadRevenue(30);
    transport.holdWeek!.complete();
    await old;
    expect(state.days, 30);
    expect(state.revenue!.points.length, 30);
    await state.loadStock(false);
    await state.loadStock(true);
    expect(state.stock[false]!.items.length, 5);
    expect(state.stock[true]!.items.length, 5);
    transport.revenueFails = true;
    await state.loadRevenue(90);
    expect(state.revenue, isNull);
    expect(state.revenueError, isNotNull);
    expect(state.stock[false]!.total, 27);
    expect(state.summary!.customers, 45);
    expect(state.summary!.products, 180);
    transport.forbidden = true;
    await state.loadStock(false);
    expect(state.stock, isEmpty);
    expect(state.stockError[false], isNotNull);
    expect(state.revenueLoading, false);
    await auth.logout();
    expect(state.stock, isEmpty);
    expect(state.revenue, isNull);
  });
  testWidgets(
    'Dashboard ở giữa, lọc 90 ngày và mở danh sách kho có phân trang',
    (tester) async {
      final transport = ManagerTransport();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ManagerShell(controller: auth),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('manager-tab-1')), findsOneWidget);
      expect(find.text('Doanh thu'), findsOneWidget);
      await tester.tap(find.text('90 ngày'));
      await tester.pumpAndSettle();
      expect(
        transport.managerRequests.any(
          (uri) => uri.queryParameters['days'] == '90',
        ),
        true,
      );
      await tester.scrollUntilVisible(find.text('Thuốc tồn kho thấp'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thuốc tồn kho thấp'));
      await tester.pumpAndSettle();
      expect(
        transport.managerRequests.any(
          (uri) =>
              uri.path.endsWith('/low-stock') &&
              uri.queryParameters['per_page'] == '20',
        ),
        true,
      );
      await tester.scrollUntilVisible(find.text('Tải thêm'), 400);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tải thêm'));
      await tester.pumpAndSettle();
      expect(transport.managerRequests.last.queryParameters['page'], '2');
      expect(tester.takeException(), isNull);
    },
  );
  for (final width in [320.0, 900.0]) {
    testWidgets('Dashboard ${width}px chữ 200% không tràn', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = testController(ManagerTransport());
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
          home: ManagerShell(controller: auth),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Lô sắp hết hạn'), 300);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Ảnh dựng Dashboard bằng dữ liệu cô lập', (tester) async {
    tester.view.physicalSize = const Size(390, 1100);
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
    final auth = testController(ManagerTransport());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: ManagerShell(controller: auth),
        ),
      ),
    );
    await tester.pumpAndSettle();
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
    await capture('manager-dashboard');
    await tester.scrollUntilVisible(find.text('Doanh thu theo ngày'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Doanh thu theo ngày'));
    await tester.pumpAndSettle();
    await capture('manager-revenue-sheet');
    await tester.tap(find.byTooltip('Đóng bảng doanh thu'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Lô sắp hết hạn'), 300);
    await tester.pumpAndSettle();
    await capture('manager-dashboard-inventory');
    expect(tester.takeException(), isNull);
  });
}
