import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_orders_controller.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_order_detail_screen.dart';
import 'package:lan_yen_pharmacy/models/employee_order.dart';

import 'account_test.dart' show AccountStub;
import 'auth_test_support.dart';
import 'employee_orders_api_test.dart' show serverOrder;

class OrderActionStub extends AccountStub {
  OrderActionStub() : super(role: 1);
  final order = serverOrder('10', 1, detail: true);
  bool loseResponse = false, failReads = false;
  Completer<void>? actionHold;
  final searches = <String>[];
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
    ApiResponse result(Map<String, dynamic> value) =>
        ApiResponse(200, jsonEncode(value));
    if (method == 'POST') {
      writes++;
      expect(headers['Authorization'], startsWith('Bearer '));
      if (actionHold != null) await actionHold!.future;
      final cancel = uri.path.endsWith('/cancel');
      if (!cancel && body!['from_status'] != order['TrangThaiDonHang']) {
        return const ApiResponse(409, '{"code":"ORDER_STATE_CHANGED"}');
      }
      order['TrangThaiDonHang'] = cancel ? 4 : body!['to_status'];
      if (order['TrangThaiDonHang'] == 3) order['TrangThaiThanhToan'] = 1;
      if (loseResponse) throw TimeoutException('Isolated lost acknowledgement');
      return result({
        'code': cancel ? 'EMPLOYEE_ORDER_CANCELLED' : 'EMPLOYEE_ORDER_UPDATED',
        'order': order,
      });
    }
    if (failReads) {
      return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
    }
    if (uri.path.endsWith('/detail')) {
      return result({'code': 'EMPLOYEE_ORDER_DETAIL', 'order': order});
    }
    if (uri.path.endsWith('/home')) {
      return result({
        'code': 'EMPLOYEE_HOME',
        'pending_count': order['TrangThaiDonHang'] == 1 ? 1 : 0,
        'items': order['TrangThaiDonHang'] == 1 ? [order] : [],
      });
    }
    final status = uri.queryParameters['status']!;
    searches.add(uri.queryParameters['search'] ?? '');
    final matches = status == 'processing'
        ? [0, 1].contains(order['TrangThaiDonHang'])
        : order['TrangThaiDonHang'] == 2;
    return result({
      'code': 'EMPLOYEE_ORDERS_LISTED',
      'status': status,
      'page': 1,
      'per_page': 20,
      'pages': matches ? 1 : 0,
      'total': matches ? 1 : 0,
      'items': matches ? [order] : [],
    });
  }
}

void main() {
  test('Tìm tên/SĐT/mã gửi query và giữ tìm kiếm khi đổi bộ lọc', () async {
    final transport = OrderActionStub();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeOrdersController(auth);
    addTearDown(controller.dispose);
    for (final term in ['Nguyễn An', '090-123-4567', '#10']) {
      await controller.searchFor(term);
      expect(transport.searches.last, term);
    }
    await controller.filter('shipping');
    expect(transport.searches.last, '#10');
  });

  test('Chặn ghi trùng và không tự phát lại POST khi mất phản hồi', () async {
    final transport = OrderActionStub()
      ..actionHold = Completer<void>()
      ..loseResponse = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeOrdersController(auth);
    addTearDown(controller.dispose);
    final order = EmployeeOrderPreview.fromJson(transport.order);
    final first = controller.updateOrder(order);
    await controller.updateOrder(order);
    expect(transport.writes, 1);
    transport.actionHold!.complete();
    await first;
    expect(transport.writes, 1);
    expect(transport.order['TrangThaiDonHang'], 2);
    expect(controller.uncertain, isEmpty);
    expect(controller.actionMessage, contains('xác minh'));
  });

  test('Mất phản hồi và không đọc đối chiếu được thì khóa thao tác đến khi có dữ liệu mới', () async {
    final transport = OrderActionStub()
      ..loseResponse = true
      ..failReads = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = EmployeeOrdersController(auth);
    addTearDown(controller.dispose);
    final order = EmployeeOrderPreview.fromJson(transport.order);
    await controller.cancelOrder(order);
    expect(controller.uncertain, contains('10'));
    await controller.cancelOrder(order);
    expect(transport.writes, 1);
    expect(controller.actionMessage, contains('Chưa xác định'));
  });

  test(
    'Ghi thành công nhưng tải lại thất bại vẫn giữ thông báo đã thành công',
    () async {
      final transport = OrderActionStub()..failReads = true;
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = EmployeeOrdersController(auth);
      addTearDown(controller.dispose);
      await controller.updateOrder(
        EmployeeOrderPreview.fromJson(transport.order),
      );
      expect(transport.writes, 1);
      expect(transport.order['TrangThaiDonHang'], 2);
      expect(controller.actionMessage, contains('đã thành công'));
      expect(controller.error, isNotNull);
    },
  );

  for (final scale in [1.0, 2.3]) {
    for (final status in [0, 1, 2]) {
      for (final pickup in [false, true]) {
        testWidgets(
          'Thanh dưới cố định, trạng thái=$status, nhận tại quầy=$pickup, chữ=$scale',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(390, 1100);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final json = serverOrder('30', status, detail: true);
            if (pickup) json['GhiChu'] = 'Người nhận: Khách kiểm thử · 0900000000\nNhận tại nhà thuốc: Lan Yến';
            final order = EmployeeOrderPreview.fromJson(json);
            var updates = 0;
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light,
                home: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: EmployeeOrderDetailScreen(
                    order: order,
                    onUpdate: (_) async {
                      updates++;
                    },
                    onCancel: (_) async {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final cancel = find.byKey(const ValueKey('employee-cancel-#30'));
            final update = find.byKey(const ValueKey('employee-update-#30'));
            expect(cancel, findsOneWidget);
            final before = tester.getTopLeft(cancel);
            await tester.drag(find.byType(ListView), const Offset(0, -450));
            await tester.pumpAndSettle();
            expect(tester.getTopLeft(cancel), before);
            if (status == 0 && !pickup) {
              expect(update, findsNothing);
            } else {
              expect(update, findsOneWidget);
              await tester.tap(update);
              await tester.pumpAndSettle();
              expect(updates, 0);
              final submit = find.descendant(
                of: find.byType(AlertDialog),
                matching: find.byType(FilledButton),
              );
              await tester.ensureVisible(submit);
              final callback = tester.widget<FilledButton>(submit).onPressed!;
              callback();
              callback();
              await tester.pumpAndSettle();
              expect(updates, 1);
              expect(find.byType(EmployeeOrderDetailScreen), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }
}
