// customer_orders_controller.dart — Tải, lọc đơn hàng và quản lý lựa chọn mua lại.
import 'package:flutter/foundation.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import 'customer_messages.dart';
import '../../models/checkout.dart';

// Phân trang theo bộ lọc của Backend; badge luôn là tổng đơn 0–1 của tài khoản.
/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho tải, lọc đơn hàng và quản lý lựa chọn mua lại.
class CustomerOrdersController extends ChangeNotifier {
  /// Khởi tạo CustomerOrdersController với các dữ liệu và phụ thuộc được truyền vào.
  CustomerOrdersController(this.api);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CheckoutApi api;
  List<PlacedOrder> items = [];
  String status = 'all';
  String? error;
  int processing = 0, page = 1, _version = 0;
  bool loading = false, more = true, _disposed = false;
  final Set<String> cancelling = {}, uncertain = {};

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// filter: Đổi bộ lọc trạng thái và tải lại danh sách đơn.
  Future<void> filter(String value) async {
    if (status == value) return;
    status = value;
    items = [];
    await load(reset: true);
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load({bool reset = false}) async {
    if (_disposed || (loading && !reset)) return;
    final version = ++_version;
    final requested = reset ? 1 : page;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.orderPage(page: requested, status: status);
      if (_disposed || version != _version) return;
      items = reset ? result.items : [...items, ...result.items];
      processing = result.processing;
      page = requested + 1;
      more = items.length < result.total;
      if (reset) uncertain.clear();
    } on ApiException catch (failure) {
      if (version == _version) error = orderFailure(failure);
    } finally {
      if (!_disposed && version == _version) {
        loading = false;
        _emit();
      }
    }
  }

  /// cancel: Hủy đơn hoặc tác vụ được chọn sau khi kiểm tra điều kiện.
  Future<void> cancel(PlacedOrder order) async {
    if (_disposed ||
        cancelling.contains(order.id) ||
        uncertain.contains(order.id)) {
      return;
    }
    cancelling.add(order.id);
    error = null;
    _emit();
    try {
      final result = await api.cancelOrder(order.id);
      if (_disposed) return;
      _replace(order.updated(result));
      await load(reset: true);
    } on ApiException catch (failure) {
      if (_disposed) return;
      // Chỉ GET đối chiếu sau lỗi; không tự phát lại lệnh hủy khi mất phản hồi.
      try {
        final result = await api.order(order.id);
        if (_disposed) return;
        _replace(order.updated(result));
        if (result.status == 4) {
          await load(reset: true);
          return;
        }
      } on ApiException {
        /* Giữ đơn hiện có và báo kết quả chưa xác định. */
      }
      if (_disposed) return;
      if (failure.status == null || (failure.status ?? 0) >= 500) {
        uncertain.add(order.id);
      }
      error = uncertain.contains(order.id)
          ? 'Chưa xác định được kết quả hủy. Vui lòng tải lại đơn trước khi thử tiếp.'
          : orderFailure(failure);
    } finally {
      cancelling.remove(order.id);
      _emit();
    }
  }

  /// _replace: Thay bản đơn vừa cập nhật vào danh sách đang hiển thị.
  void _replace(PlacedOrder value) {
    items = items.map((i) => i.id == value.id ? value : i).toList();
    _emit();
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _version++;
    super.dispose();
  }
}

// Mua lại chỉ nhận mã dòng đơn cũ; Backend kiểm tra lại giá, tồn kho và quyền mua.
/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho tải, lọc đơn hàng và quản lý lựa chọn mua lại.
class CustomerReorderController extends ChangeNotifier {
  /// Khởi tạo CustomerReorderController với các dữ liệu và phụ thuộc được truyền vào.
  CustomerReorderController(this.api, this.orderId);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CheckoutApi api;
  final String orderId;
  List<OrderLine> items = [];
  final Set<String> selected = {};
  bool loading = false,
      busy = false,
      uncertain = false,
      backendAdvice = false,
      _disposed = false;
  String? error;

  /// needsAdvice: Kiểm tra lựa chọn có thuốc cần dược sĩ tư vấn.
  bool get needsAdvice =>
      backendAdvice ||
      items.any((i) => selected.contains(i.id) && i.needsAdvice);

  /// canSubmit: Kiểm tra dữ liệu, phiên và trạng thái tác vụ đủ điều kiện gửi.
  bool get canSubmit =>
      !loading && !busy && !uncertain && selected.isNotEmpty && !needsAdvice;

  /// selection: Tạo dữ liệu các dòng thuốc được chọn để mua lại.
  ReorderSelection get selection =>
      ReorderSelection(orderId, selected.toList()..sort());

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() async {
    if (loading || busy || uncertain) return;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.reorderOptions(orderId);
      if (_disposed) return;
      items = result;
      selected.clear();
      selected.addAll(items.where((i) => !i.needsAdvice).map((i) => i.id));
    } on ApiException catch (failure) {
      if (!_disposed) error = orderFailure(failure);
    } finally {
      if (!_disposed) {
        loading = false;
        _emit();
      }
    }
  }

  /// toggle: Đổi trạng thái chọn của một dòng thuốc.
  void toggle(String id) {
    if (busy || loading || uncertain) return;
    if (!items.any((item) => item.id == id && item.canSelectForReorder)) return;
    if (!selected.add(id)) selected.remove(id);
    backendAdvice = false;
    error = null;
    _emit();
  }

  /// submit: Kiểm tra điều kiện rồi gửi thao tác người dùng xác nhận.
  Future<ReorderSelection?> submit({required bool immediate}) async {
    if (!canSubmit) return null;
    busy = true;
    error = null;
    _emit();
    final value = selection;
    try {
      if (immediate) {
        await api.quote(const [], false, reorder: value);
      } else {
        await api.reorderToCart(value);
      }
      return _disposed ? null : value;
    } on ApiException catch (failure) {
      if (_disposed) return null;
      backendAdvice = failure.code == 'CONSULTATION_REQUIRED';
      uncertain =
          !immediate &&
          (failure.status == null || (failure.status ?? 0) >= 500);
      error = uncertain
          ? 'Chưa xác định được kết quả thêm giỏ. Vui lòng kiểm tra giỏ trước khi thêm lại.'
          : orderFailure(failure);
      return null;
    } finally {
      if (!_disposed) {
        busy = false;
        _emit();
      }
    }
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// orderFailure: Chuyển lỗi thao tác đơn hàng thành thông báo tiếng Việt.
String orderFailure(ApiException failure) => switch (failure.code) {
  'ORDER_NOT_FOUND' => 'Không tìm thấy đơn thuộc tài khoản của bạn.',
  'ORDER_NOT_CANCELLABLE' =>
    'Trạng thái đơn đã thay đổi. Vui lòng tải lại đơn hàng.',
  'ORDER_REFUND_REVIEW_REQUIRED' =>
    'Vui lòng liên hệ nhà thuốc để đối soát và hỗ trợ hủy đơn.',
  'ORDER_NOT_REORDERABLE' =>
    'Chỉ mua lại các đơn đã giao, đã hủy hoặc đổi trả.',
  'CONSULTATION_REQUIRED' => 'Sản phẩm này cần dược sĩ tư vấn trước khi mua.',
  'OUT_OF_STOCK' || 'PRODUCT_DISCONTINUED' => outOfStockMessage,
  'UNIT_NOT_FOUND' ||
  'UNIT_UNAVAILABLE' => 'Đơn vị bán này không còn khả dụng.',
  _ => failure.message,
};
