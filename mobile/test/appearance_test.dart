import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/app/app.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/theme/app_colors.dart';
import 'package:lan_yen_pharmacy/core/theme/app_preferences.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/features/account/app_settings_screen.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_home_controller.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_product_widgets.dart';
import 'package:lan_yen_pharmacy/models/catalog.dart';

import 'auth_test_support.dart';
import 'customer_home_test.dart' show catalogFixture, productFixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('Cỡ vừa mặc định, lưu và khôi phục lựa chọn trên thiết bị', () async {
    final preferences = AppPreferences();
    final restored = AppPreferences();
    addTearDown(preferences.dispose);
    addTearDown(restored.dispose);
    expect(preferences.textSize, AppTextSize.medium);
    expect(preferences.dark, false);
    await preferences.update(size: AppTextSize.large, darkMode: true);
    await restored.load();
    expect(restored.textSize, AppTextSize.large);
    expect(restored.dark, true);
    expect(restored.error, isNull);
    for (final size in AppTextSize.values) {
      expect(
        AppTextScaler(const TextScaler.linear(2), size.factor).scale(16),
        closeTo(32 * size.factor, .001),
      );
    }
  });

  test('Tương phản chữ và nút chính trong bảng màu tối', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
    }

    for (final pair in [
      [AppColors.darkText, AppColors.darkSurface],
      [AppColors.darkSecondary, AppColors.darkSurface],
      [AppColors.darkPrimaryStrong, AppColors.darkPrimaryContainer],
      [AppColors.darkSurface, AppColors.darkPrimary],
      [AppColors.darkSurface, AppColors.darkError],
      [AppColors.darkWarning, AppColors.darkWarningBackground],
      [AppColors.darkError, AppColors.darkErrorBackground],
    ]) {
      expect(contrast(pair[0], pair[1]), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('Đến ngày tự tải lại tồn kho và giữ chương trình đang chọn', (
    tester,
  ) async {
    final transport = catalogFixture();
    final program = transport.catalogData['promotions']!['items'][0];
    program['NgayBatDau'] = '2026-12-02';
    program['NgayKetThuc'] = '2026-12-03';
    program['TrangThai'] = 'UPCOMING';
    final product = transport.catalogData['promotions/7/products']!['items'][0];
    product['KhuyenMai'] = {'TrangThai': 'UPCOMING'};
    product['DonViGia'][0]['ConHang'] = false;
    product['DonViGia'][0]['SoLuongKhuyenMai'] = 40;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    var now = DateTime.parse('2026-12-01T23:59:59+07:00');
    final home = CustomerHomeController(
      CatalogApi(auth.api.client),
      now: () => now,
    );
    try {
      await home.loadPromotions();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: home,
              builder: (context, _) => home.offers.isEmpty
                  ? const SizedBox()
                  : CustomerPurchaseControls(
                      home: home,
                      product: home.offers.first,
                      onConsult: () {},
                    ),
            ),
          ),
        ),
      );
      expect(find.text('Sắp diễn ra'), findsOneWidget);
      program['TrangThai'] = 'ACTIVE';
      product['KhuyenMai'] = {'TrangThai': 'ACTIVE'};
      product['DonViGia'][0]['SoLuongKhuyenMai'] = 0;
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(home.selectedPromotion?.id, 7);
      expect(home.offers.first.upcomingOffer, false);
      expect(find.text('Hết hàng'), findsOneWidget);
      expect(find.text('Sắp diễn ra'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    } finally {
      home.dispose();
    }
  });

  testWidgets(
    'Cài đặt áp dụng trên route hiện tại và trang chủ sau khi trở về',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1000);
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
      final auth = testController(catalogFixture());
      final preferences = AppPreferences();
      addTearDown(auth.dispose);
      addTearDown(preferences.dispose);
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: PharmacyApp(controller: auth, preferences: preferences),
        ),
      );
      await tester.pumpAndSettle();
      final navigation = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigation.push(
        MaterialPageRoute<void>(builder: (_) => const AppSettingsScreen()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Lớn'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(AppSettingsScreen));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(MediaQuery.textScalerOf(context).scale(16), closeTo(18.4, .001));
      expect(find.byType(AppSettingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      Future<void> capture(String name) async {
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/review/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('settings-dark-large');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await capture('settings-light-large');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      navigation.pop();
      await tester.pumpAndSettle();
      expect(find.byType(AppSettingsScreen), findsNothing);
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      await capture('home-dark-large');
      tester.view.physicalSize = const Size(320, 1000);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      navigation.push(
        MaterialPageRoute<void>(builder: (_) => const AppSettingsScreen()),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(AppSettingsScreen)))
            .scale(16),
        closeTo(36.8, .001),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('Chỉ cho nhắn tin khi ưu đãi bắt đầu, cỡ chữ $scale', (
      tester,
    ) async {
      final auth = testController(catalogFixture());
      final home = CustomerHomeController(CatalogApi(auth.api.client));
      addTearDown(auth.dispose);
      final data = productFixture(1);
      data['PhanLoai'] = true;
      data['KhuyenMai'] = {'TrangThai': 'UPCOMING'};
      data['DonViGia'][0]['ConHang'] = false;
      data['DonViGia'][0]['SoLuongKhuyenMai'] = 40;
      var consultations = 0;
      Future<void> render() => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 320,
                  child: CustomerPurchaseControls(
                    home: home,
                    product: CatalogProduct.fromJson(data),
                    onConsult: () => consultations++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await render();
      expect(find.text('Dự kiến 40 Hộp ưu đãi'), findsOneWidget);
      expect(find.text('Sắp diễn ra'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(find.text('Nhắn tin'), findsNothing);
      expect(consultations, 0);
      data['KhuyenMai'] = {'TrangThai': 'ACTIVE'};
      data['DonViGia'][0]['SoLuongKhuyenMai'] = 0;
      await render();
      expect(find.text('Hết hàng'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(find.text('Nhắn tin'), findsNothing);
      data['DonViGia'][0]['ConHang'] = true;
      data['DonViGia'][0]['SoLuongKhuyenMai'] = 40;
      await render();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      expect(find.text('Nhắn tin'), findsOneWidget);
      await tester.tap(find.text('Nhắn tin'));
      expect(consultations, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      home.dispose();
    });
  }
}
