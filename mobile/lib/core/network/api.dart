import 'dart:convert';

import '../../models/address_location.dart';
import '../../models/auth_session.dart';
import '../../models/session_user.dart';
import '../../models/catalog.dart';
import '../../models/customer_cart.dart';
import '../../models/rewards.dart';
import '../../models/checkout.dart';
import '../../models/account.dart';
import '../../models/employee_order.dart';
import '../../models/employee_return.dart';
import '../../models/counter_sale.dart';
import '../../models/manager_dashboard.dart';
import '../../models/manager_promotion.dart';
import '../../models/chat.dart';
import 'api_client.dart';
import 'api_exception.dart';

// ============================================================
// API XÁC THỰC MOBILE JWT — không sử dụng /api/auth của Website.
// ============================================================
class ManagerApi {
  ManagerApi(this.auth);
  final AuthApi auth;
  Future<PromotionProduct> promotionProduct(int promotionId, int productId) =>
      _get(
        'promotions/$promotionId/items/$productId',
        {},
        'PROMOTION_ITEM_FOUND',
        (data) => PromotionProduct.fromJson(data['item']),
      );
  Future<PromotionPage<ManagerPromotion>> promotions(int page) => _get(
    'promotions',
    {'page': '$page', 'per_page': '20'},
    'PROMOTIONS_LISTED',
    (data) => PromotionPage.fromJson(
      data,
      (row, today) => ManagerPromotion.fromJson(row, today),
    ),
  );
  Future<ManagerPromotion> promotion(int id) => _get(
    'promotions/$id',
    {},
    'PROMOTION_FOUND',
    (data) => ManagerPromotion.fromJson(
      data['promotion'],
      managerDate(data['as_of']),
    ),
  );
  Future<PromotionPage<PromotionProduct>> promotionProducts({
    int? promotionId,
    int page = 1,
    String search = '',
  }) => _get(
    promotionId == null
        ? 'promotions/products'
        : 'promotions/$promotionId/items',
    {
      'page': '$page',
      'per_page': '12',
      if (promotionId == null) 'search': search,
    },
    promotionId == null ? 'PROMOTION_PRODUCTS' : 'PROMOTION_ITEMS_LISTED',
    (data) => PromotionPage.fromJson(
      data,
      (row, _) => PromotionProduct.fromJson(row),
    ),
  );
  Future<Map<String, dynamic>> _promotionWrite(
    String path,
    String code,
    Map<String, dynamic> body,
  ) async {
    Future<Map<String, dynamic>> send() =>
        auth.client.post('mobile/manager/$path', body, authorized: true);
    Map<String, dynamic> data;
    try {
      data = await send();
    } on ApiException catch (e) {
      if (e.status != 401 || e.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      data = await send();
    }
    if (data['code'] != code) throw const ApiException(ApiFailure.response);
    return data;
  }

  Future<ManagerPromotion> savePromotion(
    Map<String, dynamic> body, {
    int? id,
  }) async {
    final data = await _promotionWrite(
      id == null ? 'promotions' : 'promotions/$id/update',
      id == null ? 'PROMOTION_CREATED' : 'PROMOTION_UPDATED',
      body,
    );
    try {
      return ManagerPromotion.fromJson(
        data['promotion'],
        managerDate(data['as_of']),
      );
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    } on TypeError {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> savePromotionProduct(
    int promotionId,
    PromotionProduct product,
    Map<String, dynamic> body, {
    required bool updating,
  }) async {
    final data = await _promotionWrite(
      updating
          ? 'promotions/$promotionId/items/${product.id}/update'
          : 'promotions/$promotionId/items',
      updating ? 'PROMOTION_ITEM_UPDATED' : 'PROMOTION_ITEM_CREATED',
      {...body, if (!updating) 'MaThuoc': product.id},
    );
    final item = data['item'];
    if (item is! Map<String, dynamic> ||
        item['MaThuoc'] != product.id ||
        item['MaChuongTrinh'] != promotionId) {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<ManagerSummary> summary(int days) => _get(
    'dashboard/summary',
    {'days': '$days'},
    'MANAGER_SUMMARY',
    (data) => ManagerSummary.fromJson(data, days),
  );
  Future<T> _get<T>(
    String path,
    Map<String, String> query,
    String code,
    T Function(Map<String, dynamic>) parse,
  ) async {
    Future<Map<String, dynamic>> send() => auth.client.get(
      'mobile/manager/$path',
      authorized: true,
      queryParameters: query,
    );
    Map<String, dynamic> data;
    try {
      data = await send();
    } on ApiException catch (e) {
      if (e.status != 401 || e.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      data = await send();
    }
    try {
      if (data['code'] != code) throw const FormatException();
      return parse(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    } on TypeError {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<ManagerRevenue> revenue(int days) => _get(
    'dashboard/revenue',
    {'days': '$days'},
    'MANAGER_REVENUE',
    (data) => ManagerRevenue.fromJson(data, days),
  );
  Future<ManagerStockPage> stock({
    required bool expiring,
    int page = 1,
    int perPage = 5,
  }) => _get(
    expiring ? 'inventory/expiring' : 'inventory/low-stock',
    {'page': '$page', 'per_page': '$perPage'},
    expiring ? 'EXPIRING_BATCHES_LISTED' : 'LOW_STOCK_LISTED',
    (data) => ManagerStockPage.fromJson(
      data,
      expiring: expiring,
      requestedPage: page,
    ),
  );
}

class EmployeeOrdersApi {
  EmployeeOrdersApi(this.auth);
  final AuthApi auth;
  Future<T> _counter<T>(
    String path,
    String code,
    T Function(Map<String, dynamic>) parse, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final data = await _authorized(
      () => body == null
          ? auth.client.get(
              'mobile/employee/counter$path',
              authorized: true,
              queryParameters: query,
            )
          : auth.client.post(
              'mobile/employee/counter$path',
              body,
              authorized: true,
            ),
    );
    try {
      if (data['code'] != code) throw const FormatException();
      return parse(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    } on TypeError {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<CounterCustomer> counterCustomer(String phone) => _counter(
    '/customer',
    'COUNTER_CUSTOMER',
    CounterCustomer.fromJson,
    query: {'phone': phone},
  );
  Future<CounterCatalog> counterProducts(String search, int page) => _counter(
    '/products',
    'COUNTER_PRODUCTS',
    CounterCatalog.fromJson,
    query: {'search': search, 'page': '$page', 'per_page': '12'},
  );
  Future<CounterQuote> counterQuote(Map<String, dynamic> body) =>
      _counter('/quote', 'COUNTER_QUOTE', CounterQuote.fromJson, body: body);
  Future<EmployeeOrderPreview> counterCreate(Map<String, dynamic> body) =>
      _counter(
        '',
        'COUNTER_CREATED',
        (data) => EmployeeOrderPreview.fromJson(data['order'], detail: true),
        body: body,
      );
  Future<EmployeeOrderPreview> counterRead(String id) => _counter(
    '/$id',
    'COUNTER_ORDER',
    (data) => EmployeeOrderPreview.fromJson(data['order'], detail: true),
  );
  Future<EmployeeOrderPreview> counterComplete(String id) => _counter(
    '/$id/complete',
    'COUNTER_COMPLETED',
    (data) => EmployeeOrderPreview.fromJson(data['order'], detail: true),
    body: {},
  );
  Future<List<EmployeeOrderPreview>> counterPending() => _counter(
    '/pending',
    'COUNTER_PENDING',
    (data) => List.unmodifiable(
      (data['items'] as List).map((v) => EmployeeOrderPreview.fromJson(v)),
    ),
  );
  Future<Uri> counterPayment(
    String id,
  ) => _counter('/$id/payment', 'PAYMENT_LINK_CREATED', (data) {
    if (data['path'] != 'mobile/checkout/payment' ||
        data['ticket'] is! String) {
      throw const FormatException();
    }
    return Uri.parse(
      '${auth.client.baseUrl.replaceFirst(RegExp(r'/$'), '')}/mobile/checkout/payment',
    ).replace(fragment: data['ticket']);
  }, body: {});
  Future<EmployeeReturnDetail> returnDetail(String id) async {
    final data = await _get('mobile/employee/orders/$id/returns');
    return _returnResult(data, id, 'EMPLOYEE_RETURN_DETAIL');
  }

  EmployeeReturnDetail _returnResult(
    Map<String, dynamic> data,
    String id,
    String code,
  ) {
    try {
      if (data['code'] != code || data['order'] is! Map<String, dynamic>) {
        throw const FormatException();
      }
      final result = EmployeeReturnDetail.fromJson(data['order']);
      if (result.order.id != id) throw const FormatException();
      return result;
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    } on TypeError {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<EmployeeReturnDetail> submitReturn(
    String id,
    EmployeeReturnLine line,
    int quantity,
    String requestId,
  ) async {
    final data = await _authorized(
      () => auth.client.post('mobile/employee/orders/$id/returns', {
        'MaChiTiet': line.product.id,
        'SoLuong': quantity,
        'DaTra': line.returned,
        'request_id': requestId,
      }, authorized: true),
    );
    final result = _returnResult(data, id, 'EMPLOYEE_RETURNED');
    if (!result.history.any(
      (receipt) =>
          receipt.requestId == requestId &&
          receipt.lineId == line.product.id &&
          receipt.quantity == quantity &&
          receipt.previous == line.returned,
    )) {
      throw const ApiException(ApiFailure.response);
    }
    return result;
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String>? query,
  ]) async {
    Future<Map<String, dynamic>> send() =>
        auth.client.get(path, authorized: true, queryParameters: query);
    return _authorized(send);
  }

  Future<Map<String, dynamic>> _authorized(
    Future<Map<String, dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on ApiException catch (failure) {
      if (failure.status != 401 || failure.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      return send();
    }
  }

  Future<EmployeeOrderPage> orders({
    String status = 'processing',
    int page = 1,
    String search = '',
  }) async {
    final data = await _get('mobile/employee/orders', {
      'status': status,
      'page': '$page',
      'per_page': '20',
      if (search.isNotEmpty) 'search': search,
    });
    try {
      return EmployeeOrderPage.fromJson(data, page, status);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<EmployeeHomeResponse> home() async {
    final data = await _get('mobile/employee/home');
    try {
      return EmployeeHomeResponse.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<EmployeeOrderPreview> detail(String id) async {
    if (!RegExp(r'^[1-9]\d{0,18}$').hasMatch(id)) {
      throw const ApiException(ApiFailure.response);
    }
    final data = await _get('mobile/employee/orders/$id/detail');
    try {
      if (data['code'] != 'EMPLOYEE_ORDER_DETAIL' ||
          data['order'] is! Map<String, dynamic>) {
        throw const FormatException();
      }
      final result = EmployeeOrderPreview.fromJson(data['order'], detail: true);
      if (result.id != id) throw const FormatException();
      return result;
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> update(EmployeeOrderPreview order, int target) => _mutate(
    order.id!,
    'status',
    {'from_status': order.status, 'to_status': target},
    'EMPLOYEE_ORDER_UPDATED',
    target,
  );
  Future<void> cancel(EmployeeOrderPreview order) =>
      _mutate(order.id!, 'cancel', {}, 'EMPLOYEE_ORDER_CANCELLED', 4);
  Future<void> _mutate(
    String id,
    String action,
    Map<String, dynamic> body,
    String code,
    int target,
  ) async {
    final data = await _authorized(
      () => auth.client.post(
        'mobile/employee/orders/$id/$action',
        body,
        authorized: true,
      ),
    );
    final value = data['order'];
    if (data['code'] != code ||
        value is! Map<String, dynamic> ||
        value['MaDonHang'] != id ||
        value['TrangThaiDonHang'] != target ||
        (target == 3 && value['TrangThaiThanhToan'] != 1)) {
      throw const ApiException(ApiFailure.response);
    }
  }
}

class ChatApi {
  const ChatApi(this.auth);
  final AuthApi auth;
  Future<Map<String, dynamic>> _authorized(
    Future<Map<String, dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on ApiException catch (failure) {
      if (failure.status != 401 || failure.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      return send();
    }
  }

  T _parse<T>(Map<String, dynamic> data, T Function() parser) {
    try {
      if (data['code'] != 'CHAT_OK') throw const FormatException();
      return parser();
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    } on TypeError {
      throw const ApiException(ApiFailure.response);
    }
  }

  String _messages({String? threadId, bool ai = false}) => ai
      ? 'ai/messages'
      : threadId == null
      ? 'messages'
      : 'threads/${chatId(threadId)}/messages';
  Future<ChatHistory> history({
    String? threadId,
    bool ai = false,
    String? before,
  }) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/chat/${_messages(threadId: threadId, ai: ai)}',
        authorized: true,
        queryParameters: {if (before != null) 'before': chatId(before)},
      ),
    );
    return _parse(data, () => ChatHistory.fromJson(data, ai: ai));
  }

  Future<ChatQueue> queue({String search = '', int page = 1}) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/chat/threads',
        authorized: true,
        queryParameters: {'search': search, 'page': '$page'},
      ),
    );
    return _parse(data, () => ChatQueue.fromJson(data));
  }

  Future<int> unread({bool employee = false}) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/chat/${employee ? 'threads/unread' : 'unread'}',
        authorized: true,
      ),
    );
    return _parse(data, () {
      final count = data['count'];
      if (count is! int || count < 0) throw const FormatException();
      return count;
    });
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) =>
      _authorized(
        () => auth.client.post('mobile/chat/$path', body, authorized: true),
      );
  Future<List<ChatMessage>> send(
    Map<String, dynamic> body, {
    String? threadId,
    bool ai = false,
  }) async {
    final data = await _post(ai ? 'ai' : _messages(threadId: threadId), body);
    return _parse(
      data,
      () => ai
          ? (data['messages'] as List)
                .map((m) => ChatMessage.fromJson(chatRecord(m), ai: true))
                .toList()
          : [ChatMessage.fromJson(chatRecord(data['message']))],
    );
  }

  Future<ChatThread> claim(String id, {bool finish = false}) async {
    final data = await _post(
      'threads/${chatId(id)}/${finish ? 'finish' : 'claim'}',
      {},
    );
    return _parse(data, () => ChatThread.fromJson(chatRecord(data['thread'])));
  }

  Future<void> read(String id, {String? threadId}) async {
    final data = await _post(
      threadId == null ? 'read' : 'threads/${chatId(threadId)}/read',
      {'last_id': chatId(id)},
    );
    _parse(data, () => true);
  }

  Future<String> upload(UploadImage image, {String? threadId}) async {
    final data = await _authorized(
      () => auth.client.postImage(
        'mobile/chat/${threadId == null ? 'images' : 'threads/${chatId(threadId)}/images'}',
        image,
      ),
    );
    return _parse(data, () {
      final url = chatText(chatRecord(data['data'])['url']);
      final uri = Uri.tryParse(url);
      if (uri?.scheme != 'https' || uri!.host.isEmpty) {
        throw const FormatException();
      }
      return url;
    });
  }

  Future<void> addOffer(String messageId) async {
    final data = await _post('offers/${chatId(messageId)}/cart', {});
    _parse(data, () {
      if (data['unit_ids'] is! List || data['total'] is! String) {
        throw const FormatException();
      }
      return true;
    });
  }
}

class AuthApi {
  AuthApi(this.client);
  final ApiClient client;
  Future<void>? _refreshing;

  Future<void> _clearSession() async {
    try {
      await client.session.clear();
    } on Exception {
      throw const ApiException(ApiFailure.storage);
    }
  }

  T _parse<T>(T Function() parser) {
    try {
      return parser();
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<OtpDelivery> requestOtp(String phone) async {
    final data = await client.post('mobile/auth/otp/request', {'phone': phone});
    return _parse(() => OtpDelivery.fromJson(data));
  }

  Future<AuthResult> verifyOtp(String challenge, String otp) async {
    final data = await client.post('mobile/auth/otp/verify', {
      'challenge_token': challenge,
      'otp': otp,
    });
    return _accept(data);
  }

  Future<AuthResult> register(String registrationToken, String name) async {
    final data = await client.post('mobile/auth/register', {
      'registration_token': registrationToken,
      'ho_ten': name,
    });
    return _accept(data);
  }

  Future<AuthResult> _accept(Map<String, dynamic> data) async {
    final result = _parse(() => AuthResult.fromJson(data));
    if (result.tokens != null) {
      try {
        await client.session.save(result.tokens!);
      } on Exception {
        throw const ApiException(ApiFailure.storage);
      }
    }
    return result;
  }

  Future<SessionUser> readSession() async {
    final data = await client.get('mobile/auth/me', authorized: true);
    return _parse(() {
      if (data['code'] != 'AUTHENTICATED' ||
          data['user'] is! Map<String, dynamic>) {
        throw const FormatException();
      }
      return SessionUser.fromJson(data['user'] as Map<String, dynamic>);
    });
  }

  Future<SessionUser?> restoreSession() async {
    try {
      await client.session.load();
    } on Exception {
      throw const ApiException(ApiFailure.storage);
    }
    if (client.session.tokens == null) return null;
    try {
      return await readSession();
    } on ApiException catch (error) {
      if (error.code == 'TOKEN_EXPIRED') {
        try {
          await refresh();
          return await readSession();
        } on ApiException catch (refreshError) {
          if (refreshError.status == 401 || refreshError.status == 403) {
            await _clearSession();
          }
          rethrow;
        }
      }
      if (error.status == 401 || error.status == 403) {
        await _clearSession();
      }
      rethrow;
    }
  }

  Future<void> refresh() =>
      _refreshing ??= _refreshTokens().whenComplete(() => _refreshing = null);

  Future<void> _refreshTokens() async {
    final refresh = client.session.tokens?.refreshToken;
    if (refresh == null) throw const ApiException(ApiFailure.authentication);
    final data = await client.post('mobile/auth/refresh', {
      'refresh_token': refresh,
    });
    await _accept(data);
  }

  Future<void> logout() async {
    final token = client.session.tokens?.refreshToken;
    if (token == null) {
      await _clearSession();
      return;
    }
    try {
      final result = await client.post('mobile/auth/logout', {
        'refresh_token': token,
      });
      if (result['code'] != 'LOGGED_OUT') {
        throw const ApiException(ApiFailure.response);
      }
    } on ApiException catch (error) {
      if (error.status != 401) rethrow;
    }
    await _clearSession();
  }
}

// API tài khoản chung cho ba vai trò; mọi chủ dữ liệu lấy từ JWT phía Backend.
class AccountApi {
  const AccountApi(this.auth, {this.isCurrent});
  final AuthApi auth;
  final bool Function()? isCurrent;
  Future<Map<String, dynamic>> _authorized(
    Future<Map<String, dynamic>> Function() send,
  ) async {
    if (isCurrent?.call() == false) {
      throw const ApiException(ApiFailure.response);
    }
    try {
      return await send();
    } on ApiException catch (failure) {
      if (failure.status != 401 || failure.code != 'TOKEN_EXPIRED') rethrow;
      if (isCurrent?.call() == false) {
        throw const ApiException(ApiFailure.authentication);
      }
      await auth.refresh();
      if (isCurrent?.call() == false) {
        throw const ApiException(ApiFailure.response);
      }
      return send();
    }
  }

  T _parse<T>(T Function() parser) {
    try {
      return parser();
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<AccountSummary> read() async {
    final data = await _authorized(
      () => auth.client.get('mobile/account', authorized: true),
    );
    return _parse(() => AccountSummary.fromJson(data));
  }

  Future<SessionUser> saveProfile(String name, String? avatar) async {
    final data = await _authorized(
      () => auth.client.post('mobile/account/profile', {
        'HoTen': name,
        'AnhDaiDien': avatar,
      }, authorized: true),
    );
    return _parse(() {
      if (data['code'] != 'PROFILE_UPDATED' ||
          data['user'] is! Map<String, dynamic>) {
        throw const FormatException();
      }
      return SessionUser.fromJson(data['user'] as Map<String, dynamic>);
    });
  }

  Future<String> uploadAvatar(UploadImage image) async {
    final data = await _authorized(
      () => auth.client.postImage('mobile/account/avatar', image),
    );
    return _parse(() {
      final value = data['data'];
      final raw = value is Map ? value['url'] : null;
      final uri = raw is String ? Uri.tryParse(raw) : null;
      if (data['code'] != 'UPLOAD_SUCCESS' ||
          uri?.scheme != 'https' ||
          uri!.host.isEmpty) {
        throw const FormatException();
      }
      return raw as String;
    });
  }

  Future<List<DeliveryAddress>> addresses() async {
    final data = await _authorized(
      () => auth.client.get('mobile/account/addresses', authorized: true),
    );
    return _parse(() => checkoutAddresses(data['items']));
  }

  Future<void> saveAddress(Map<String, dynamic> values, {String? id}) async {
    final data = await _authorized(
      () => auth.client.post(
        id == null
            ? 'mobile/account/addresses'
            : 'mobile/account/addresses/$id/update',
        values,
        authorized: true,
      ),
    );
    if (data['code'] != (id == null ? 'ADDRESS_CREATED' : 'ADDRESS_UPDATED')) {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> deleteAddress(String id) async {
    final data = await _authorized(
      () => auth.client.post(
        'mobile/account/addresses/$id/delete',
        {},
        authorized: true,
      ),
    );
    if (data['code'] != 'ADDRESS_DELETED') {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> makePrimary(String id) async {
    final data = await _authorized(
      () => auth.client.post(
        'mobile/account/addresses/$id/primary',
        {},
        authorized: true,
      ),
    );
    if (data['code'] != 'ADDRESS_UPDATED') {
      throw const ApiException(ApiFailure.response);
    }
  }
}

// Danh mục dùng lại nghiệp vụ công khai của Website qua CORS riêng cho Mobile.
class ProvinceApi {
  ProvinceApi({ApiTransport? transport})
    : _transport = transport ?? DioTransport(),
      _ownsTransport = transport == null;
  final ApiTransport _transport;
  final bool _ownsTransport;
  final _cache = <String, List<AddressLocation>>{};
  Future<List<AddressLocation>> _read(String path, {int? province}) async {
    if (_cache[path] case final cached?) return cached;
    try {
      // Origin cố định, không dùng ApiClient/phiên JWT và không gửi địa chỉ người dùng.
      final uri = Uri.https(
        'provinces.open-api.vn',
        '/api/v2/$path',
        province == null ? null : {'depth': '2'},
      );
      final response = await _transport
          .send(uri, 'GET', {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (response.status != 200) throw const FormatException();
      final raw = jsonDecode(response.body);
      if (province != null && (raw is! Map || raw['code'] != province)) {
        throw const FormatException();
      }
      final result = AddressLocation.parse(
        province == null ? raw : (raw as Map)['wards'],
        province: province,
      );
      _cache[path] = result;
      return result;
    } on Exception {
      throw const ApiException(
        ApiFailure.connection,
        code: 'PROVINCES_UNAVAILABLE',
      );
    }
  }

  Future<List<AddressLocation>> provinces() => _read('p/');
  Future<List<AddressLocation>> wards(int province) {
    if (province < 1) throw const ApiException(ApiFailure.response);
    return _read('p/$province', province: province);
  }

  void dispose() {
    if (_ownsTransport) _transport.close();
  }
}

class CatalogApi {
  const CatalogApi(this.client);
  final ApiClient client;

  Future<CatalogPage<T>> _list<T>(
    String path,
    String code,
    T Function(Map<String, dynamic>) parse,
    int page,
    Map<String, String> filters,
  ) async {
    final data = await client.get(
      'mobile/catalog/$path',
      queryParameters: {'page': '$page', ...filters},
    );
    try {
      return CatalogPage.parse(data, code, parse, page);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<CatalogPage<CatalogCategory>> categories({int page = 1}) => _list(
    'categories',
    'CATEGORIES_LISTED',
    CatalogCategory.fromJson,
    page,
    {'per_page': '100'},
  );
  Future<CatalogPage<CatalogPromotion>> promotions({int page = 1}) => _list(
    'promotions',
    'PROMOTIONS_LISTED',
    CatalogPromotion.fromJson,
    page,
    {'per_page': '100'},
  );
  Future<CatalogPage<CatalogProduct>> promotionProducts(
    int id, {
    int page = 1,
  }) => _list(
    'promotions/$id/products',
    'PROMOTION_PRODUCTS_LISTED',
    CatalogProduct.fromJson,
    page,
    {'per_page': '12'},
  );
  Future<CatalogPage<CatalogProduct>> products({
    String search = '',
    int? categoryId,
    bool? prescription,
    int page = 1,
    bool includeOffers = false,
  }) async {
    final data = await _list(
      'products',
      'PRODUCTS_LISTED',
      CatalogProduct.fromJson,
      page,
      {
        'per_page': '12',
        if (search.isNotEmpty) 'search': search,
        if (categoryId != null) 'category_id': '$categoryId',
        if (prescription != null) 'ke_don': '$prescription',
      },
    );
    if (!includeOffers) return data;
    // API danh sách chỉ có giá gốc. Đọc chi tiết theo nhóm tối đa bốn request để
    // thẻ tìm kiếm/danh mục cũng có giá/ưu đãi hiện hành, không suy giá trên client.
    final items = <CatalogProduct>[];
    for (var start = 0; start < data.items.length; start += 4) {
      items.addAll(
        await Future.wait(
          data.items.skip(start).take(4).map((item) => product(item.id)),
        ),
      );
    }
    return CatalogPage(items, data.page, data.pages, data.total);
  }

  Future<CatalogProduct> product(int id, {int? promotionId}) async {
    final data = await client.get(
      'mobile/catalog/products/$id',
      queryParameters: promotionId == null
          ? null
          : {'promotion_id': '$promotionId'},
    );
    try {
      if (data['code'] != 'PRODUCT_FOUND' ||
          data['product'] is! Map<String, dynamic>) {
        throw const FormatException();
      }
      return CatalogProduct.fromJson(data['product'] as Map<String, dynamic>);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }
}

// Điểm thưởng JWT; chỉ phát lại khi token bị từ chối trước xử lý.
class RewardsApi {
  const RewardsApi(this.auth);
  final AuthApi auth;
  Future<Map<String, dynamic>> _authorized(
    Future<Map<String, dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on ApiException catch (failure) {
      if (failure.status != 401 || failure.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      return send();
    }
  }

  Future<RewardsData> read({int page = 1}) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/rewards',
        authorized: true,
        queryParameters: {'page': '$page'},
      ),
    );
    try {
      return RewardsData.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<CheckInResult> checkIn() async {
    final data = await _authorized(
      () => auth.client.post('mobile/rewards/check-in', {}, authorized: true),
    );
    try {
      return CheckInResult.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }
}

// Tất cả endpoint đặt hàng/địa chỉ/thanh toán Mobile nằm tại đây.
class CheckoutApi {
  const CheckoutApi(this.auth, {this.offerId});
  final AuthApi auth;
  final String? offerId;
  Map<String, dynamic> _record(dynamic data) {
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data;
  }

  Future<Map<String, dynamic>> _authorized(
    Future<Map<String, dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on ApiException catch (failure) {
      if (failure.status != 401 || failure.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      return send();
    }
  }

  Future<List<DeliveryAddress>> addresses() async {
    final data = await _authorized(
      () => auth.client.get('mobile/checkout/addresses', authorized: true),
    );
    try {
      return checkoutAddresses(data['items']);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<DeliveryAddress> saveAddress(
    Map<String, dynamic> values, {
    String? id,
  }) async {
    final path = id == null
        ? 'mobile/checkout/addresses'
        : 'mobile/checkout/addresses/$id/update';
    final data = await _authorized(
      () => auth.client.post(path, values, authorized: true),
    );
    try {
      return DeliveryAddress.fromJson(_record(data['address']));
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<CheckoutQuote> quote(
    List<int> units,
    bool usePoints, {
    ReorderSelection? reorder,
  }) async {
    final data = await _authorized(
      () => auth.client.post(
        offerId != null
            ? 'mobile/chat/offers/${chatId(offerId)}/quote'
            : reorder == null
            ? 'mobile/checkout/quote'
            : 'mobile/checkout/orders/${reorder.orderId}/reorder/quote',
        {
          if (reorder == null && offerId == null) 'MaDonGia': units,
          if (reorder != null) 'MaChiTiet': reorder.lineIds,
          'DoiDiem': usePoints,
        },
        authorized: true,
      ),
    );
    try {
      return CheckoutQuote.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<PlacedOrder> create(
    Map<String, dynamic> values, {
    ReorderSelection? reorder,
  }) async {
    final data = await _authorized(
      () => auth.client.post(
        offerId != null
            ? 'mobile/chat/offers/${chatId(offerId)}/checkout'
            : reorder == null
            ? 'mobile/checkout/orders'
            : 'mobile/checkout/orders/${reorder.orderId}/reorder/checkout',
        offerId == null
            ? values
            : (Map<String, dynamic>.of(values)..remove('MaDonGia')),
        authorized: true,
      ),
    );
    try {
      return PlacedOrder.fromJson(_record(data['order']));
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<PlacedOrder> recover(String requestId) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/checkout/requests/$requestId',
        authorized: true,
      ),
    );
    try {
      return PlacedOrder.fromJson(_record(data['order']));
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<PlacedOrder> order(String id) async {
    final data = await _authorized(
      () => auth.client.get('mobile/checkout/orders/$id', authorized: true),
    );
    try {
      return PlacedOrder.fromJson(_record(data['order']));
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<PlacedOrder> orderDetail(String id) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/checkout/orders/$id/detail',
        authorized: true,
      ),
    );
    try {
      final order = PlacedOrder.fromJson(_record(data['order']));
      if (data['code'] != 'ORDER_DETAIL' || order.id != id) {
        throw const FormatException();
      }
      return order;
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<List<PlacedOrder>> orders({int page = 1}) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/checkout/orders',
        authorized: true,
        queryParameters: {'page': '$page'},
      ),
    );
    try {
      return checkoutOrders(data['items']);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<OrderPage> orderPage({int page = 1, String status = 'all'}) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/checkout/orders',
        authorized: true,
        queryParameters: {'page': '$page', 'status': status},
      ),
    );
    try {
      return OrderPage.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<PlacedOrder> cancelOrder(String id) async {
    final data = await _authorized(
      () => auth.client.post(
        'mobile/checkout/orders/$id/cancel',
        {},
        authorized: true,
      ),
    );
    try {
      final value = PlacedOrder.fromJson(_record(data['order']));
      if (data['code'] != 'ORDER_CANCELLED' ||
          value.id != id ||
          value.status != 4) {
        throw const FormatException();
      }
      return value;
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<List<OrderLine>> reorderOptions(String id) async {
    final data = await _authorized(
      () => auth.client.get(
        'mobile/checkout/orders/$id/reorder',
        authorized: true,
      ),
    );
    try {
      if (data['code'] != 'REORDER_OPTIONS' ||
          '${data['MaDonHang']}' != id ||
          data['items'] is! List) {
        throw const FormatException();
      }
      return List.unmodifiable(
        (data['items'] as List).map((i) => OrderLine.fromJson(_record(i))),
      );
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> reorderToCart(ReorderSelection selection) async {
    final data = await _authorized(
      () => auth.client.post(
        'mobile/checkout/orders/${selection.orderId}/reorder',
        {'MaChiTiet': selection.lineIds},
        authorized: true,
      ),
    );
    if (data['code'] != 'ORDER_REORDERED' ||
        data['unit_ids'] is! List ||
        (data['unit_ids'] as List).isEmpty) {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<Uri> payment(String id) async {
    final data = await _authorized(
      () => auth.client.post(
        'mobile/checkout/orders/$id/payment',
        {},
        authorized: true,
      ),
    );
    if (data['code'] != 'PAYMENT_LINK_CREATED' ||
        data['path'] != 'mobile/checkout/payment' ||
        data['ticket'] is! String) {
      throw const ApiException(ApiFailure.response);
    }
    return Uri.parse(
      '${auth.client.baseUrl.replaceFirst(RegExp(r'/$'), '')}/mobile/checkout/payment',
    ).replace(fragment: data['ticket'] as String);
  }
}

// Chỉ retry khi Backend từ chối token trước xử lý; không retry lỗi mạng khi thêm giỏ.
class CartApi {
  const CartApi(this.auth);
  final AuthApi auth;
  Future<CustomerCart> quote(
    List<CartLine> items, {
    required bool authorized,
  }) async {
    Future<Map<String, dynamic>> send() => auth.client.post(
      'mobile/cart/quote',
      {'items': items.map((item) => item.toEntry()).toList()},
      authorized: authorized,
    );
    final data = authorized ? await _authorized(send) : await send();
    try {
      return CustomerCart.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> update(int unitId, int destinationId, int quantity) async {
    final data = await _authorized(
      () => auth.client.post('mobile/cart/items/update', {
        'MaDonGia': unitId,
        'DonViMoi': destinationId,
        'SoLuong': quantity,
      }, authorized: true),
    );
    if (data['code'] != 'CART_ITEM_UPDATED') {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> remove(int unitId) async {
    final data = await _authorized(
      () => auth.client.post('mobile/cart/items/remove', {
        'MaDonGia': unitId,
      }, authorized: true),
    );
    if (data['code'] != 'CART_ITEM_REMOVED') {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> merge(Map<String, dynamic> batch) async {
    final data = await _authorized(
      () => auth.client.post('mobile/cart/merge', batch, authorized: true),
    );
    if (data['code'] != 'CART_MERGED') {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<Map<String, dynamic>> _authorized(
    Future<Map<String, dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on ApiException catch (error) {
      if (error.status != 401 || error.code != 'TOKEN_EXPIRED') rethrow;
      await auth.refresh();
      return send();
    }
  }

  Future<CustomerCart> read() async {
    final data = await _authorized(
      () => auth.client.get('mobile/cart', authorized: true),
    );
    try {
      return CustomerCart.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  Future<void> add(int productId, int unitId) async {
    final data = await _authorized(
      () => auth.client.post('mobile/cart/items', {
        'MaThuoc': productId,
        'MaDonGia': unitId,
      }, authorized: true),
    );
    if (data['code'] != 'CART_ITEM_ADDED') {
      throw const ApiException(ApiFailure.response);
    }
  }
}
