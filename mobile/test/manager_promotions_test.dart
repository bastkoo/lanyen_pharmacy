import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/manager/manager_promotions_screen.dart';
import 'package:lan_yen_pharmacy/features/manager/manager_promotions_controller.dart';
import 'package:lan_yen_pharmacy/models/manager_promotion.dart';

import 'auth_test_support.dart';

Map<String, dynamic> programFixture(int id) => {
  'MaChuongTrinh': id,
  'TenChuongTrinh': 'Chương trình kiểm thử $id',
  'NgayBatDau': id == 1
      ? '2026-12-01'
      : id == 2
      ? '2026-12-20'
      : '2026-11-01',
  'NgayKetThuc': id == 1
      ? '2026-12-10'
      : id == 2
      ? '2026-12-31'
      : '2026-11-30',
};
Map<String, dynamic> productFixture(int id) => {
  'MaThuoc': id,
  'TenThuoc': 'Thuốc kiểm thử khuyến mãi $id',
  'MaVach': '893000000000$id',
  'HinhAnh': '',
  'TongSoLuongTon': 150,
  'TonConHan': id == 2 ? 0 : 120,
  'HanGanNhat': id == 2 ? null : '2027-03-01',
};

class PromotionsTransport extends AuthStubTransport {
  PromotionsTransport() : super(role: 2);
  final configurations = <int, Map<String, dynamic>>{};
  final writes = <Map<String, dynamic>>[];
  bool loseResponse = false;
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (!uri.path.startsWith('/api/mobile/manager/promotions')) {
      return super.send(uri, method, headers, body: body);
    }
    expect(headers['Authorization'], startsWith('Bearer '));
    expect(headers.containsKey('Cookie'), false);
    ApiResponse json(Map<String, dynamic> value) =>
        ApiResponse(200, jsonEncode({...value, 'as_of': '2026-12-07'}));
    if (method == 'POST') {
      writes.add(Map.from(body!));
      if (uri.path.endsWith('/delete') && uri.path.contains('/items/')) {
        final id = int.parse(uri.pathSegments[uri.pathSegments.length - 2]);
        if (!configurations.containsKey(id)) {
          return const ApiResponse(404, '{"code":"PROMOTION_ITEM_NOT_FOUND"}');
        }
        configurations.remove(id);
        return json({'code': 'PROMOTION_ITEM_DELETED'});
      }
      if (uri.path.endsWith('/items') ||
          uri.path.endsWith('/update') && uri.path.contains('/items/')) {
        final id =
            body['MaThuoc'] as int? ??
            int.parse(uri.pathSegments[uri.pathSegments.length - 2]);
        configurations[id] = {
          'MaChuongTrinh': 1,
          'MaThuoc': id,
          'LoaiGiamGia': body['LoaiGiamGia'],
          'GiaTriGiam': (body['GiaTriGiam'] as num).toStringAsFixed(2),
          'SoLuong': body['SoLuong'],
        };
        if (loseResponse) {
          return const ApiResponse(503, '{"code":"DATABASE_UNAVAILABLE"}');
        }
        return json({
          'code': uri.path.endsWith('/items')
              ? 'PROMOTION_ITEM_CREATED'
              : 'PROMOTION_ITEM_UPDATED',
          'item': configurations[id],
        });
      }
      return json({
        'code': uri.path.endsWith('/update')
            ? 'PROMOTION_UPDATED'
            : 'PROMOTION_CREATED',
        'promotion': {...programFixture(1), ...body},
      });
    }
    if (uri.path.endsWith('/products')) {
      return json({
        'code': 'PROMOTION_PRODUCTS',
        'page': 1,
        'pages': 1,
        'total': 2,
        'items': [productFixture(1), productFixture(2)],
      });
    }
    if (RegExp(r'/items/\d+$').hasMatch(uri.path)) {
      final id = int.parse(uri.pathSegments.last);
      if (!configurations.containsKey(id)) {
        return const ApiResponse(404, '{"code":"PROMOTION_ITEM_NOT_FOUND"}');
      }
      return json({
        'code': 'PROMOTION_ITEM_FOUND',
        'item': {...productFixture(id), ...configurations[id]!},
      });
    }
    if (uri.path.endsWith('/items')) {
      return json({
        'code': 'PROMOTION_ITEMS_LISTED',
        'page': 1,
        'pages': 1,
        'total': configurations.length,
        'items': [
          for (final entry in configurations.entries)
            {...productFixture(entry.key), ...entry.value},
        ],
      });
    }
    if (uri.path.endsWith('/promotions')) {
      return json({
        'code': 'PROMOTIONS_LISTED',
        'page': 1,
        'pages': 1,
        'total': 3,
        'items': [for (var i = 1; i <= 3; i++) programFixture(i)],
      });
    }
    return json({'code': 'PROMOTION_FOUND', 'promotion': programFixture(1)});
  }
}

void main() {
  test('Mất phản hồi lưu không báo thành công và không tự gửi lại', () async {
    final transport = PromotionsTransport()..loseResponse = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final state = ManagerPromotionsController(auth, id: 1);
    addTearDown(state.dispose);
    await state.load();
    final product = state.products.first;
    expect(
      await state.saveItem(product, {
        'LoaiGiamGia': true,
        'GiaTriGiam': 10,
        'SoLuong': 20,
      }, updating: false),
      false,
    );
    expect(transport.writes, hasLength(1));
    expect(state.errors['save'], isNotNull);
    final actual = await state.configuration(product);
    expect(actual!.$2, true);
    expect(actual.$1.quota, 20);
    expect(transport.writes, hasLength(1));
  });
  test('Ba trạng thái theo ngày máy chủ, gồm ngày kết thúc', () {
    final today = DateTime(2026, 12, 7);
    expect(
      ManagerPromotion.fromJson(programFixture(1), today).status,
      'active',
    );
    expect(
      ManagerPromotion.fromJson(programFixture(2), today).status,
      'upcoming',
    );
    expect(ManagerPromotion.fromJson(programFixture(3), today).status, 'ended');
    expect(
      ManagerPromotion.fromJson(
        programFixture(1),
        DateTime(2026, 12, 10),
      ).status,
      'active',
    );
  });
  test(
    'Tính ngày hết hạn và thông báo sản phẩm còn hạn trong khoảng 5 tháng',
    () {
      final today = DateTime(2026, 12, 7);
      final near = PromotionProduct.fromJson(productFixture(1), asOf: today);
      expect(near.daysUntilExpiry, 84);
      expect(near.isNearExpiry, true);
      expect(near.nearExpiryNotice, 'Còn 120 sản phẩm hết hạn sau 84 ngày');
      final todayExpiry = PromotionProduct.fromJson({
        ...productFixture(2),
        'HanGanNhat': '2026-12-07',
        'TonConHan': 15,
      }, asOf: today);
      expect(todayExpiry.nearExpiryNotice, 'Còn 15 sản phẩm hết hạn hôm nay');
      final far = PromotionProduct.fromJson({
        ...productFixture(3),
        'HanGanNhat': '2027-10-01',
      }, asOf: today);
      expect(far.isNearExpiry, false);
      expect(far.nearExpiryNotice, isNull);
    },
  );
  test(
    'Cấu hình tiền giữ giá trị, số lượng 0; đọc lại nhận cấu hình đã lưu',
    () async {
      final transport = PromotionsTransport();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final state = ManagerPromotionsController(auth, id: 1);
      addTearDown(state.dispose);
      await state.load();
      final product = state.products.first;
      final target = await state.configuration(product);
      expect(target!.$2, false);
      expect(
        await state.saveItem(product, {
          'LoaiGiamGia': false,
          'GiaTriGiam': 1250.5,
          'SoLuong': 0,
        }, updating: false),
        true,
      );
      expect(state.chosen.single.discount, '1250.50');
      expect(state.chosen.single.discountLabel, 'Giảm 1.251đ');
      expect(
        PromotionProduct.fromJson({
          ...productFixture(1),
          'LoaiGiamGia': false,
          'GiaTriGiam': '15000.00',
          'SoLuong': 5,
        }).discountLabel,
        'Giảm 15.000đ',
      );
      expect(
        PromotionProduct.fromJson({
          ...productFixture(1),
          'LoaiGiamGia': false,
          'GiaTriGiam': '1250.49',
          'SoLuong': 5,
        }).discountLabel,
        'Giảm 1.250đ',
      );
      expect(state.chosen.single.quota, 0);
      final actual = await state.configuration(product);
      expect(actual!.$2, true);
      await auth.logout();
      expect(state.chosen, isEmpty);
      expect(state.program, isNull);
    },
  );
  testWidgets(
    'Dấu cộng mở cấu hình, chặn % sai và lưu thuốc vào chương trình',
    (tester) async {
      final transport = PromotionsTransport();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ManagerPromotionDetailScreen(auth: auth, id: 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mã vạch: 8930000000001'), findsOneWidget);
      expect(find.text('Mã thuốc #1'), findsNothing);
      expect(find.textContaining('Tổng tồn:'), findsNothing);
      expect(find.textContaining('HSD gần nhất'), findsNothing);
      expect(find.text('Tổng còn lại (còn hạn): 120 sản phẩm'), findsWidgets);
      expect(find.text('Còn 120 sản phẩm hết hạn sau 84 ngày'), findsWidgets);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('promotion-configure-2')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Hết tồn còn hạn — không thể thêm'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('promotion-configure-2')),
            )
            .onPressed,
        isNull,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('promotion-configure-1')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('promotion-configure-1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Giảm phần trăm'));
      await tester.tap(find.text('Giảm phần trăm'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '101');
      await tester.enterText(find.byType(TextFormField).at(1), '5');
      await tester.ensureVisible(find.text('Lưu cấu hình khuyến mãi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu cấu hình khuyến mãi'));
      await tester.pumpAndSettle();
      expect(transport.writes, isEmpty);
      await tester.enterText(find.byType(TextFormField).first, '20');
      await tester.ensureVisible(find.text('Lưu cấu hình khuyến mãi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu cấu hình khuyến mãi'));
      await tester.pumpAndSettle();
      expect(transport.writes.length, 1);
      expect(transport.configurations[1]!['GiaTriGiam'], '20.00');
      await tester.scrollUntilVisible(
        find.text('Đã chọn (1)'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đã chọn (1)'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Giảm 20%'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Giảm 20%'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('promotion-swipe-1')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('promotion-delete-1')));
      await tester.pumpAndSettle();
      expect(find.text('Xóa khỏi chương trình?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
      await tester.pumpAndSettle();
      expect(find.text('Đã chọn (0)'), findsOneWidget);
      expect(transport.configurations.containsKey(1), false);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Chữ 200% màn 320px và bảng cấu hình không tràn', (tester) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = testController(PromotionsTransport());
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
        home: ManagerPromotionDetailScreen(auth: auth, id: 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('promotion-configure-1')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('promotion-configure-1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu cấu hình khuyến mãi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Ảnh dựng chương trình, chọn thuốc và bảng cấu hình', (
    tester,
  ) async {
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
    final transport = PromotionsTransport();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: ManagerPromotionsScreen(auth: auth),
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
    await capture('manager-promotions');
    await tester.tap(find.text('Chương trình kiểm thử 1'));
    await tester.pumpAndSettle();
    await capture('manager-promotion-detail');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('promotion-configure-1')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('promotion-configure-1')));
    await tester.pumpAndSettle();
    await capture('manager-promotion-configuration');
    expect(tester.takeException(), isNull);
  });
}
