import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/theme/app_theme.dart';
import 'package:lan_yen_pharmacy/core/theme/app_colors.dart';
import 'package:lan_yen_pharmacy/features/chat/chat_controller.dart';
import 'package:lan_yen_pharmacy/features/chat/chat_screen.dart';
import 'package:lan_yen_pharmacy/features/chat/chat_product_picker.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_messages_screen.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_shell.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_home_screen.dart';
import 'package:lan_yen_pharmacy/features/customer/customer_navigation.dart';
import 'package:lan_yen_pharmacy/models/catalog.dart';
import 'package:lan_yen_pharmacy/features/employee/employee_shell.dart';
import 'package:lan_yen_pharmacy/models/chat.dart';

import 'account_test.dart' show AccountStub;
import 'auth_test_support.dart';
import 'customer_home_test.dart' show productFixture;
import 'customer_checkout_test.dart' show CheckoutStub;

Map<String, dynamic> chatFixture(
  String id, {
  int role = 0,
  String kind = 'text',
}) => {
  'id': id,
  'thread_id': '7',
  'role': role,
  'kind': kind,
  'at': '2026-12-01T10:30:00+07:00',
  'read': false,
  if (kind == 'text')
    'text': role == 0
        ? 'Tôi muốn hỏi về sản phẩm.'
        : 'Nhà thuốc sẽ hỗ trợ bạn.',
  if (kind == 'image') 'url': 'https://example.invalid/fixture-chat.png',
  if (kind == 'offer')
    'items': [
      {
        'MaThuoc': 1,
        'MaDonGia': 101,
        'SoLuong': 2,
        'TenThuoc': 'Sản phẩm tư vấn kiểm thử',
        'DonViTinh': 'Hộp',
        'HinhAnh': '',
        'DonGia': '120000',
      },
    ],
};

class ChatStub extends AccountStub {
  Object? lastProductItems;
  ChatStub({super.role});
  final thread = <String, dynamic>{
    'id': '7',
    'status': 0,
    'assigned': null,
    'customer': {'HoTen': 'Khách hàng kiểm thử', 'SDT': '0900000000'},
  };
  final messages = <Map<String, dynamic>>[chatFixture('1')];
  final aiMessages = <Map<String, dynamic>>[];
  final saved = <String, Map<String, dynamic>>{};
  final sentIds = <String>[];
  int sends = 0, claims = 0, finishes = 0;
  bool loseChatResponse = false,
      expiredChat = false,
      deny = false,
      aiUnavailable = false;
  Completer<void>? sendHold;
  bool productUnavailable = false;
  bool consultationProduct = false;
  int unreadCount = 3;
  @override
  Future<ApiResponse> sendImage(
    Uri uri,
    Map<String, String> headers,
    UploadImage image,
  ) async {
    expect(uri.path, endsWith('/images'));
    expect(headers['Authorization'], startsWith('Bearer '));
    uploads++;
    return const ApiResponse(
      200,
      '{"code":"CHAT_OK","data":{"url":"https://example.invalid/upload.png"}}',
    );
  }

  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (uri.path.startsWith('/api/mobile/catalog/products')) {
      final product = productFixture(1)
        ..['HinhAnh'] = 'https://example.invalid/product-fixture.png';
      product['PhanLoai'] = consultationProduct;
      if (productUnavailable) {
        for (final unit in product['DonViGia'] as List) {
          unit['ConHang'] = false;
        }
      }
      if (uri.path.endsWith('/1')) {
        return ApiResponse(
          200,
          jsonEncode({'code': 'PRODUCT_FOUND', 'product': product}),
        );
      }
      return ApiResponse(
        200,
        jsonEncode({
          'code': 'PRODUCTS_LISTED',
          'items': [product],
          'page': 1,
          'pages': 1,
          'total': 1,
        }),
      );
    }
    if (!uri.path.startsWith('/api/mobile/chat/')) {
      return super.send(uri, method, headers, body: body);
    }
    requests.add((uri: uri, method: method, headers: headers, body: body));
    expect(headers['Authorization'], startsWith('Bearer '));
    expect(headers.containsKey('Cookie'), false);
    ApiResponse result(Map<String, dynamic> data) =>
        ApiResponse(200, jsonEncode({'code': 'CHAT_OK', ...data}));
    if (expiredChat) {
      expiredChat = false;
      return const ApiResponse(401, '{"code":"TOKEN_EXPIRED"}');
    }
    if (deny) return const ApiResponse(403, '{"code":"FORBIDDEN"}');
    final path = uri.path;
    if (path.endsWith('/unread')) return result({'count': unreadCount});
    if (path.endsWith('/threads')) {
      return result({
        'items': thread['status'] == 2 ? [] : [thread],
        'page': 1,
        'per_page': 20,
        'total': thread['status'] == 2 ? 0 : 1,
      });
    }
    if (method == 'GET') {
      return result({
        'items': path.contains('/ai/') ? aiMessages : messages,
        'has_more': false,
        if (!path.contains('/ai/')) 'thread': thread,
      });
    }
    if (path.endsWith('/read')) {
      if (role == 0) unreadCount = 0;
      return result({});
    }
    if (path.endsWith('/claim')) {
      claims++;
      thread['status'] = 1;
      thread['assigned'] = '42';
      return result({'thread': thread});
    }
    if (path.endsWith('/finish')) {
      finishes++;
      thread['status'] = 2;
      return result({'thread': thread});
    }
    if (path.endsWith('/cart')) {
      cartAdds++;
      return result({
        'unit_ids': [101],
        'total': '240000',
      });
    }
    sends++;
    if (body?['kind'] == 'product') {
      lastProductItems = body?['items'];
    }
    if (sendHold != null) await sendHold!.future;
    final requestId = body!['request_id'] as String;
    sentIds.add(requestId);
    if (path.endsWith('/ai')) {
      if (aiUnavailable) {
        return const ApiResponse(503, '{"code":"AI_NOT_CONFIGURED"}');
      }
      aiMessages.addAll([
        {
          'id': '20',
          'thread_id': '9',
          'role': 'KHACH_HANG',
          'text': body['text'],
          'products': [],
          'at': '2026-12-01T10:31:00+07:00',
        },
        {
          'id': '21',
          'thread_id': '9',
          'role': 'AI',
          'text': 'Thông tin tra cứu từ danh mục kiểm thử.',
          'products': [productFixture(1)],
          'at': '2026-12-01T10:31:01+07:00',
        },
      ]);
      return result({
        'messages': aiMessages,
        'products': [],
        'text': 'Thông tin tra cứu',
      });
    }
    final message = saved.putIfAbsent(requestId, () {
      final value = {
        ...chatFixture(
          '${messages.length + 1}',
          role: role,
          kind: body['kind'] as String,
        ),
        if (body['text'] != null) 'text': body['text'],
        if (body['url'] != null) 'url': body['url'],
      };
      messages.add(value);
      return value;
    });
    if (loseChatResponse) throw TimeoutException('isolated response loss');
    return result({'message': message});
  }
}

class OfferCheckoutStub extends CheckoutStub {
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) {
    if (uri.path.startsWith('/api/mobile/chat/offers/')) {
      expect(body!.containsKey('MaDonGia'), false);
      final target = uri.path.endsWith('/quote')
          ? '/api/mobile/checkout/quote'
          : '/api/mobile/checkout/orders';
      return super.send(uri.replace(path: target), method, headers, body: body);
    }
    return super.send(uri, method, headers, body: body);
  }
}

void main() {
  testWidgets(
    'Nhắn tin từ sản phẩm mở thẳng dược sĩ, gửi một lời tư vấn và cập nhật huy hiệu',
    (tester) async {
      final transport = ChatStub()..consultationProduct = true;
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CustomerShell(controller: auth),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CustomerNavigation>(find.byType(CustomerNavigation))
            .messageCount,
        3,
      );
      expect(
        find.byKey(const ValueKey('customer-chat-unread-badge')),
        findsOneWidget,
      );
      tester
          .widget<CustomerHomeScreen>(find.byType(CustomerHomeScreen))
          .onProduct(
            CatalogProduct.fromJson({...productFixture(1), 'PhanLoai': true}),
          );
      await tester.pumpAndSettle();
      final consult = find.text('Nhắn tin').last;
      await tester.ensureVisible(consult);
      await tester.pumpAndSettle();
      await tester.tap(consult);
      await tester.pumpAndSettle();
      expect(find.text('Dược sĩ Lan Yến'), findsOneWidget);
      expect(find.text('Nhà thuốc luôn sẵn lòng hỗ trợ'), findsNothing);
      expect(transport.sends, 1);
      expect(
        transport.messages.last['text'],
        'Tôi cần tư vấn sản phẩm này',
      );
      expect(transport.messages.last['kind'], 'product');
      expect(transport.lastProductItems, [
        {'MaThuoc': 1, 'MaDonGia': 101, 'SoLuong': 1},
      ]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CustomerNavigation>(find.byType(CustomerNavigation))
            .messageCount,
        0,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Tư vấn sản phẩm từ AI chuyển sang dược sĩ trong cùng khung chat',
    (tester) async {
      final transport = ChatStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ChatScreen(
            auth: auth,
            initialAi: true,
            onProductConsultation: (_) async =>
                'Tôi cần tư vấn thuốc Sản phẩm kiểm thử 1.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('chat-draft')),
        'Tra cứu sản phẩm',
      );
      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Xem sản phẩm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem sản phẩm'));
      await tester.pumpAndSettle();
      expect(find.text('Dược sĩ Lan Yến'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-screen')), findsOneWidget);
      expect(
        transport.messages.last['text'],
        startsWith('Tôi cần tư vấn thuốc'),
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
  test(
    'Mất quyền hộp thư thông báo xóa dữ liệu ngay và chặn phản hồi cũ',
    () async {
      final transport = ChatStub(role: 1);
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final inbox = ChatInboxController(auth);
      addTearDown(inbox.dispose);
      await inbox.load();
      expect(inbox.threads, hasLength(1));
      final notifiedLengths = <int>[];
      inbox.addListener(() => notifiedLengths.add(inbox.threads.length));
      transport.deny = true;
      await inbox.load();
      expect(inbox.active, false);
      expect(inbox.threads, isEmpty);
      expect(notifiedLengths.last, 0);
    },
  );
  test('Gửi trùng bị chặn; mất phản hồi dùng lại cùng request_id khi chủ động thử lại', () async {
    final transport = ChatStub()..loseChatResponse = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = ChatController(auth);
    addTearDown(controller.dispose);
    transport.sendHold = Completer<void>();
    final first = controller.send({'kind': 'text', 'text': 'Xin chào'});
    expect(await controller.send({'kind': 'text', 'text': 'Trùng'}), false);
    transport.sendHold!.complete();
    expect(await first, false);
    expect(transport.sends, 1);
    expect(controller.pending, isNotNull);
    transport.loseChatResponse = false;
    expect(
      await controller.send({
        'kind': 'text',
        'text': 'Nội dung khác bị bỏ qua khi đối chiếu',
      }),
      true,
    );
    expect(transport.sentIds.toSet(), hasLength(1));
    expect(transport.messages, hasLength(2));
    expect(controller.pending, isNull);
  });

  test('AI lưu lịch sử riêng, refresh JWT và không chặn chuyển kênh khi chưa cấu hình AI', () async {
    final transport = ChatStub();
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final controller = ChatController(auth);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.messages.single.role, 'KHACH_HANG');
    await controller.switchChannel();
    transport.expiredChat = true;
    expect(await controller.send({'text': 'Tìm sản phẩm'}), true);
    expect(auth.api.client.session.tokens, isNotNull);
    expect(transport.refreshCount, 1);
    expect(controller.messages.last.role, 'AI');
    expect(controller.messages.last.products.single.id, 1);
    await controller.load();
    expect(controller.messages, hasLength(2));
    transport.aiUnavailable = true;
    expect(await controller.send({'text': 'Câu mới'}), false);
    expect(controller.pending, isNull);
    await controller.switchChannel();
    expect(controller.ai, false);
    expect(controller.messages.single.id, '1');
    await auth.logout();
    expect(controller.messages, isEmpty);
    expect(controller.active, false);
  });

  test(
    'Ảnh được upload trước khi lưu tin nhắn; lỗi phân quyền xóa dữ liệu riêng',
    () async {
      final transport = ChatStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final controller = ChatController(auth);
      addTearDown(controller.dispose);
      expect(
        await controller.sendImage(
          UploadImage(Uint8List.fromList([1, 2]), 'fixture.png', 'image/png'),
        ),
        true,
      );
      expect(transport.uploads, 1);
      expect(transport.messages.last['kind'], 'image');
      transport.deny = true;
      await controller.load();
      expect(controller.messages, isEmpty);
      expect(controller.canSend, false);
    },
  );

  test(
    'Mua ngay thẻ tư vấn dùng quote/order Mobile và không gửi lựa chọn từ giỏ',
    () async {
      final transport = OfferCheckoutStub();
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      final api = CheckoutApi(auth.api, offerId: '22');
      final quote = await api.quote([], false);
      expect(quote.total, BigInt.from(32000));
      final order = await api.create({
        'request_id': chatRequestId(),
        'MaDonGia': [],
        'HinhThucNhanHang': 'pickup',
        'PhuongThucThanhToan': 0,
        'TongThanhToan': '32000',
        'DoiDiem': false,
        'GhiChu': '',
      });
      expect(order.id, '45');
      expect(transport.posts, 1);
    },
  );

  testWidgets('Dược sĩ xem trước, tiếp nhận mới có ô nhập, gửi và kết thúc', (
    tester,
  ) async {
    final transport = ChatStub(role: 1);
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChatScreen(
          auth: auth,
          employee: true,
          initial: ChatThread.fromJson(transport.thread),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-claim')), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-draft')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('chat-claim')));
    await tester.pumpAndSettle();
    expect(transport.claims, 1);
    expect(find.byKey(const ValueKey('chat-draft')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('chat-draft')),
      'Xin chào từ dược sĩ',
    );
    await tester.tap(find.byKey(const ValueKey('chat-send')));
    await tester.pumpAndSettle();
    expect(transport.messages.last['text'], 'Xin chào từ dược sĩ');
    await tester.tap(find.byTooltip('Kết thúc tư vấn'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kết thúc'));
    await tester.pumpAndSettle();
    expect(transport.finishes, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Khách chuyển sang AI trong cùng khung; thẻ dược sĩ có giỏ và mua ngay',
    (tester) async {
      final transport = ChatStub()
        ..messages.add(chatFixture('2', role: 1, kind: 'offer'));
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      var bought = '', product = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ChatScreen(
            auth: auth,
            onProduct: (id) async {
              product = id;
            },
            onBuyOffer: (id) async {
              bought = id;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Xem sản phẩm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem sản phẩm'));
      expect(product, 1);
      await tester.ensureVisible(find.text('Mua ngay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mua ngay'));
      await tester.pumpAndSettle();
      expect(bought, '2');
      await tester.tap(find.text('Thêm vào giỏ'));
      await tester.pumpAndSettle();
      expect(transport.cartAdds, 1);
      await tester.tap(find.byKey(const ValueKey('chat-switch-ai')));
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý AI'), findsOneWidget);
      expect(find.byTooltip('Gửi ảnh'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('chat-draft')),
        'Tìm sản phẩm',
      );
      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pumpAndSettle();
      expect(
        find.text('Thông tin tra cứu từ danh mục kiểm thử.'),
        findsOneWidget,
      );
      expect(find.text('Mua ngay'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Sản phẩm không còn hàng có ảnh, nhãn đỏ và không cho thêm', (
    tester,
  ) async {
    final transport = ChatStub(role: 1)..productUnavailable = true;
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ChatProductPicker(api: CatalogApi(auth.api.client)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final label = find.text('Hết hàng');
    expect(label, findsOneWidget);
    expect(
      tester.widget<Text>(label).style!.color,
      AppColors.resolve(tester.element(label), ChatPickerColors.outOfStock),
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.byKey(const ValueKey('chat-add-product-1')),
          )
          .onPressed,
      isNull,
    );
    expect(find.byType(Image), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final dark in [false, true]) {
    testWidgets('Khay hàng đã chọn 320px chữ lớn, tối=$dark', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 1000);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = testController(ChatStub(role: 1));
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 1000),
              textScaler: TextScaler.linear(2.3),
            ),
            child: Scaffold(
              body: ChatProductPicker(api: CatalogApi(auth.api.client)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('chat-add-product-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('chat-add-product-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Chọn'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-selected-101')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Chọn đơn vị/số lượng để gửi thẻ sản phẩm', (tester) async {
    final transport = ChatStub(role: 1);
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ChatProductPicker(api: CatalogApi(auth.api.client)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-add-product-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Chọn'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi thẻ sản phẩm (1)'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-selected-101')), findsOneWidget);
    expect(find.text('Số lượng: 1 Hộp'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chat-remove-selected-101')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-selected-101')), findsNothing);
    expect(find.text('Gửi thẻ sản phẩm (0)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Nhân viên nhận huy hiệu số tin từ API và xem danh sách hội thoại',
    (tester) async {
      final transport = ChatStub(role: 1);
      final auth = testController(transport);
      addTearDown(auth.dispose);
      await loginFixture(auth);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: EmployeeShell(controller: auth),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('employee-tab-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-thread-7')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chat-thread-7')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-claim')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.3]) {
      testWidgets('Chat và bảng hỗ trợ 320px, tối=$dark, chữ=$scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 1000);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final transport = ChatStub()
          ..messages.add(chatFixture('2', role: 1, kind: 'offer'));
        final auth = testController(transport);
        addTearDown(auth.dispose);
        await loginFixture(auth);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: ChatScreen(auth: auth),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final context = tester.element(
          find.byKey(const ValueKey('chat-screen')),
        );
        unawaited(showSupportOptions(context));
        await tester.pumpAndSettle();
        expect(find.text('Hỏi dược sĩ'), findsOneWidget);
        await tester.ensureVisible(find.text('Hỏi dược sĩ'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('Ảnh dựng chat với font thật và fixture cô lập', (tester) async {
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
    final transport = ChatStub()
      ..messages.add(chatFixture('2', role: 1, kind: 'offer'));
    final auth = testController(transport);
    addTearDown(auth.dispose);
    await loginFixture(auth);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: ChatScreen(auth: auth),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) => tester.runAsync(() async {
      final picture =
          await (key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage();
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      picture.dispose();
    });
    await capture('customer-chat');
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: const ValueKey('chat-dark-preview'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: ChatScreen(auth: auth),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await capture('customer-chat-dark');
    final staffTransport = ChatStub(role: 1);
    final staff = testController(staffTransport);
    addTearDown(staff.dispose);
    await loginFixture(staff);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: const ValueKey('staff-chat-preview'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: EmployeeShell(controller: staff),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('employee-tab-0')));
    await tester.pumpAndSettle();
    await capture('employee-inbox');
    await tester.tap(find.byKey(const ValueKey('chat-thread-7')));
    await tester.pumpAndSettle();
    await capture('employee-chat-pending');
    await tester.tap(find.byKey(const ValueKey('chat-claim')));
    await tester.pumpAndSettle();
    await capture('employee-chat-assigned');
    await tester.tap(find.text('Gửi sản phẩm'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chat-add-product-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Chọn'));
    await tester.pumpAndSettle();
    await capture('employee-chat-selected-products');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
