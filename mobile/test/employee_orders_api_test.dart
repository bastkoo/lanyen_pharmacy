import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/app/app.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_orders_controller.dart';
import 'package:lan_yen_pharmacy/models/employee_order.dart';

import 'account_test.dart' show AccountStub;
import 'auth_test_support.dart';

Map<String, dynamic> serverOrder(
  String id,
  int status, {
  bool detail = false,
}) => {
  'MaDonHang': id,
  'TrangThaiDonHang': status,
  'NgayDat': '2026-12-01T10:20:00+07:00',
  'TongTien': '360000',
  'TienGiamGia': '20000',
  'TongThanhToan': '340000',
  'PhuongThucThanhToan': 0,
  'TrangThaiThanhToan': 0,
  'KhachHang': {'HoTen': 'Khách hàng từ API kiểm thử', 'SDT': '0900000000'},
  'GhiChu': 'Người nhận: Người nhận API · 0900000001\nGiao tận nơi: Địa chỉ đã lưu\nGhi chú đã lưu',
  if (detail)
    'items': [
      {
        'MaChiTiet': '9007199254740993',
        'TenThuoc': 'Sản phẩm từ chi tiết API',
        'SoLuong': 2,
        'DonViTinh': 'Hộp',
        'DonGia': '180000',
        'HinhAnh': 'https://example.invalid/api-product.png',
      },
    ],
};

class EmployeeApiStub extends AccountStub {
  EmployeeApiStub() : super(role: 1);
  bool fail = false, expired = false, paginate = false, forbidden = false;
  Completer<void>? processingHold;
  final employeeRequests = <Uri>[];
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (!uri.path.startsWith('/api/mobile/employee/')) {
      return super.send(uri, method, headers, body: body);
    }
    employeeRequests.add(uri);
    requests.add((uri: uri, method: method, headers: headers, body: body));
    expect(method, 'GET');
    expect(headers['Authorization'], startsWith('Bearer '));
    expect(headers.containsKey('Cookie'), false);
    if (forbidden) return const ApiResponse(403, '{"code":"FORBIDDEN"}');
    if (expired) {
      expired = false;
      return const ApiResponse(401, '{"code":"TOKEN_EXPIRED"}');
    }
    if (fail) return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
    ApiResponse result(Map<String, dynamic> value) =>
        ApiResponse(200, jsonEncode(value));
    if (uri.path.endsWith('/home')) {
      return result({
        'code': 'EMPLOYEE_HOME',
        'pending_count': 6,
        'items': [serverOrder('10', 1)],
      });
    }
    if (uri.path.endsWith('/detail')) {
      final id = uri.pathSegments[uri.pathSegments.length - 2];
      return result({
        'code': 'EMPLOYEE_ORDER_DETAIL',
        'order': serverOrder(id, 2, detail: true),
      });
    }
    final status = uri.queryParameters['status']!;
    if (status == 'processing' && processingHold != null) {
      await processingHold!.future;
    }
    final page = int.parse(uri.queryParameters['page']!);
    return result({
      'code': 'EMPLOYEE_ORDERS_LISTED',
      'status': status,
      'page': page,
      'per_page': 20,
      'pages': paginate ? 2 : 1,
      'total': paginate ? 21 : 1,
      'items': paginate
          ? [
              for (var i = page == 1 ? 1 : 21; i <= (page == 1 ? 20 : 21); i++)
                serverOrder('$i', 1),
            ]
          : [
              serverOrder(
                status == 'processing' ? '10' : '20',
                status == 'processing' ? 0 : 2,
              ),
            ],
    });
  }
}

void main() {
  test(
    'Parse BIGINT, giờ Việt Nam và snapshot người nhận; không suy giá hiện tại',
    () {
      final json = serverOrder('9007199254740993', 0, detail: true);
      json['TongThanhToan'] = '9007199254740993';
      final order = EmployeeOrderPreview.fromJson(json, detail: true);
      expect(order.id, '9007199254740993');
      expect(order.total, BigInt.parse('9007199254740993'));
      expect(order.placedAtLabel, '10:20 · 01/12/2026');
      expect(order.recipient, 'Người nhận API');
      expect(order.recipientPhone, '0900000001');
      expect(order.address, 'Địa chỉ đã lưu');
      expect(order.note, 'Ghi chú đã lưu');
      expect(
        order.items!.single.image,
        'https://example.invalid/api-product.png',
      );
      expect(
        () => EmployeeOrderPreview.fromJson({
          ...json,
          'items': null,
        }, detail: true),
        throwsFormatException,
      );
      expect(
        () => EmployeeOrderPreview.fromJson({
          ...json,
          'MaDonHang': '9223372036854775808',
        }),
        throwsFormatException,
      );
    },
  );

  test('GET JWT được refresh một lần, phân trang và lỗi không biến thành danh sách rỗng', () async {
    final transport = EmployeeApiStub()..paginate = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeOrdersController(auth);
    addTearDown(controller.dispose);
    transport.expired = true;
    await controller.loadHome();
    expect(controller.pendingCount, 6);
    expect(transport.refreshCount, 1);
    await controller.load(reset: true);
    expect(controller.orders!.length, 20);
    expect(controller.hasMore, true);
    transport.fail = true;
    await controller.load();
    expect(controller.orders!.length, 20);
    expect(controller.error, isNotNull);
    expect(controller.page, 1);
    transport.fail = false;
    await controller.retry();
    expect(controller.orders!.length, 21);
    expect(controller.hasMore, false);
    expect(controller.error, isNull);
  });

  test(
    'Phản hồi bộ lọc cũ không ghi đè bộ lọc mới; kết thúc phiên xóa dữ liệu',
    () async {
      final transport = EmployeeApiStub()..processingHold = Completer<void>();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = EmployeeOrdersController(auth);
      addTearDown(controller.dispose);
      final old = controller.load(reset: true);
      await controller.filter('shipping');
      expect(controller.orders!.single.id, '20');
      transport.processingHold!.complete();
      await old;
      expect(controller.orders!.single.id, '20');
      await auth.logout();
      expect(controller.orders, isNull);
      expect(controller.homeOrders, isNull);
    },
  );

  testWidgets(
    'Ứng dụng lấy tổng quan, nhóm đơn và chi tiết sản phẩm từ API JWT mới',
    (tester) async {
      final transport = EmployeeApiStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(PharmacyApp(controller: auth));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('employee-pending-count')))
            .data,
        '6',
      );
      expect(find.text('Khách hàng từ API kiểm thử'), findsOneWidget);
      expect(find.text('10:20 · 01/12/2026'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('employee-tab-1')));
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('employee-processing-order-#10'));
      await tester.ensureVisible(card);
      await tester.tap(find.text('#10'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('employee-order-detail')),
        findsOneWidget,
      );
      expect(find.text('Sản phẩm từ chi tiết API'), findsOneWidget);
      expect(find.text('Địa chỉ đã lưu'), findsOneWidget);
      expect(
        transport.employeeRequests.any(
          (uri) => uri.path == '/api/mobile/employee/orders/10/detail',
        ),
        true,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('employee-filter-shipping')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('employee-filter-shipping')));
      await tester.pumpAndSettle();
      expect(find.text('#20'), findsOneWidget);
      expect(find.text('#10'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('employee-processing-order-#20')),
      );
      await tester.pumpAndSettle();
      transport.forbidden = true;
      await tester.drag(find.byType(ListView).first, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text('Sản phẩm từ chi tiết API'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Khách hàng từ API kiểm thử'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
