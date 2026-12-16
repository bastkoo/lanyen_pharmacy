// api.dart — Các endpoint Mobile: xác thực, tài khoản, danh mục, giỏ, đơn, tư vấn và quản lý.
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
// API MOBILE — danh mục công khai và nghiệp vụ JWT, tách khỏi cookie Website.
// ============================================================
/// Nhóm endpoint ManagerApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class ManagerApi {
  /// Khởi tạo ManagerApi với các dữ liệu và phụ thuộc được truyền vào.
  ManagerApi(this.auth);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;

  /// promotionProduct: Đọc cấu hình ưu đãi của một thuốc.
  /// API: GET /api/mobile/manager/promotions/{promotionId}/items/{productId}.
  Future<PromotionProduct> promotionProduct(int promotionId, int productId) =>
      _get(
        'promotions/$promotionId/items/$productId',
        {},
        'PROMOTION_ITEM_FOUND',
        (data) => PromotionProduct.fromJson(
          data['item'],
          asOf: data['as_of'] is String ? managerDate(data['as_of']) : null,
        ),
      );

  /// promotions: Đọc danh sách chương trình quản lý.
  /// API: GET /api/mobile/manager/promotions?page={page}&per_page=20.
  Future<PromotionPage<ManagerPromotion>> promotions(int page) => _get(
    'promotions',
    {'page': '$page', 'per_page': '20'},
    'PROMOTIONS_LISTED',
    (data) => PromotionPage.fromJson(
      data,
      (row, today) => ManagerPromotion.fromJson(row, today),
    ),
  );

  /// promotion: Đọc một chương trình và ngày đối chiếu từ máy chủ.
  /// API: GET /api/mobile/manager/promotions/{id}.
  Future<ManagerPromotion> promotion(int id) => _get(
    'promotions/$id',
    {},
    'PROMOTION_FOUND',
    (data) => ManagerPromotion.fromJson(
      data['promotion'],
      managerDate(data['as_of']),
    ),
  );

  /// promotionProducts: Tìm thuốc để chọn hoặc đọc thuốc đã nằm trong chương trình.
  /// API: GET /api/mobile/manager/promotions/products hoặc /api/mobile/manager/promotions/{promotionId}/items.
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
      (row, today) => PromotionProduct.fromJson(row, asOf: today),
    ),
  );

  /// _promotionWrite: Gửi cấu hình khuyến mãi; làm mới JWT chỉ khi token hết hạn.
  /// API: POST /api/mobile/manager/{path}.
  Future<Map<String, dynamic>> _promotionWrite(
    String path,
    String code,
    Map<String, dynamic> body,
  ) async {
    /// Gửi cấu hình khuyến mãi tới POST /api/mobile/manager/{path}.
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

  /// savePromotion: Tạo hoặc sửa tên, thời gian chương trình.
  /// API: POST /api/mobile/manager/promotions hoặc /api/mobile/manager/promotions/{id}/update.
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

  /// savePromotionProduct: Thêm hoặc sửa cấu hình thuốc khuyến mãi.
  /// API: POST /api/mobile/manager/promotions/{promotionId}/items hoặc POST /api/mobile/manager/promotions/{promotionId}/items/{productId}/update.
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

  /// deletePromotionProduct: Xóa thuốc khỏi chương trình khuyến mãi.
  /// API: POST /api/mobile/manager/promotions/{promotionId}/items/{productId}/delete.
  Future<void> deletePromotionProduct(int promotionId, int productId) =>
      _promotionWrite(
        'promotions/$promotionId/items/$productId/delete',
        'PROMOTION_ITEM_DELETED',
        const {},
      );

  /// summary: Đọc chỉ số tổng quan theo kỳ.
  /// API: GET /api/mobile/manager/dashboard/summary?days={days}.
  Future<ManagerSummary> summary(int days) => _get(
    'dashboard/summary',
    {'days': '$days'},
    'MANAGER_SUMMARY',
    (data) => ManagerSummary.fromJson(data, days),
  );

  /// _get: Đọc dữ liệu, kiểm tra mã phản hồi và chuyển sang model.
  /// API: GET /api/mobile/manager/{path}.
  Future<T> _get<T>(
    String path,
    Map<String, String> query,
    String code,
    T Function(Map<String, dynamic>) parse,
  ) async {
    /// Đọc dữ liệu quản lý từ GET /api/mobile/manager/{path}.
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

  /// revenue: Đọc doanh thu theo ngày.
  /// API: GET /api/mobile/manager/dashboard/revenue?days={days}.
  Future<ManagerRevenue> revenue(int days) => _get(
    'dashboard/revenue',
    {'days': '$days'},
    'MANAGER_REVENUE',
    (data) => ManagerRevenue.fromJson(data, days),
  );

  /// stock: Đọc lô sắp hết hạn hoặc thuốc tồn thấp theo phân trang.
  /// API: GET /api/mobile/manager/inventory/expiring hoặc /api/mobile/manager/inventory/low-stock.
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

/// Nhóm endpoint EmployeeOrdersApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class EmployeeOrdersApi {
  /// Khởi tạo EmployeeOrdersApi với các dữ liệu và phụ thuộc được truyền vào.
  EmployeeOrdersApi(this.auth);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;

  /// _counter: Gọi nghiệp vụ bán tại quầy; có body thì dùng POST, không có thì GET.
  /// API: GET hoặc POST /api/mobile/employee/counter{path}.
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

  /// counterCustomer: Tra khách hàng và số xu theo số điện thoại.
  /// API: GET /api/mobile/employee/counter/customer?phone={phone}.
  Future<CounterCustomer> counterCustomer(String phone) => _counter(
    '/customer',
    'COUNTER_CUSTOMER',
    CounterCustomer.fromJson,
    query: {'phone': phone},
  );

  /// counterProducts: Tìm thuốc bán tại quầy.
  /// API: GET /api/mobile/employee/counter/products?search={search}&page={page}&per_page=12.
  Future<CounterCatalog> counterProducts(String search, int page) => _counter(
    '/products',
    'COUNTER_PRODUCTS',
    CounterCatalog.fromJson,
    query: {'search': search, 'page': '$page', 'per_page': '12'},
  );

  /// counterQuote: Tính giá dự kiến và xu của bản nháp.
  /// API: POST /api/mobile/employee/counter/quote.
  Future<CounterQuote> counterQuote(Map<String, dynamic> body) =>
      _counter('/quote', 'COUNTER_QUOTE', CounterQuote.fromJson, body: body);

  /// counterCreate: Tạo đơn bán tại quầy.
  /// API: POST /api/mobile/employee/counter.
  Future<EmployeeOrderPreview> counterCreate(Map<String, dynamic> body) =>
      _counter(
        '',
        'COUNTER_CREATED',
        (data) => EmployeeOrderPreview.fromJson(data['order'], detail: true),
        body: body,
      );

  /// counterRead: Đọc đơn tại quầy đã tạo.
  /// API: GET /api/mobile/employee/counter/{id}.
  Future<EmployeeOrderPreview> counterRead(String id) => _counter(
    '/$id',
    'COUNTER_ORDER',
    (data) => EmployeeOrderPreview.fromJson(data['order'], detail: true),
  );

  /// counterComplete: Hoàn tất đơn tại quầy đủ điều kiện.
  /// API: POST /api/mobile/employee/counter/{id}/complete.
  Future<EmployeeOrderPreview> counterComplete(String id) => _counter(
    '/$id/complete',
    'COUNTER_COMPLETED',
    (data) => EmployeeOrderPreview.fromJson(data['order'], detail: true),
    body: {},
  );

  /// counterPending: Đọc đơn tại quầy chưa hoàn tất.
  /// API: GET /api/mobile/employee/counter/pending.
  Future<List<EmployeeOrderPreview>> counterPending() => _counter(
    '/pending',
    'COUNTER_PENDING',
    (data) => List.unmodifiable(
      (data['items'] as List).map((v) => EmployeeOrderPreview.fromJson(v)),
    ),
  );

  /// counterPaymentInfo: Lấy ticket, URL cầu nối và dữ liệu QR (nếu có) cho đơn tại quầy.
  /// API: POST /api/mobile/employee/counter/{id}/payment.
  Future<MobilePaymentInfo> counterPaymentInfo(
    String id,
  ) => _counter('/$id/payment', 'PAYMENT_LINK_CREATED', (data) {
    if (data['path'] != 'mobile/checkout/payment' ||
        data['ticket'] is! String) {
      throw const FormatException();
    }
    final uri = Uri.parse(
      '${auth.client.baseUrl.replaceFirst(RegExp(r'/$'), '')}/mobile/checkout/payment',
    ).replace(fragment: data['ticket'] as String);
    final rawQr = data['qr'];
    return MobilePaymentInfo(
      uri: uri,
      qr: rawQr is Map<String, dynamic> ? PaymentQrInfo.fromJson(rawQr) : null,
    );
  }, body: {});

  /// counterPayment: Lấy ticket và tạo URL cầu nối thanh toán; không tự xác nhận đã trả tiền.
  /// API: POST /api/mobile/employee/counter/{id}/payment.
  Future<Uri> counterPayment(String id) async =>
      (await counterPaymentInfo(id)).uri;

  /// returnDetail: Đọc món có thể trả, tiền hoàn và lịch sử.
  /// API: GET /api/mobile/employee/orders/{id}/returns.
  Future<EmployeeReturnDetail> returnDetail(String id) async {
    final data = await _get('mobile/employee/orders/$id/returns');
    return _returnResult(data, id, 'EMPLOYEE_RETURN_DETAIL');
  }

  /// _returnResult: Kiểm tra mã kết quả và mã đơn trước khi tạo model đổi trả.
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

  /// submitReturn: Trả từng món và đối chiếu biên nhận với mã yêu cầu.
  /// API: POST /api/mobile/employee/orders/{id}/returns.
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

  /// _get: Đọc endpoint được bên gọi truyền vào với JWT.
  /// API: GET {path} tương đối với URL gốc /api/.
  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String>? query,
  ]) async {
    /// Gửi GET tới {path} tương đối với /api/, kèm JWT nhân viên.
    Future<Map<String, dynamic>> send() =>
        auth.client.get(path, authorized: true, queryParameters: query);
    return _authorized(send);
  }

  /// _authorized: Thực hiện yêu cầu JWT; chỉ làm mới token và gọi lại khi Backend báo TOKEN_EXPIRED.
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

  /// orders: Tìm và lọc các đơn nhân viên được xử lý.
  /// API: GET /api/mobile/employee/orders?status={status}&page={page}&per_page=20.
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

  /// home: Đọc số liệu công việc của nhân viên.
  /// API: GET /api/mobile/employee/home.
  Future<EmployeeHomeResponse> home() async {
    final data = await _get('mobile/employee/home');
    try {
      return EmployeeHomeResponse.fromJson(data);
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  /// detail: Đọc chi tiết và đối chiếu mã đơn.
  /// API: GET /api/mobile/employee/orders/{id}/detail.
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

  /// update: Chuyển trạng thái với trạng thái gốc và trạng thái đích.
  /// API: POST /api/mobile/employee/orders/{id}/status.
  Future<void> update(EmployeeOrderPreview order, int target) => _mutate(
    order.id!,
    'status',
    {'from_status': order.status, 'to_status': target},
    'EMPLOYEE_ORDER_UPDATED',
    target,
  );

  /// cancel: Yêu cầu hủy đơn.
  /// API: POST /api/mobile/employee/orders/{id}/cancel.
  Future<void> cancel(EmployeeOrderPreview order) =>
      _mutate(order.id!, 'cancel', {}, 'EMPLOYEE_ORDER_CANCELLED', 4);

  /// _mutate: Gửi thay đổi và kiểm tra trạng thái đơn trong phản hồi.
  /// API: POST /api/mobile/employee/orders/{id}/{action}.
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

/// Nhóm endpoint ChatApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class ChatApi {
  /// Khởi tạo ChatApi với các dữ liệu và phụ thuộc được truyền vào.
  const ChatApi(this.auth);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;

  /// _authorized: Thực hiện yêu cầu JWT; chỉ làm mới token và gọi lại khi Backend báo TOKEN_EXPIRED.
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

  /// _parse: Kiểm tra và chuyển dữ liệu nhận được sang model, ánh xạ lỗi định dạng.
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

  /// _messages: Chọn đường dẫn lịch sử tin của khách, hội thoại dược sĩ hoặc AI.
  String _messages({String? threadId, bool ai = false}) => ai
      ? 'ai/messages'
      : threadId == null
      ? 'messages'
      : 'threads/${chatId(threadId)}/messages';

  /// history: Đọc lịch sử đúng kênh, dùng before để lấy tin cũ.
  /// API: GET /api/mobile/chat/messages, /api/mobile/chat/threads/{threadId}/messages hoặc /api/mobile/chat/ai/messages.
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

  /// queue: Đọc hộp thư tư vấn của dược sĩ.
  /// API: GET /api/mobile/chat/threads?search={search}&page={page}.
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

  /// unread: Đếm tin chưa đọc của khách hoặc nhân viên.
  /// API: GET /api/mobile/chat/unread hoặc /api/mobile/chat/threads/unread.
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

  /// _post: Gửi thao tác hội thoại với JWT hiện hành.
  /// API: POST /api/mobile/chat/{path}.
  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) =>
      _authorized(
        () => auth.client.post('mobile/chat/$path', body, authorized: true),
      );

  /// send: Gửi tin tới kênh dược sĩ hoặc AI.
  /// API: POST /api/mobile/chat/messages, /api/mobile/chat/threads/{threadId}/messages hoặc /api/mobile/chat/ai.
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

  /// claim: Tiếp nhận hoặc kết thúc tư vấn.
  /// API: POST /api/mobile/chat/threads/{id}/claim hoặc /api/mobile/chat/threads/{id}/finish.
  Future<ChatThread> claim(String id, {bool finish = false}) async {
    final data = await _post(
      'threads/${chatId(id)}/${finish ? 'finish' : 'claim'}',
      {},
    );
    return _parse(data, () => ChatThread.fromJson(chatRecord(data['thread'])));
  }

  /// read: Đánh dấu đã đọc tới mã tin nhắn.
  /// API: POST /api/mobile/chat/read hoặc /api/mobile/chat/threads/{threadId}/read.
  Future<void> read(String id, {String? threadId}) async {
    final data = await _post(
      threadId == null ? 'read' : 'threads/${chatId(threadId)}/read',
      {'last_id': chatId(id)},
    );
    _parse(data, () => true);
  }

  /// upload: Tải ảnh hội thoại và kiểm tra URL HTTPS trả về.
  /// API: POST multipart /api/mobile/chat/images hoặc /api/mobile/chat/threads/{threadId}/images.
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

  /// addOffer: Thêm thuốc được dược sĩ đề xuất vào giỏ.
  /// API: POST /api/mobile/chat/offers/{messageId}/cart.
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

/// Nhóm endpoint AuthApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class AuthApi {
  /// Khởi tạo AuthApi với các dữ liệu và phụ thuộc được truyền vào.
  AuthApi(this.client);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ApiClient client;
  Future<void>? _refreshing;

  /// _clearSession: Xóa phiên lưu trữ, chuyển lỗi lưu trữ thành lỗi API phù hợp.
  Future<void> _clearSession() async {
    try {
      await client.session.clear();
    } on Exception {
      throw const ApiException(ApiFailure.storage);
    }
  }

  /// _parse: Kiểm tra và chuyển dữ liệu nhận được sang model, ánh xạ lỗi định dạng.
  T _parse<T>(T Function() parser) {
    try {
      return parser();
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  /// requestOtp: Yêu cầu OTP cho số điện thoại.
  /// API: POST /api/mobile/auth/otp/request.
  Future<OtpDelivery> requestOtp(String phone) async {
    final data = await client.post('mobile/auth/otp/request', {'phone': phone});
    return _parse(() => OtpDelivery.fromJson(data));
  }

  /// verifyOtp: Gửi challenge_token và OTP để xác minh.
  /// API: POST /api/mobile/auth/otp/verify.
  Future<AuthResult> verifyOtp(String challenge, String otp) async {
    final data = await client.post('mobile/auth/otp/verify', {
      'challenge_token': challenge,
      'otp': otp,
    });
    return _accept(data);
  }

  /// register: Gửi registration_token và tên để hoàn tất đăng ký.
  /// API: POST /api/mobile/auth/register.
  Future<AuthResult> register(String registrationToken, String name) async {
    final data = await client.post('mobile/auth/register', {
      'registration_token': registrationToken,
      'ho_ten': name,
    });
    return _accept(data);
  }

  /// _accept: Đọc kết quả xác thực và lưu cặp token nếu đăng nhập thành công.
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

  /// readSession: Đọc người dùng từ access token.
  /// API: GET /api/mobile/auth/me.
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

  /// restoreSession: Khôi phục token, gọi GET /api/mobile/auth/me; khi hết hạn dùng POST /api/mobile/auth/refresh rồi kiểm tra lại.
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

  /// refresh: Gộp các yêu cầu làm mới phiên đồng thời; gọi POST /api/mobile/auth/refresh qua _refreshTokens.
  Future<void> refresh() =>
      _refreshing ??= _refreshTokens().whenComplete(() => _refreshing = null);

  /// _refreshTokens: Đổi refresh token lấy cặp token mới.
  /// API: POST /api/mobile/auth/refresh.
  Future<void> _refreshTokens() async {
    final refresh = client.session.tokens?.refreshToken;
    if (refresh == null) throw const ApiException(ApiFailure.authentication);
    final data = await client.post('mobile/auth/refresh', {
      'refresh_token': refresh,
    });
    await _accept(data);
  }

  /// logout: Thu hồi phiên bằng refresh token rồi dọn dữ liệu cục bộ.
  /// API: POST /api/mobile/auth/logout.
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
/// Nhóm endpoint AccountApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class AccountApi {
  /// Khởi tạo AccountApi với các dữ liệu và phụ thuộc được truyền vào.
  const AccountApi(this.auth, {this.isCurrent});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;
  final bool Function()? isCurrent;

  /// _authorized: Thực hiện yêu cầu JWT; chỉ làm mới token và gọi lại khi Backend báo TOKEN_EXPIRED.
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

  /// _parse: Kiểm tra và chuyển dữ liệu nhận được sang model, ánh xạ lỗi định dạng.
  T _parse<T>(T Function() parser) {
    try {
      return parser();
    } on FormatException {
      throw const ApiException(ApiFailure.response);
    }
  }

  /// read: Đọc hồ sơ và số dư xu của tài khoản.
  /// API: GET /api/mobile/account.
  Future<AccountSummary> read() async {
    final data = await _authorized(
      () => auth.client.get('mobile/account', authorized: true),
    );
    return _parse(() => AccountSummary.fromJson(data));
  }

  /// saveProfile: Lưu tên và URL ảnh đại diện.
  /// API: POST /api/mobile/account/profile.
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

  /// uploadAvatar: Tải tệp ảnh đại diện và kiểm tra phản hồi URL.
  /// API: POST multipart /api/mobile/account/avatar.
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

  /// addresses: Đọc địa chỉ thuộc người dùng JWT.
  /// API: GET /api/mobile/account/addresses.
  Future<List<DeliveryAddress>> addresses() async {
    final data = await _authorized(
      () => auth.client.get('mobile/account/addresses', authorized: true),
    );
    return _parse(() => checkoutAddresses(data['items']));
  }

  /// saveAddress: Thêm hoặc sửa địa chỉ.
  /// API: POST /api/mobile/account/addresses hoặc /api/mobile/account/addresses/{id}/update.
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

  /// deleteAddress: Xóa địa chỉ thuộc tài khoản.
  /// API: POST /api/mobile/account/addresses/{id}/delete.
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

  /// makePrimary: Đặt địa chỉ mặc định.
  /// API: POST /api/mobile/account/addresses/{id}/primary.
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
/// Nhóm endpoint ProvinceApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class ProvinceApi {
  /// Khởi tạo ProvinceApi với các dữ liệu và phụ thuộc được truyền vào.
  ProvinceApi({ApiTransport? transport})
    : _transport = transport ?? DioTransport(),
      _ownsTransport = transport == null;
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ApiTransport _transport;
  final bool _ownsTransport;
  final _cache = <String, List<AddressLocation>>{};

  /// _read: Đọc danh mục địa chỉ, lưu cache; không gửi JWT hay địa chỉ người dùng.
  /// API: GET https://provinces.open-api.vn/api/v2/{path}.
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

  /// provinces: Đọc các tỉnh thành.
  /// API: GET https://provinces.open-api.vn/api/v2/p/.
  Future<List<AddressLocation>> provinces() => _read('p/');

  /// wards: Đọc phường xã của tỉnh thành được chọn.
  /// API: GET https://provinces.open-api.vn/api/v2/p/{province}?depth=2.
  Future<List<AddressLocation>> wards(int province) {
    if (province < 1) throw const ApiException(ApiFailure.response);
    return _read('p/$province', province: province);
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  void dispose() {
    if (_ownsTransport) _transport.close();
  }
}

/// Nhóm endpoint CatalogApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class CatalogApi {
  /// Khởi tạo CatalogApi với các dữ liệu và phụ thuộc được truyền vào.
  const CatalogApi(this.client);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ApiClient client;

  /// _list: Đọc danh sách công khai và kiểm tra dữ liệu phân trang.
  /// API: GET /api/mobile/catalog/{path}.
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

  /// categories: Đọc danh mục thuốc.
  /// API: GET /api/mobile/catalog/categories?page={page}&per_page=100.
  Future<CatalogPage<CatalogCategory>> categories({int page = 1}) => _list(
    'categories',
    'CATEGORIES_LISTED',
    CatalogCategory.fromJson,
    page,
    {'per_page': '100'},
  );

  /// promotions: Đọc chương trình khuyến mãi công khai.
  /// API: GET /api/mobile/catalog/promotions?page={page}&per_page=100.
  Future<CatalogPage<CatalogPromotion>> promotions({int page = 1}) => _list(
    'promotions',
    'PROMOTIONS_LISTED',
    CatalogPromotion.fromJson,
    page,
    {'per_page': '100'},
  );

  /// promotionProducts: Đọc các thuốc trong chương trình.
  /// API: GET /api/mobile/catalog/promotions/{id}/products.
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

  /// products: Tìm và lọc thuốc; includeOffers đọc thêm /products/{id} theo nhóm tối đa bốn yêu cầu.
  /// API: GET /api/mobile/catalog/products.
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

  /// product: Đọc thuốc, truyền promotion_id khi xem theo chương trình.
  /// API: GET /api/mobile/catalog/products/{id}.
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
/// Nhóm endpoint RewardsApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class RewardsApi {
  /// Khởi tạo RewardsApi với các dữ liệu và phụ thuộc được truyền vào.
  const RewardsApi(this.auth);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;

  /// _authorized: Thực hiện yêu cầu JWT; chỉ làm mới token và gọi lại khi Backend báo TOKEN_EXPIRED.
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

  /// read: Đọc số dư, lịch sử xu và tuần điểm danh.
  /// API: GET /api/mobile/rewards?page={page}.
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

  /// checkIn: Yêu cầu nhận xu điểm danh và đọc kết quả.
  /// API: POST /api/mobile/rewards/check-in.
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
/// Nhóm endpoint CheckoutApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class CheckoutApi {
  /// Khởi tạo CheckoutApi với các dữ liệu và phụ thuộc được truyền vào.
  const CheckoutApi(this.auth, {this.offerId});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;
  final String? offerId;

  /// _record: Yêu cầu giá trị đầu vào là một đối tượng JSON hợp lệ.
  Map<String, dynamic> _record(dynamic data) {
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data;
  }

  /// _authorized: Thực hiện yêu cầu JWT; chỉ làm mới token và gọi lại khi Backend báo TOKEN_EXPIRED.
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

  /// addresses: Đọc địa chỉ nhận hàng khi đặt đơn.
  /// API: GET /api/mobile/checkout/addresses.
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

  /// saveAddress: Thêm hoặc sửa địa chỉ trong luồng đặt đơn.
  /// API: POST /api/mobile/checkout/addresses hoặc /api/mobile/checkout/addresses/{id}/update.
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

  /// quote: Báo giá giỏ, đề xuất dược sĩ hoặc lựa chọn mua lại tùy ngữ cảnh.
  /// API: POST /api/mobile/checkout/quote; /api/mobile/chat/offers/{offerId}/quote; /api/mobile/checkout/orders/{orderId}/reorder/quote.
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

  /// create: Tạo đơn từ giỏ, đề xuất hoặc mua lại tùy ngữ cảnh.
  /// API: POST /api/mobile/checkout/orders; /api/mobile/chat/offers/{offerId}/checkout; /api/mobile/checkout/orders/{orderId}/reorder/checkout.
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

  /// recover: Đối soát đơn theo mã yêu cầu sau gián đoạn tạo đơn.
  /// API: GET /api/mobile/checkout/requests/{requestId}.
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

  /// order: Đọc trạng thái đơn của khách hàng.
  /// API: GET /api/mobile/checkout/orders/{id}.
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

  /// orderDetail: Đọc chi tiết và đối chiếu mã đơn phản hồi.
  /// API: GET /api/mobile/checkout/orders/{id}/detail.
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

  /// orders: Đọc danh sách đơn của tài khoản.
  /// API: GET /api/mobile/checkout/orders?page={page}.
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

  /// orderPage: Đọc trang đơn theo bộ lọc trạng thái.
  /// API: GET /api/mobile/checkout/orders?page={page}&status={status}.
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

  /// cancelOrder: Hủy đơn và kiểm tra phản hồi trạng thái đã hủy.
  /// API: POST /api/mobile/checkout/orders/{id}/cancel.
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

  /// reorderOptions: Đọc các thuốc có thể chọn mua lại.
  /// API: GET /api/mobile/checkout/orders/{id}/reorder.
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

  /// reorderToCart: Thêm các dòng thuốc được chọn từ đơn cũ vào giỏ.
  /// API: POST /api/mobile/checkout/orders/{orderId}/reorder.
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

  /// paymentInfo: Lấy ticket, URL cầu nối và thông tin QR (nếu có); trạng thái thanh toán vẫn do Backend quyết định.
  /// API: POST /api/mobile/checkout/orders/{id}/payment.
  Future<MobilePaymentInfo> paymentInfo(String id) async {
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
    final uri = Uri.parse(
      '${auth.client.baseUrl.replaceFirst(RegExp(r'/$'), '')}/mobile/checkout/payment',
    ).replace(fragment: data['ticket'] as String);
    final rawQr = data['qr'];
    return MobilePaymentInfo(
      uri: uri,
      qr: rawQr is Map<String, dynamic> ? PaymentQrInfo.fromJson(rawQr) : null,
    );
  }

  /// payment: Lấy ticket cho URL /api/mobile/checkout/payment; trạng thái thanh toán vẫn do Backend quyết định.
  /// API: POST /api/mobile/checkout/orders/{id}/payment.
  Future<Uri> payment(String id) async => (await paymentInfo(id)).uri;
}

// Chỉ retry khi Backend từ chối token trước xử lý; không retry lỗi mạng khi thêm giỏ.
/// Nhóm endpoint CartApi; tái sử dụng ApiClient và cơ chế xác thực hiện có.
class CartApi {
  /// Khởi tạo CartApi với các dữ liệu và phụ thuộc được truyền vào.
  const CartApi(this.auth);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthApi auth;

  /// quote: Lấy báo giá các dòng giỏ; có thể gửi có hoặc không có JWT theo ngữ cảnh.
  /// API: POST /api/mobile/cart/quote.
  Future<CustomerCart> quote(
    List<CartLine> items, {
    required bool authorized,
  }) async {
    /// Gửi các dòng giỏ tới POST /api/mobile/cart/quote để lấy báo giá.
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

  /// update: Đổi đơn vị bán hoặc số lượng dòng giỏ.
  /// API: POST /api/mobile/cart/items/update.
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

  /// remove: Xóa dòng giỏ theo mã đơn giá.
  /// API: POST /api/mobile/cart/items/remove.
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

  /// merge: Hợp nhất giỏ khách vào tài khoản theo dữ liệu đồng bộ.
  /// API: POST /api/mobile/cart/merge.
  Future<void> merge(Map<String, dynamic> batch) async {
    final data = await _authorized(
      () => auth.client.post('mobile/cart/merge', batch, authorized: true),
    );
    if (data['code'] != 'CART_MERGED') {
      throw const ApiException(ApiFailure.response);
    }
  }

  /// _authorized: Thực hiện yêu cầu JWT; chỉ làm mới token và gọi lại khi Backend báo TOKEN_EXPIRED.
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

  /// read: Đọc giỏ của người dùng đã đăng nhập.
  /// API: GET /api/mobile/cart.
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

  /// add: Thêm thuốc và đơn vị bán vào giỏ tài khoản.
  /// API: POST /api/mobile/cart/items.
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
