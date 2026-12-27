import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/app/app_router.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_cart_controller.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_cart_screen.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_home_controller.dart';
import 'package:lan_yen_pharmacy/models/catalog.dart';
import 'package:lan_yen_pharmacy/models/customer_cart.dart';

import 'auth_test_support.dart';
import 'customer_home_test.dart' show catalogFixture, productFixture;

// Tự dọn timer của controller khi cây Widget bị tháo trong kiểm thử.
class _HomeOwner extends StatefulWidget {
  const _HomeOwner({required this.home, required this.child});
  final CustomerHomeController home;
  final Widget child;
  @override
  State<_HomeOwner> createState() => _HomeOwnerState();
}

class _HomeOwnerState extends State<_HomeOwner> {
  @override
  Widget build(BuildContext context) => widget.child;
  @override
  void dispose() {
    widget.home.dispose();
    super.dispose();
  }
}

void main() {
  test('Giỏ bỏ qua dòng hết hàng khi tự chọn, chọn tất cả và chạm', () async {
    final transport = catalogFixture();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      cartApi: CartApi(auth.api),
      guestCart: auth.guestCart,
    );
    addTearDown(home.dispose);
    for (final id in [1, 2]) {
      final product = CatalogProduct.fromJson(productFixture(id));
      await home.addToCart(product, product.displayPrice!);
    }
    void stop(int id) {
      final data = productFixture(id);
      for (final unit in data['DonViGia'] as List) {
        unit['ConHang'] = false;
      }
      transport.catalogData['products/$id'] = {'product': data};
    }

    stop(1);
    final controller = CustomerCartController(home);
    addTearDown(controller.dispose);
    await controller.refresh();
    expect(controller.selected, {102});
    expect(controller.summary!.total, BigInt.from(99000));
    expect(controller.canBuy, isTrue);
    controller.toggle(101);
    expect(controller.selected, {102});
    controller.selectAll();
    await controller.refresh();
    expect(controller.selected, isEmpty);
    controller.selectAll();
    await controller.refresh();
    expect(controller.selected, {102});
    stop(2);
    await controller.refresh();
    expect(controller.selected, isEmpty);
    expect(controller.allSelected, isFalse);
    expect(controller.canBuy, isFalse);
  });

  testWidgets(
    'Sản phẩm đã qua tư vấn trong giỏ có giá, tổng tiền và được mua cùng các dòng khác',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final transport = catalogFixture();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      transport.catalogData['products/1']!['product'] = {
        ...productFixture(1),
        'PhanLoai': true,
      };
      for (final id in [1, 2]) {
        transport.cartItems.add({
          'MaThuoc': id,
          'MaDonGia': 100 + id,
          'SoLuong': 1,
          'TenThuoc': 'Sản phẩm kiểm thử $id',
        });
      }
      final home = CustomerHomeController(
        CatalogApi(auth.api.client),
        cartApi: CartApi(auth.api),
        guestCart: auth.guestCart,
        customerId: auth.user!.id,
      );
      await home.loadCart();
      List<int>? checkout;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: _HomeOwner(
            home: home,
            child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: CustomerCartScreen(
                home: home,
                onContinue: () {},
                onCheckout: (ids) => checkout = ids,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa tính được'), findsNothing);
      expect(find.text('Cần dược sĩ tư vấn'), findsNothing);
      expect(find.text('198.000đ'), findsOneWidget);
      expect(find.text('Dự kiến +198 xu'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('cart-buy')))
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('cart-price-101')),
        160,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('customer-cart')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('cart-price-101'))).data,
        '99.000đ',
      );
      expect(home.cart!.items.length, 2);
      expect(transport.cartItems.length, 2);
      await tester.tap(find.byKey(const ValueKey('cart-buy')));
      expect(checkout, [101, 102]);
      expect(
        transport.requests.where(
          (r) =>
              r.uri.path.endsWith('/items/remove') ||
              r.uri.path.endsWith('/items/update'),
        ),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Điểm thưởng quay lại đúng tab tài khoản', (tester) async {
    final auth = testController(catalogFixture());
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppRouter(controller: auth),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('customer-tab-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('customer-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('customer-account')), findsOneWidget);
    expect(find.byKey(const ValueKey('customer-rewards')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  for (final fromAccount in [false, true]) {
    testWidgets(
      'Quay lại giỏ từ thanh điều hướng về ${fromAccount ? 'tài khoản' : 'trang chủ'}',
      (tester) async {
        final auth = testController(catalogFixture());
        addTearDown(auth.dispose);
        if (fromAccount) {
          await loginFixture(auth);
        } else {
          await auth.restoreSession();
        }
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: AppRouter(controller: auth),
          ),
        );
        await tester.pumpAndSettle();
        if (fromAccount) {
          await tester.tap(find.byKey(const ValueKey('customer-tab-4')));
          await tester.pumpAndSettle();
        }
        final previous = find.byKey(
          ValueKey(fromAccount ? 'customer-account' : 'customer-home-content'),
        );
        expect(previous, findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('customer-tab-3')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('cart-back')));
        await tester.pumpAndSettle();
        expect(previous, findsOneWidget);
        expect(find.byKey(const ValueKey('products-search')), findsNothing);
        await tester.tap(find.byKey(const ValueKey('customer-tab-3')));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(previous, findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final fromDetail in [false, true]) {
    testWidgets(
      'Giỏ quay lại ${fromDetail ? 'chi tiết' : 'kết quả tìm kiếm'} và giữ trang nguồn',
      (tester) async {
        final transport = catalogFixture();
        final auth = testController(transport);
        addTearDown(auth.dispose);
        await auth.restoreSession();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: AppRouter(controller: auth),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('home-search')),
          'vitamin',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        final search = find.byKey(const ValueKey('products-search'));
        final sourceElement = tester.element(search);
        if (fromDetail) {
          await tester.ensureVisible(find.text('Sản phẩm kiểm thử 3'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Sản phẩm kiểm thử 3'));
          await tester.pumpAndSettle();
        }
        final reads = transport.requests
            .where((r) => r.uri.path == '/api/mobile/catalog/products')
            .length;
        await tester.tap(
          find.byKey(ValueKey(fromDetail ? 'detail-cart' : 'products-cart')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('cart-back')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('cart-back')));
        await tester.pumpAndSettle();
        if (fromDetail) {
          expect(find.text('Chi tiết sản phẩm'), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        expect(tester.element(search), same(sourceElement));
        expect(tester.widget<TextField>(search).controller!.text, 'vitamin');
        expect(
          transport.requests
              .where((r) => r.uri.path == '/api/mobile/catalog/products')
              .length,
          reads,
        );
        expect(find.byKey(const ValueKey('cart-back')), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  test(
    'Mức giảm % theo chương trình; giảm tiền mặt không tự đổi thành phần trăm',
    () {
      CartLine line(Map<String, dynamic> promotion) => CartLine.fromJson({
        'MaThuoc': 1,
        'MaDonGia': 101,
        'SoLuong': 1,
        'TenThuoc': 'Thuốc kiểm thử',
        'KhuyenMai': promotion,
      });
      expect(
        line({'LoaiGiamGia': true, 'GiaTriGiam': '15.50'}).discountPercent,
        '15.5',
      );
      expect(
        line({'LoaiGiamGia': true, 'GiaTriGiam': '15.00'}).discountPercent,
        '15',
      );
      expect(
        line({'LoaiGiamGia': false, 'GiaTriGiam': '5000'}).discountPercent,
        isNull,
      );
      expect(
        line({'LoaiGiamGia': true, 'GiaTriGiam': '101'}).discountPercent,
        isNull,
      );
    },
  );
  test(
    'Đổi sang đơn vị đã có trong giỏ khách sẽ gộp lượng, không tạo dòng trùng',
    () async {
      final transport = catalogFixture();
      final data = productFixture(1);
      data['DonViGia'] = [
        ...data['DonViGia'] as List,
        {
          'MaDonGia': 201,
          'DonViTinh': 'Vỉ',
          'GiaBan': 20000,
          'GiaKhuyenMai': 18000,
          'SoLuongKhuyenMai': 4,
          'ConHang': true,
        },
      ];
      transport.catalogData['products/1'] = {
        'code': 'PRODUCT_FOUND',
        'product': data,
      };
      final auth = testController(transport);
      addTearDown(auth.dispose);
      final home = CustomerHomeController(
        CatalogApi(auth.api.client),
        cartApi: CartApi(auth.api),
        guestCart: auth.guestCart,
      );
      addTearDown(home.dispose);
      final product = CatalogProduct.fromJson(data);
      for (final price in product.prices) {
        await home.addToCart(product, price);
      }
      final controller = CustomerCartController(home);
      addTearDown(controller.dispose);
      await controller.refresh();
      expect(
        await home.editCart(controller.lines.first, 1, destinationId: 201),
        isTrue,
      );
      await controller.refresh();
      expect(home.cart!.items.length, 1);
      expect(home.cart!.items.single.unitId, 201);
      expect(home.cart!.items.single.quantity, 2);
      expect(home.cart!.productCount, 1);
      expect(controller.summary!.total, BigInt.from(36000));
    },
  );
  test('Tổng giảm giá chỉ áp dụng một phần số lượng, không nhân giá giảm cho cả dòng', () {
    final cart = CustomerCart.fromJson({
      'code': 'CART_LISTED',
      'authenticated': false,
      'total': '318000',
      'estimated_points': '318',
      'items': [
        {
          'MaThuoc': 1,
          'MaDonGia': 101,
          'SoLuong': 3,
          'TenThuoc': 'A',
          'GiaBan': '99000',
          'GiaGoc': '120000',
          'ThanhTien': '318000',
          'SoLuongKhuyenMai': 2,
          'KhuyenMai': {'TenChuongTrinh': 'Ưu đãi'},
        },
      ],
    });
    expect(cart.savings, BigInt.from(42000));
    expect(cart.items.single.promotionalQuantity, 2);
  });

  test('Giỏ khách: chọn sản phẩm tính lại tiền/xu; đổi đơn vị, giảm về không và lỗi báo giá', () async {
    final transport = catalogFixture();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      cartApi: CartApi(auth.api),
      guestCart: auth.guestCart,
    );
    addTearDown(home.dispose);
    for (final id in [1, 2]) {
      final product = CatalogProduct.fromJson(productFixture(id));
      await home.addToCart(product, product.displayPrice!);
    }
    final controller = CustomerCartController(home);
    addTearDown(controller.dispose);
    await controller.refresh();
    expect(controller.summary!.total, BigInt.from(198000));
    expect(controller.summary!.estimatedPoints, BigInt.from(198));
    controller.toggle(101);
    await controller.refresh();
    expect(controller.summary!.total, BigInt.from(99000));
    expect(controller.summary!.estimatedPoints, BigInt.from(99));
    controller.selectAll();
    await controller.refresh();
    expect(controller.selected.length, 2);
    controller.selectAll();
    await controller.refresh();
    expect(controller.canBuy, isFalse);
    expect(controller.summary!.total, BigInt.zero);
    expect(await home.editCart(controller.lines.first, 0), isTrue);
    await controller.refresh();
    expect((await auth.guestCart.read())['items'].length, 1);
    transport.cartFailure = 'DATABASE_UNAVAILABLE';
    await controller.refresh();
    expect(controller.error, isNotNull);
    expect(controller.canBuy, isFalse);
  });

  test('Giỏ JWT sửa/xóa đúng dòng; không sửa localStorage giỏ khách', () async {
    final transport = catalogFixture();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    transport.cartItems.add({
      'MaThuoc': 1,
      'MaDonGia': 101,
      'SoLuong': 2,
      'TenThuoc': 'A',
    });
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      cartApi: CartApi(auth.api),
      guestCart: auth.guestCart,
      customerId: auth.user!.id,
    );
    addTearDown(home.dispose);
    await home.loadCart();
    expect(await home.editCart(home.cart!.items.single, 3), isTrue);
    expect(transport.cartItems.single['SoLuong'], 3);
    expect(await home.editCart(home.cart!.items.single, 0), isTrue);
    expect(transport.cartItems, isEmpty);
    expect((await auth.guestCart.read())['items'], isEmpty);
    for (final request in transport.requests.where(
      (r) =>
          r.uri.path.endsWith('/items/update') ||
          r.uri.path.endsWith('/items/remove'),
    )) {
      expect(request.headers['Authorization'], startsWith('Bearer '));
    }
  });

  for (final size in [const Size(390, 1000), const Size(320, 800)]) {
    testWidgets(
      'Giỏ $size: ưu đãi, vuốt mở xóa, giảm về không và bottom cố định',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = testController(catalogFixture());
        addTearDown(auth.dispose);
        final home = CustomerHomeController(
          CatalogApi(auth.api.client),
          cartApi: CartApi(auth.api),
          guestCart: auth.guestCart,
        );
        for (final id in [1, 2]) {
          final product = CatalogProduct.fromJson(productFixture(id));
          await home.addToCart(product, product.displayPrice!);
        }
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: _HomeOwner(
              home: home,
              child: MediaQuery(
                data: MediaQueryData(
                  textScaler: TextScaler.linear(size.width == 320 ? 2 : 1),
                ),
                child: CustomerCartScreen(
                  home: home,
                  onContinue: () {},
                  onCheckout: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final card = find.byKey(const ValueKey('cart-line-101'));
        await tester.scrollUntilVisible(
          card,
          160,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('customer-cart')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Đang ưu đãi'), findsAtLeastNWidgets(1));
        expect(find.textContaining('Flash sale'), findsNothing);
        expect(find.textContaining('Đổi xu'), findsNothing);
        expect(find.text('Dự kiến +198 xu'), findsOneWidget);
        for (final box in tester.widgetList<Checkbox>(find.byType(Checkbox))) {
          expect(box.shape, isA<CircleBorder>());
        }
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('cart-quantity-control-101')),
            matching: find.byType(VerticalDivider),
          ),
          findsNWidgets(2),
        );
        final oldPrice = tester.widget<Text>(
          find.byKey(const ValueKey('cart-original-101')),
        );
        expect(oldPrice.style!.fontSize, lessThan(18));
        expect(oldPrice.style!.decoration, TextDecoration.lineThrough);
        final oldTotal = tester.widget<Text>(
          find.byKey(const ValueKey('cart-original-total')),
        );
        final newTotal = tester.widget<Text>(
          find.byKey(const ValueKey('cart-total')),
        );
        expect(oldTotal.data, '240.000đ');
        expect(oldTotal.style!.fontSize, lessThan(newTotal.style!.fontSize!));
        expect(oldTotal.style!.decoration, TextDecoration.lineThrough);
        expect(
          tester
              .widgetList<Icon>(find.byIcon(Icons.check))
              .every((icon) => icon.size == 11),
          isTrue,
        );
        final buy = tester.widget<FilledButton>(
          find.byKey(const ValueKey('cart-buy')),
        );
        expect(buy.style!.shape!.resolve({}), isA<StadiumBorder>());
        if (size.width == 390) {
          final quantity = tester.getRect(
            find.byKey(const ValueKey('cart-quantity-control-101')),
          );
          final unit = tester.getRect(
            find.byKey(const ValueKey('cart-unit-101')),
          );
          expect(quantity.width, lessThanOrEqualTo(110));
          expect(quantity.height, lessThanOrEqualTo(40));
          expect(quantity.center.dy, closeTo(unit.center.dy, 1));
          expect(unit.left, greaterThan(quantity.right));
          expect(
            tester.getTopLeft(find.text('Sản phẩm kiểm thử 1')).dx,
            tester.getTopLeft(find.byKey(const ValueKey('cart-price-101'))).dx,
          );
          expect(
            tester
                .getCenter(find.byKey(const ValueKey('cart-original-total')))
                .dy,
            closeTo(
              tester.getCenter(find.byKey(const ValueKey('cart-total'))).dy,
              8,
            ),
          );
        }
        final summary = find.byKey(const ValueKey('cart-summary'));
        final before = tester.getRect(summary);
        await tester.dragFrom(
          tester.getTopLeft(card) + const Offset(160, 55),
          const Offset(-110, 0),
        );
        await tester.pumpAndSettle();
        expect(home.cart!.items.length, 2);
        final delete = find.byKey(const ValueKey('cart-delete-101'));
        await Scrollable.ensureVisible(tester.element(delete), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(delete);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('cart-delete-dialog')),
          findsOneWidget,
        );
        expect(home.cart!.items.length, 2);
        await tester.tap(find.byKey(const ValueKey('cart-delete-cancel')));
        await tester.pumpAndSettle();
        expect(home.cart!.items.length, 2);
        await tester.tap(delete);
        await tester.pumpAndSettle();
        final confirm = find.byKey(const ValueKey('cart-delete-confirm'));
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(home.cart!.items.length, 1);
        expect(tester.getRect(summary).bottom, before.bottom);
        final minus = find.byKey(const ValueKey('cart-minus-102'));
        await tester.ensureVisible(minus);
        await tester.pumpAndSettle();
        await tester.tap(minus);
        await tester.pumpAndSettle();
        expect(home.cart!.items.length, 1);
        expect(
          find.byKey(const ValueKey('cart-delete-dialog')),
          findsOneWidget,
        );
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(home.cart!.items, isEmpty);
        expect(find.text('Giỏ hàng hiện tại đang trống'), findsOneWidget);
        expect(summary, findsNothing);
        expect(find.byType(Checkbox), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Giỏ trống chỉ có lời nhắc; Tiếp tục mua sắm mở danh sách sản phẩm công khai',
    (tester) async {
      final auth = testController(catalogFixture());
      addTearDown(auth.dispose);
      await auth.restoreSession();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AppRouter(controller: auth),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('customer-tab-3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cart-empty')), findsOneWidget);
      expect(find.byKey(const ValueKey('cart-summary')), findsNothing);
      expect(find.byKey(const ValueKey('cart-buy')), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      await tester.tap(find.byKey(const ValueKey('cart-empty-continue')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('products-search')), findsOneWidget);
      expect(find.text('Sản phẩm'), findsOneWidget);
      expect(find.byKey(const ValueKey('login-required-dialog')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Giỏ JWT giảm về 0 phải xác nhận; hủy không gửi API xóa', (
    tester,
  ) async {
    final transport = catalogFixture();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    transport.cartItems.add({
      'MaThuoc': 1,
      'MaDonGia': 101,
      'SoLuong': 1,
      'TenThuoc': 'A',
    });
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      cartApi: CartApi(auth.api),
      guestCart: auth.guestCart,
      customerId: auth.user!.id,
    );
    await home.loadCart();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: _HomeOwner(
          home: home,
          child: CustomerCartScreen(
            home: home,
            onContinue: () {},
            onCheckout: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final minus = find.byKey(const ValueKey('cart-minus-101'));
    await tester.tap(minus);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cart-delete-cancel')));
    await tester.pumpAndSettle();
    expect(transport.cartItems.length, 1);
    expect(
      transport.requests.where((r) => r.uri.path.endsWith('/items/remove')),
      isEmpty,
    );
    await tester.tap(minus);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cart-delete-confirm')));
    await tester.pumpAndSettle();
    expect(transport.cartItems, isEmpty);
    expect(
      transport.requests
          .where((r) => r.uri.path.endsWith('/items/remove'))
          .length,
      1,
    );
    expect(find.byKey(const ValueKey('cart-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Không giảm giá thì ẩn tiết kiệm 0đ, vẫn hiện thành tiền và xu', (
    tester,
  ) async {
    final transport = catalogFixture();
    final data = productFixture(1);
    data.remove('KhuyenMai');
    (data['DonViGia'] as List).first.remove('GiaKhuyenMai');
    transport.catalogData['products/1'] = {
      'code': 'PRODUCT_FOUND',
      'product': data,
    };
    final auth = testController(transport);
    addTearDown(auth.dispose);
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      cartApi: CartApi(auth.api),
      guestCart: auth.guestCart,
    );
    final product = CatalogProduct.fromJson(data);
    await home.addToCart(product, product.displayPrice!);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: _HomeOwner(
          home: home,
          child: CustomerCartScreen(
            home: home,
            onContinue: () {},
            onCheckout: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Tiết kiệm được'), findsNothing);
    expect(find.byKey(const ValueKey('cart-original-total')), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('cart-total'))).data,
      '120.000đ',
    );
    expect(find.text('Dự kiến +120 xu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ảnh giỏ hàng dùng font thật và biểu tượng xu Website', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final font = FontLoader('BeVietnamPro');
    for (final w in [400, 500, 600]) {
      font.addFont(rootBundle.load('assets/fonts/be-vietnam-pro-$w.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    final transport = catalogFixture();
    transport.catalogData['products/1']!['product']['KhuyenMai'] = {
      'TrangThai': 'ACTIVE',
      'LoaiGiamGia': true,
      'GiaTriGiam': '15.00',
    };
    transport
            .catalogData['products/1']!['product']['DonViGia'][0]['GiaKhuyenMai'] =
        102000;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      cartApi: CartApi(auth.api),
      guestCart: auth.guestCart,
    );
    final product = CatalogProduct.fromJson(productFixture(1));
    await home.addToCart(product, product.displayPrice!);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: _HomeOwner(
            home: home,
            child: CustomerCartScreen(
              home: home,
              onContinue: () {},
              onCheckout: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đang ưu đãi · -15%'), findsOneWidget);
    expect(find.text('Giảm 15% · Chương trình khuyến mãi'), findsOneWidget);
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    Future<void> capture(String name) async => tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/home-preview/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
    await capture('cart');
    await tester.tap(find.byKey(const ValueKey('cart-minus-101')));
    await tester.pumpAndSettle();
    await capture('cart-delete-confirm');
    await tester.tap(find.byKey(const ValueKey('cart-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cart-empty')), findsOneWidget);
    await capture('cart-empty');
    expect(tester.takeException(), isNull);
  });
}
