import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/network/api_exception.dart';
import 'package:lan_yen_pharmacy/core/storage/checkout_storage.dart';
import 'package:lan_yen_pharmacy/core/storage/session_storage.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_checkout_controller.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_orders_controller.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_orders_screen.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_order_screen.dart';
import 'package:lan_yen_pharmacy/models/checkout.dart';

import 'auth_test_support.dart';
import 'customer_checkout_test.dart' show CheckoutStub;

// Giả lập đơn/SePay/kho, không truy cập tài khoản hoặc tạo đơn thật.
class OrdersStub extends CheckoutStub {
  final List<String> seen = [];
  int cancellations = 0, additions = 0, directQuotes = 0, directCreates = 0;
  bool failAdd = false, failCancel = false;
  final allOrders = List.generate(
    6,
    (status) => <String, dynamic>{
      'MaDonHang': '${100 + status}',
      'TongTien': '36000',
      'TienGiamGia': '4000',
      'TongThanhToan': '32000',
      'TrangThaiDonHang': status,
      'TrangThaiThanhToan': status == 1 ? 1 : 0,
      'PhuongThucThanhToan': status == 0 ? 1 : 0,
      'payment_environment': status == 0 ? 'production' : null,
      'NgayDat': '2026-11-28T10:00:00',
      'HinhThucNhanHang': 'delivery',
      'items': [
        <String, dynamic>{
          'MaChiTiet': '501',
          'MaThuoc': 7,
          'MaDonGia': 8,
          'TenThuoc': 'Vitamin kiểm thử',
          'SoLuong': 3,
          'DonViTinh': 'Vỉ',
          'QuyCachDongGoi': 'Hộp 3 vỉ',
          'DonGia': '12000',
        },
      ],
    },
  );
  final options = <Map<String, dynamic>>[
    {
      'MaChiTiet': '501',
      'TenThuoc': 'Vitamin kiểm thử',
      'QuyCachDongGoi': 'Hộp 3 vỉ',
      'SoLuong': 3,
      'DonViTinh': 'Vỉ',
      'GiaBan': '15000',
      'ConHang': true,
      'PhanLoai': false,
    },
    {
      'MaChiTiet': '502',
      'TenThuoc': 'Thuốc cần tư vấn',
      'QuyCachDongGoi': 'Hộp',
      'SoLuong': 1,
      'DonViTinh': 'Hộp',
      'GiaBan': '99000',
      'ConHang': true,
      'PhanLoai': true,
    },
    {
      'MaChiTiet': '503',
      'TenThuoc': 'Sản phẩm không còn lô hợp lệ',
      'QuyCachDongGoi': 'Hộp',
      'SoLuong': 1,
      'DonViTinh': 'Hộp',
      'GiaBan': '12000',
      'ConHang': false,
      'PhanLoai': false,
    },
  ];
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    seen.add('$method ${uri.path}');
    ApiResponse result(Object value, [int status = 200]) =>
        ApiResponse(status, jsonEncode(value));
    final path = uri.path;
    if (path.endsWith('/detail')) {
      final value = allOrders.singleWhere(
        (i) => i['MaDonHang'] == uri.pathSegments[4],
      );
      return result({
        'code': 'ORDER_DETAIL',
        'order': {
          ...value,
          'GhiChu': 'Người nhận: Nguyễn An · 0900000000\nGiao tận nơi: Nhà 1, Vỹ Dạ, Huế\nGọi trước khi giao',
          'product_discount': '3750',
          'points_discount': '250',
          'XuDaCong': value['TrangThaiDonHang'] == 3 ? '32' : null,
          'estimated_points': [0, 1, 2].contains(value['TrangThaiDonHang'])
              ? '32'
              : null,
        },
      });
    }
    if (path == '/api/mobile/checkout/orders' && method == 'GET') {
      final filter = uri.queryParameters['status'] ?? 'all';
      final states = <String, List<int>>{
        'processing': [0, 1],
        'shipping': [2],
        'delivered': [3],
        'cancelled': [4],
        'returns': [5],
      };
      final list = allOrders
          .where(
            (i) =>
                filter == 'all' ||
                (states[filter] ?? []).contains(i['TrangThaiDonHang']),
          )
          .toList();
      return result({
        'code': 'ORDERS_LISTED',
        'items': list,
        'total': list.length,
        'processing_count': allOrders
            .where((i) => [0, 1].contains(i['TrangThaiDonHang']))
            .length,
      });
    }
    if (path.endsWith('/cancel')) {
      cancellations++;
      if (failCancel) throw const ApiException(ApiFailure.connection);
      final id = uri.pathSegments[4];
      final value = allOrders.singleWhere((i) => i['MaDonHang'] == id);
      value['TrangThaiDonHang'] = 4;
      return result({'code': 'ORDER_CANCELLED', 'order': value});
    }
    if (path.endsWith('/reorder')) {
      if (method == 'GET') {
        return result({
          'code': 'REORDER_OPTIONS',
          'MaDonHang': uri.pathSegments[4],
          'items': options,
        });
      }
      additions++;
      if (failAdd) throw const ApiException(ApiFailure.connection);
      return result({
        'code': 'ORDER_REORDERED',
        'unit_ids': [8],
      });
    }
    if (path.endsWith('/reorder/quote')) {
      directQuotes++;
      return super.send(
        uri.replace(path: '/api/mobile/checkout/quote'),
        method,
        headers,
        body: body,
      );
    }
    if (path.endsWith('/reorder/checkout')) {
      directCreates++;
      return super.send(
        uri.replace(path: '/api/mobile/checkout/orders'),
        method,
        headers,
        body: body,
      );
    }
    final id = path.split('/').last;
    if (method == 'GET' && RegExp(r'^10[0-5]$').hasMatch(id)) {
      return result({
        'code': 'ORDER_READ',
        'order': allOrders.singleWhere((i) => i['MaDonHang'] == id),
      });
    }
    return super.send(uri, method, headers, body: body);
  }
}

Future<void> filter(WidgetTester tester, String value) async {
  final target = find.byKey(ValueKey('orders-filter-$value'));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> selectLine(WidgetTester tester, String id) async {
  final target = find.byKey(ValueKey('reorder-line-$id'));
  await tester.scrollUntilVisible(
    target,
    120,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('orders-reorder-sheet')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(tester.element(target), alignment: 0);
  await tester.pumpAndSettle();
  // Nhấn vùng vòng chọn ở đầu dòng, cả khi dòng dài hơn phần danh sách nhìn thấy.
  await tester.tapAt(tester.getTopLeft(target) + const Offset(28, 24));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Mỗi đơn xem trước tối đa 3 dòng, bảng mua lại đủ 5 dòng có ảnh và nút ngang',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final transport = OrdersStub();
      final lines = List.generate(
        5,
        (i) => <String, dynamic>{
          'MaChiTiet': '${601 + i}',
          'TenThuoc': 'Sản phẩm ${i + 1}',
          'DonGia': '12000',
          'GiaBan': '12000',
          'SoLuong': 1,
          'DonViTinh': 'Hộp',
          'ConHang': true,
          'PhanLoai': false,
        },
      );
      transport.allOrders[3]['items'] = lines;
      transport.options
        ..clear()
        ..addAll(lines);
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CustomerOrdersScreen(
            api: CheckoutApi(auth.api),
            onOrder: (_) async {},
            onBuy: (_) async {},
            onConsult: () {},
            onCartChanged: () {},
            onCart: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await filter(tester, 'delivered');
      expect(find.text('Sản phẩm 3'), findsOneWidget);
      expect(find.text('Sản phẩm 4'), findsNothing);
      expect(find.text('Sản phẩm 5'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('reorder-103')));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('reorder-buy'))).dy,
        tester.getTopLeft(find.byKey(const ValueKey('reorder-add'))).dy,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('orders-reorder-sheet')))
            .height,
        lessThan(844 * .85),
      );
      final last = find.byKey(const ValueKey('reorder-line-605'));
      await tester.scrollUntilVisible(
        last,
        140,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('orders-reorder-sheet')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sản phẩm 5'), findsOneWidget);
      expect(
        find.descendant(
          of: last,
          matching: find.byKey(const ValueKey('order-image-605')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final (status, checks) in [(0, 0), (1, 1), (2, 2), (3, 4)]) {
    testWidgets(
      'Chi tiết đơn $status tích đúng $checks bước, đơn 0 không chạy hiệu ứng',
      (tester) async {
        final transport = OrdersStub();
        final auth = testController(transport);
        addTearDown(auth.dispose);
        await loginFixture(auth);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: CustomerOrderScreen(
              api: CheckoutApi(auth.api),
              initial: PlacedOrder.fromJson(transport.allOrders[status]),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        for (var i = 0; i < 4; i++) {
          expect(
            find.byKey(ValueKey('order-progress-check-$i')),
            i < checks ? findsOneWidget : findsNothing,
          );
        }
        final flows = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              ((w.key! as ValueKey<String>).value.startsWith(
                'order-progress-flow-',
              )),
        );
        expect(
          flows,
          status == 1 || status == 2 ? findsOneWidget : findsNothing,
        );
        if (status == 1 || status == 2) {
          final before = tester.getTopLeft(flows).dx;
          await tester.pump(const Duration(milliseconds: 250));
          expect(tester.getTopLeft(flows).dx, greaterThan(before));
        }
        expect(find.text('Nguyễn An · 0900000000'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'Chi tiết đơn đủ tiền và sản phẩm, reduced motion tắt vệt chạy ở chữ 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final transport = OrdersStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: CustomerOrderScreen(
            api: CheckoutApi(auth.api),
            initial: PlacedOrder.fromJson(transport.allOrders[2]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('order-progress-flow-1')), findsNothing);
      final scroll = find
          .descendant(
            of: find.byKey(const ValueKey('order-detail-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Thông tin thanh toán'),
        300,
        scrollable: scroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('−3.750đ'), findsOneWidget);
      expect(find.text('−250đ'), findsOneWidget);
      expect(find.text('Điểm thưởng dự kiến'), findsOneWidget);
      expect(find.text('Xác nhận riêng'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Mua lại chọn vòng tròn, ẩn giá tư vấn và đổi CTA, 320px x$scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final transport = OrdersStub();
        final auth = testController(transport);
        addTearDown(auth.dispose);
        await loginFixture(auth);
        var consulted = 0, added = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: CustomerOrdersScreen(
              api: CheckoutApi(auth.api),
              onOrder: (_) async {},
              onBuy: (_) async {},
              onConsult: () => consulted++,
              onCartChanged: () => added++,
              onCart: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('orders-processing-badge')),
          findsOneWidget,
        );
        await filter(tester, 'delivered');
        await tester.ensureVisible(find.byKey(const ValueKey('reorder-103')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('reorder-103')));
        await tester.pumpAndSettle();
        expect(find.text('99.000đ × 1 Hộp'), findsNothing);
        final sheetScroll = find
            .descendant(
              of: find.byKey(const ValueKey('orders-reorder-sheet')),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('reorder-line-502')),
          120,
          scrollable: sheetScroll,
        );
        await tester.pumpAndSettle();
        await selectLine(tester, '502');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('reorder-buy')), findsNothing);
        expect(find.byKey(const ValueKey('reorder-add')), findsNothing);
        expect(find.byKey(const ValueKey('reorder-consult')), findsOneWidget);
        await selectLine(tester, '502');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('reorder-add')));
        await tester.pumpAndSettle();
        expect(transport.additions, 1);
        expect(added, 1);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('reorder-103')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('reorder-line-503')),
          140,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('orders-reorder-sheet')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await selectLine(tester, '503');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('reorder-consult')), findsNothing);
        expect(find.byKey(const ValueKey('reorder-buy')), findsOneWidget);
        expect(consulted, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('Mua ngay đi thẳng báo giá/checkout mua lại, không ghi giỏ', (
    tester,
  ) async {
    final transport = OrdersStub();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final api = CheckoutApi(auth.api);
    ReorderSelection? selection;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CustomerOrdersScreen(
          api: api,
          onOrder: (_) async {},
          onBuy: (s) async => selection = s,
          onConsult: () {},
          onCartChanged: () {},
          onCart: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await filter(tester, 'returns');
    await tester.tap(find.byKey(const ValueKey('reorder-105')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reorder-buy')));
    await tester.pumpAndSettle();
    expect(selection!.lineIds, ['501']);
    final checkout = CustomerCheckoutController(
      api,
      const [],
      CheckoutStorage(MemoryTokenStore(), 42),
      reorder: selection,
    );
    addTearDown(checkout.dispose);
    await checkout.initialize();
    await checkout.submit();
    expect(checkout.order, isNotNull);
    expect(transport.directQuotes, 2);
    expect(transport.directCreates, 1);
    expect(transport.additions, 0);
    expect(transport.seen.where((p) => p.contains('/cart')), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Thanh toán mở vé SePay; hủy đơn đã trả tiền hỏi xác nhận và cảnh báo hoàn tiền',
    (tester) async {
      final transport = OrdersStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      Uri? opened;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CustomerOrdersScreen(
            api: CheckoutApi(auth.api),
            onOrder: (_) async {},
            onBuy: (_) async {},
            openPayment: (uri) async {
              opened = uri;
              return true;
            },
            onConsult: () {},
            onCartChanged: () {},
            onCart: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('orders-pay-100')));
      await tester.pumpAndSettle();
      expect(opened!.fragment, 'signed-test-ticket');
      expect(transport.allOrders.first['TrangThaiThanhToan'], 0);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('cancel-101')),
        220,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('orders-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cancel-101')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Vui lòng liên hệ nhà thuốc để được hỗ trợ hoàn tiền',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Giữ đơn hàng'));
      await tester.pumpAndSettle();
      expect(transport.cancellations, 0);
      await tester.tap(find.byKey(const ValueKey('cancel-101')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('orders-confirm-cancel')));
      await tester.pumpAndSettle();
      expect(transport.cancellations, 1);
      expect(transport.allOrders[1]['TrangThaiThanhToan'], 1);
      expect(transport.allOrders[1]['TrangThaiDonHang'], 4);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'Mất phản hồi thêm giỏ khóa ghi lại; chọn tư vấn không được gửi POST',
    () async {
      final transport = OrdersStub()..failAdd = true;
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = CustomerReorderController(
        CheckoutApi(auth.api),
        '103',
      );
      addTearDown(controller.dispose);
      await controller.load();
      controller.toggle('502');
      expect(await controller.submit(immediate: false), isNull);
      expect(transport.additions, 0);
      controller.toggle('502');
      expect(await controller.submit(immediate: false), isNull);
      expect(controller.uncertain, isTrue);
      await controller.submit(immediate: false);
      expect(transport.additions, 1);
    },
  );

  testWidgets('Badge đang xử lý 0 được ẩn', (tester) async {
    final transport = OrdersStub()
      ..allOrders.removeWhere((i) => [0, 1].contains(i['TrangThaiDonHang']));
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CustomerOrdersScreen(
          api: CheckoutApi(auth.api),
          onOrder: (_) async {},
          onBuy: (_) async {},
          onConsult: () {},
          onCartChanged: () {},
          onCart: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('orders-processing-badge')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Ảnh Đơn của tôi và bảng mua lại bằng dữ liệu giả', (
    tester,
  ) async {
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
    final auth = testController(OrdersStub());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: CustomerOrdersScreen(
            api: CheckoutApi(auth.api),
            onOrder: (_) async {},
            onBuy: (_) async {},
            onConsult: () {},
            onCartChanged: () {},
            onCart: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async => tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('build/review').create(recursive: true);
      await File('build/review/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await capture('my-orders');
    await filter(tester, 'delivered');
    await tester.tap(find.byKey(const ValueKey('reorder-103')));
    await tester.pumpAndSettle();
    await capture('my-orders-reorder');
    await tester.tap(find.byKey(const ValueKey('reorder-line-502')));
    await tester.pumpAndSettle();
    await capture('my-orders-consult');
    final detail = await CheckoutApi(auth.api).orderDetail('103');
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: const ValueKey('detail-preview-app'),
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: CustomerOrderScreen(
            api: CheckoutApi(auth.api),
            initial: detail,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture('order-detail');
    final detailScroll = find
        .descendant(
          of: find.byKey(const ValueKey('order-detail-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Danh sách sản phẩm (1)'),
      220,
      scrollable: detailScroll,
    );
    await tester.pumpAndSettle();
    await capture('order-detail-products');
    await tester.scrollUntilVisible(
      find.text('Thông tin thanh toán'),
      220,
      scrollable: detailScroll,
    );
    await tester.pumpAndSettle();
    await capture('order-detail-payment');
    await tester.pumpWidget(const SizedBox());
  });
}
