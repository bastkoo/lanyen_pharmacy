import 'package:flutter/foundation.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/checkout.dart';

// Phân trang theo bộ lọc của Backend; badge luôn là tổng đơn 0–1 của tài khoản.
class CustomerOrdersController extends ChangeNotifier {
  CustomerOrdersController(this.api);
  final CheckoutApi api;
  List<PlacedOrder> items = [];
  String status = 'all';
  String? error;
  int processing = 0, page = 1, _version = 0;
  bool loading = false, more = true, _disposed = false;
  final Set<String> cancelling = {}, uncertain = {};
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> filter(String value) async {
    if (status == value) return;
    status = value;
    items = [];
    await load(reset: true);
  }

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

  void _replace(PlacedOrder value) {
    items = items.map((i) => i.id == value.id ? value : i).toList();
    _emit();
  }

  @override
  void dispose() {
    _disposed = true;
    _version++;
    super.dispose();
  }
}

// Mua lại chỉ nhận mã dòng đơn cũ; Backend kiểm tra lại giá, tồn kho và quyền mua.
class CustomerReorderController extends ChangeNotifier {
  CustomerReorderController(this.api, this.orderId);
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
  bool get needsAdvice =>
      backendAdvice ||
      items.any((i) => selected.contains(i.id) && i.needsAdvice);
  bool get canSubmit =>
      !loading && !busy && !uncertain && selected.isNotEmpty && !needsAdvice;
  ReorderSelection get selection =>
      ReorderSelection(orderId, selected.toList()..sort());
  void _emit() {
    if (!_disposed) notifyListeners();
  }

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

  void toggle(String id) {
    if (busy || loading || uncertain) return;
    if (!selected.add(id)) selected.remove(id);
    backendAdvice = false;
    error = null;
    _emit();
  }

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
      backendAdvice = const [
        'CONSULTATION_REQUIRED',
        'OUT_OF_STOCK',
        'UNIT_NOT_FOUND',
        'UNIT_UNAVAILABLE',
      ].contains(failure.code);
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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

String orderFailure(ApiException failure) => switch (failure.code) {
  'ORDER_NOT_FOUND' => 'Không tìm thấy đơn thuộc tài khoản của bạn.',
  'ORDER_NOT_CANCELLABLE' =>
    'Trạng thái đơn đã thay đổi. Vui lòng tải lại đơn hàng.',
  'ORDER_REFUND_REVIEW_REQUIRED' =>
    'Vui lòng liên hệ nhà thuốc để đối soát và hỗ trợ hủy đơn.',
  'ORDER_NOT_REORDERABLE' =>
    'Chỉ mua lại các đơn đã giao, đã hủy hoặc đổi trả.',
  'CONSULTATION_REQUIRED' ||
  'OUT_OF_STOCK' ||
  'UNIT_NOT_FOUND' ||
  'UNIT_UNAVAILABLE' => 'Đơn hàng cần dược sĩ tư vấn vì có sản phẩm hết hàng hoặc chỉ bán khi có chỉ định.',
  _ => failure.message,
};
