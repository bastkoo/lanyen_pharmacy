// employee_counter_controller.dart — Các bước bán tại quầy: khách hàng, thuốc, báo giá, tạo đơn và thanh toán.
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/counter_sale.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../../models/employee_order.dart';
import '../auth/auth_controller.dart';

/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho các bước bán tại quầy: khách hàng, thuốc, báo giá, tạo đơn và thanh toán.
class EmployeeCounterController extends ChangeNotifier {
  /// Khởi tạo EmployeeCounterController với các dữ liệu và phụ thuộc được truyền vào.
  EmployeeCounterController(this.auth)
    : api = EmployeeOrdersApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(sessionChanged);
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final EmployeeOrdersApi api;
  final int owner;
  CounterCustomer? customer;
  CounterQuote? quote;
  EmployeeOrderPreview? order;
  List<CatalogProduct> products = [];
  List<EmployeeOrderPreview> pending = [];
  final List<CounterSelection> cart = [];
  bool busy = false, redeem = false, disposed = false;
  bool syncingOrder = false;
  bool verifyRequired = false;
  int step = 0, method = 0, page = 0, total = 0, epoch = 0;
  final List<int> stepHistory = [];
  String search = '', name = '';
  String? error;
  MobilePaymentInfo? paymentInfo;
  Uri? get payment => paymentInfo?.uri;
  Map<String, dynamic>? submitted;

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      !disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;

  /// editable: Kiểm tra bản nháp tại quầy còn được thay đổi.
  bool get editable => !busy && submitted == null && order == null;

  /// emit: Thông báo các thay đổi state cho thành phần đang lắng nghe.
  void emit() {
    if (!disposed) notifyListeners();
  }

  /// sessionChanged: Đồng bộ state và dữ liệu riêng tư khi phiên người dùng thay đổi.
  void sessionChanged() {
    if (active) return;
    epoch++;
    customer = null;
    quote = null;
    order = null;
    products = [];
    pending = [];
    cart.clear();
    submitted = null;
    paymentInfo = null;
    busy = false;
    emit();
  }

  /// run: Bao thao tác bằng trạng thái chờ và xử lý lỗi của chức năng.
  Future<void> run(Future<void> Function() action) async {
    if (!active || busy) return;
    final version = epoch;
    busy = true;
    error = null;
    emit();
    try {
      await action();
    } on ApiException catch (e) {
      if (active && version == epoch) {
        if (order == null &&
            [400, 409].contains(e.status) &&
            e.code != 'COUNTER_REQUEST_CHANGED') {
          submitted = null;
          quote = null;
        }
        error = switch (e.code) {
          'INVALID_PHONE' =>
            'Số điện thoại chưa hợp lệ. Vui lòng kiểm tra lại.',
          'CUSTOMER_NAME_REQUIRED' => 'Vui lòng nhập tên khách hàng mới.',
          'CUSTOMER_UNAVAILABLE' => 'Tài khoản khách hàng hiện không khả dụng.',
          'OUT_OF_STOCK' =>
            'Thuốc hoặc quy cách đã hết hàng. Hãy kiểm tra lại giỏ.',
          'QUOTE_CHANGED' || 'PRICE_CHANGED' =>
            'Giá hoặc ưu đãi đã thay đổi. Vui lòng lấy lại báo giá.',
          'PAYMENT_PENDING' =>
            'Máy chủ chưa xác nhận thanh toán. Hãy kiểm tra lại sau.',
          _ => e.message,
        };
      }
    } finally {
      if (active && version == epoch) {
        busy = false;
        emit();
      }
    }
  }

  /// lookup: Tra khách hàng theo số điện thoại và cập nhật số dư xu.
  Future<void> lookup(String phone) => run(() async {
    final value = await api.counterCustomer(phone.trim());
    if (!active) return;
    customer = value;
    name = value.name;
    quote = null;
  });

  /// changeCustomer: Đồng bộ hoặc đặt lại khách hàng của phiên, bản nháp hiện tại.
  void changeCustomer() {
    if (!editable) return;
    customer = null;
    quote = null;
    redeem = false;
    step = 0;
    stepHistory.clear();
    emit();
  }

  /// go: Chuyển bước bán tại quầy khi dữ liệu đáp ứng điều kiện.
  void go(int value) {
    if (!editable) return;
    if (value == step) return;
    stepHistory.add(step);
    step = value;
    quote = null;
    emit();
  }

  /// back: Quay về bước trước của quy trình tạo đơn.
  void back() {
    if (!editable || stepHistory.isEmpty) return;
    step = stepHistory.removeLast();
    emit();
  }

  /// catalog: Tải thuốc để chọn vào đơn hoặc chương trình.
  Future<void> catalog({String? query, bool more = false}) => run(() async {
    final wanted = query ?? search;
    final next = more ? page + 1 : 1;
    final value = await api.counterProducts(wanted, next);
    if (!active) return;
    search = wanted;
    page = value.page;
    total = value.total;
    products = more ? [...products, ...value.items] : value.items;
  });

  /// add: Thêm thuốc theo đơn vị được chọn vào bản nháp hoặc giỏ.
  void add(CatalogProduct product, CatalogPrice unit) {
    if (!editable || !unit.available) return;
    final found = cart.where((v) => v.unit.id == unit.id).firstOrNull;
    if (found != null) {
      found.quantity++;
    } else if (cart.length < 100) {
      cart.add(CounterSelection(product, unit));
    }
    quote = null;
    emit();
  }

  /// quantity: Cập nhật số lượng, xóa mục khi phù hợp và làm mới báo giá.
  void quantity(CounterSelection line, int value) {
    if (!editable || value > 2147483647) return;
    if (value <= 0) {
      cart.remove(line);
    } else {
      line.quantity = value;
    }
    quote = null;
    emit();
  }

  /// payload: Tạo dữ liệu gửi từ bản nháp đang thao tác.
  Map<String, dynamic> get payload => {
    'SDT': customer!.phone,
    'DoiDiem': redeem,
    'items': cart.map((v) => v.toJson()).toList(),
  };

  /// pricing: Yêu cầu Backend tính lại giá trị đơn tại quầy.
  Future<void> pricing() => run(() async {
    quote = null;
    final value = await api.counterQuote(payload);
    if (active) quote = value;
  });

  /// usePoints: Đổi lựa chọn dùng xu trong đơn tại quầy và cập nhật báo giá.
  void usePoints(bool value) {
    if (!editable) return;
    redeem = value;
    quote = null;
    emit();
  }

  /// paymentMethod: Đổi phương thức thanh toán của bản nháp tại quầy.
  void paymentMethod(int value) {
    if (!editable) return;
    method = value;
    emit();
  }

  /// create: Tạo đơn hoặc chương trình theo dữ liệu đã được xác nhận.
  Future<void> create() => run(() async {
    if (submitted == null) {
      if (quote == null || customer == null || cart.isEmpty) return;
      final bytes = List.generate(16, (_) => Random.secure().nextInt(256));
      bytes[6] = (bytes[6] & 15) | 64;
      bytes[8] = (bytes[8] & 63) | 128;
      final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      submitted = {
        ...payload,
        'HoTen': name.trim(),
        'PhuongThucThanhToan': method,
        'TongThanhToan': quote!.total.toString(),
        'request_id':
            '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}',
      };
    }
    final result = await api.counterCreate(submitted!);
    if (active) {
      order = result;
      paymentInfo = null;
    }
  });

  /// readOrder: Đọc lại đơn để đồng bộ trạng thái từ Backend.
  Future<void> readOrder() => run(() async {
    final result = await api.counterRead(order!.id!);
    if (active) {
      order = result;
      verifyRequired = false;
    }
  });

  /// syncOrderSilently: Đồng bộ trạng thái đơn nền mà không bật trạng thái tải của giao diện.
  Future<void> syncOrderSilently() async {
    final current = order;
    final orderId = current?.id;
    if (!active || syncingOrder || orderId == null) return;
    syncingOrder = true;
    try {
      final result = await api.counterRead(orderId);
      if (!active || order?.id != orderId) return;
      final changed = order!.status != result.status ||
          order!.paymentStatus != result.paymentStatus;
      order = result;
      if (changed) emit();
    } on ApiException {
      // Giữ nguyên trạng thái đang hiển thị; lần polling tiếp theo sẽ thử lại.
    } finally {
      syncingOrder = false;
    }
  }

  /// cancel: Hủy đơn hoặc tác vụ được chọn sau khi kiểm tra điều kiện.
  Future<void> cancel() => run(() async {
    if (order?.canCancel != true || verifyRequired) return;
    // Chỉ mở thao tác khác sau khi đọc lại kết quả hủy từ máy chủ.
    verifyRequired = true;
    paymentInfo = null;
    await api.cancel(order!);
    final result = await api.counterRead(order!.id!);
    if (active) {
      order = result;
      verifyRequired = false;
    }
  });

  /// preparePayment: Lấy liên kết và dữ liệu QR thanh toán cho đơn tại quầy.
  Future<void> preparePayment({bool reload = false}) => run(() async {
    if (verifyRequired || (paymentInfo != null && !reload)) return;
    final result = await api.counterPaymentInfo(order!.id!);
    if (active) paymentInfo = result;
  });

  /// complete: Yêu cầu hoàn tất đơn tại quầy đủ điều kiện thanh toán.
  Future<void> complete() => run(() async {
    if (verifyRequired) return;
    final result = await api.counterComplete(order!.id!);
    if (active) {
      order = result;
      paymentInfo = null;
    }
  });

  /// loadPending: Tải các đơn tại quầy chưa hoàn tất.
  Future<void> loadPending() => run(() async {
    final result = await api.counterPending();
    if (active) pending = result;
  });

  /// resume: Khôi phục thao tác với đơn tại quầy đã tạo trước đó.
  Future<void> resume(EmployeeOrderPreview value) => run(() async {
    final result = await api.counterRead(value.id!);
    if (active) {
      order = result;
      paymentInfo = null;
    }
  });

  /// reset: Xóa bản nháp cũ và bắt đầu quy trình tạo đơn mới.
  void reset() {
    if (busy || (submitted != null && order == null)) return;
    customer = null;
    order = null;
    submitted = null;
    paymentInfo = null;
    quote = null;
    cart.clear();
    step = 0;
    stepHistory.clear();
    redeem = false;
    error = null;
    verifyRequired = false;
    emit();
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    disposed = true;
    epoch++;
    auth.removeListener(sessionChanged);
    super.dispose();
  }
}
