import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lan_yen_pharmacy/app/app.dart';

import 'auth_test_support.dart';
import 'account_test.dart' show AccountStub;
import 'customer_home_test.dart' show catalogFixture;

void main() {
  testWidgets('NATIVE Android account Back and products cart/home', (
    tester,
  ) async {
    final transport = AccountStub()
      ..catalogData.addAll(catalogFixture().catalogData);
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(PharmacyApp(controller: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('customer-tab-4')));
    await tester.pumpAndSettle();
    for (final title in [
      'Thông tin cá nhân',
      'Quản lý địa chỉ',
      'Cài đặt ứng dụng',
      'Hướng dẫn mua hàng',
      'Chính sách bảo mật',
      'Điều khoản sử dụng',
    ]) {
      final entry = find.descendant(
        of: find.byType(ListTile),
        matching: find.text(title),
      );
      await tester.scrollUntilVisible(
        entry,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('customer-account')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(tester.element(entry), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('customer-account')),
        findsOneWidget,
        reason: title,
      );
      expect(tester.takeException(), isNull, reason: title);
    }
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('account-profile-entry')),
      -200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('customer-account')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const ValueKey('account-profile-entry'))),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-profile-entry')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Native fixture saved',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('customer-account')), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'save and pop');
    await tester.tap(find.byKey(const ValueKey('customer-tab-0')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('home-search')),
      'vitamin',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    final source = tester.element(
      find.byKey(const ValueKey('products-search')),
    );
    await tester.tap(find.byKey(const ValueKey('products-cart')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cart-back')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cart-back')));
    await tester.pumpAndSettle();
    expect(
      tester.element(find.byKey(const ValueKey('products-search'))),
      same(source),
    );
    await tester.tap(find.byKey(const ValueKey('products-home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('customer-home-content')), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'products home/cart');
    await tester.pumpWidget(const SizedBox());
  });
}
