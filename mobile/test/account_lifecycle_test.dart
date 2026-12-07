import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/app/app.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/features/auth/auth_controller.dart';
import 'package:lan_yen_pharmacy/features/account/profile_screen.dart';

import 'account_test.dart' show AccountStub;
import 'auth_test_support.dart';

void main() {
  for (final role in [0, 1, 2]) {
    testWidgets('Android account subpages back correctly for role $role', (
      tester,
    ) async {
      final transport = AccountStub(role: role);
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(PharmacyApp(controller: auth));
      await tester.pumpAndSettle();
      if (role == 0) {
        await tester.tap(find.byKey(const ValueKey('customer-tab-4')));
      } else if (role == 1) {
        await tester.tap(find.byKey(const ValueKey('employee-tab-4')));
      } else {
        await tester.tap(
          role == 2
              ? find.byKey(const ValueKey('manager-tab-2'))
              : find.widgetWithText(OutlinedButton, 'Tài khoản'),
        );
      }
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
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(find.byType(BackButton), findsAtLeastNWidgets(1));
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 50));
        auth.acceptProfile(auth.user!);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('customer-account')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: title);
      }
      await tester.pumpWidget(const SizedBox());
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }
  test(
    'Background validation still clears a rejected account and token',
    () async {
      final transport = AccountStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      transport.failureCode = 'ACCOUNT_LOCKED';
      transport.failureStatus = 403;
      await auth.restoreSession(background: true);
      expect(auth.stage, AuthStage.phone);
      expect(auth.user, isNull);
      expect(auth.api.client.session.tokens, isNull);
    },
  );
  testWidgets(
    'Android returns from photo picker without dropping account route or selected photo',
    (tester) async {
      final transport = AccountStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(PharmacyApp(controller: auth));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('customer-tab-4')));
      await tester.pumpAndSettle();
      final bytes = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(const Color(0xFF16865B), BlendMode.src);
        final picture = recorder.endRecording();
        final image = await picture.toImage(32, 32);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        picture.dispose();
        return data!.buffer.asUint8List();
      });
      final picker = Completer<UploadImage?>();
      final navigation = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigation.push<void>(
          MaterialPageRoute(
            builder: (_) =>
                ProfileScreen(auth: auth, pickImage: () => picker.future),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('profile-name')),
        'Đang sửa',
      );
      await tester.tap(find.byKey(const ValueKey('profile-choose-image')));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final verification = Completer<void>();
      transport.hold = verification;
      addTearDown(() {
        if (!verification.isCompleted) verification.complete();
      });
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      final stayedAuthenticated = auth.stage == AuthStage.authenticated;
      picker.complete(UploadImage(bytes!, 'native-photo.png', 'image/png'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      verification.complete();
      await tester.pumpAndSettle();
      expect(
        stayedAuthenticated,
        true,
        reason:
            'A background session read must not turn the account into a guest.',
      );
      expect(find.byKey(const ValueKey('account-profile')), findsOneWidget);
      expect(find.text('Đã chọn: native-photo.png'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('profile-name')))
            .controller!
            .text,
        'Đang sửa',
      );
      transport.uploadHold = Completer<void>();
      await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pump();
      expect(transport.uploads, 1);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byKey(const ValueKey('account-profile')), findsOneWidget);
      transport.uploadHold!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('customer-account')), findsOneWidget);
      expect(transport.writes, 1);
      expect(auth.user!.avatar, 'https://images.example/avatar.png');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Save acknowledgement racing with another pop does not pop the page underneath',
    (tester) async {
      final transport = AccountStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(PharmacyApp(controller: auth));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('customer-tab-4')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-profile-entry')));
      await tester.pumpAndSettle();
      final navigation = tester.state<NavigatorState>(find.byType(Navigator));
      var closed = false;
      void anotherClose() {
        if (!closed && auth.user?.name == 'Saved profile') {
          closed = true;
          navigation.pop();
        }
      }

      auth.addListener(anotherClose);
      addTearDown(() => auth.removeListener(anotherClose));
      await tester.enterText(
        find.byKey(const ValueKey('profile-name')),
        'Saved profile',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(closed, true);
      expect(transport.writes, 1);
      expect(find.byKey(const ValueKey('customer-account')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
