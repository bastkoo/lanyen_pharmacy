// customer_cart_controller.dart — Trạng thái chọn thuốc, cập nhật giỏ và điều kiện thanh toán.
import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../models/customer_cart.dart';
import 'customer_home_controller.dart';

// State của trang giỏ: chọn dòng và báo giá theo lựa chọn, không tin giá lưu trên máy.
/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho trạng thái chọn thuốc, cập nhật giỏ và điều kiện thanh toán.
class CustomerCartController extends ChangeNotifier {
  /// Khởi tạo CustomerCartController với các dữ liệu và phụ thuộc được truyền vào.
  CustomerCartController(this.home) {
    home.addListener(_changed);
    _changed();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final Set<int> selected = {};
  CustomerCart? displayed, summary;
  CustomerCart? _previous;
  String? error;
  bool loading = false, _disposed = false;
  int _version = 0;

  /// busy: Kiểm tra giỏ đang tải hoặc đang có thay đổi chưa hoàn tất.
  bool get busy =>
      home.adding || home.cartLoading || home.cartError != null || loading;

  /// allSelected: Kiểm tra tất cả dòng thuốc có được chọn hay không.
  bool get allSelected =>
      (home.cart?.items.isNotEmpty ?? false) &&
      selected.length == home.cart!.items.length;

  /// canBuy: Kiểm tra lựa chọn giỏ có đủ điều kiện chuyển sang thanh toán.
  bool get canBuy =>
      home.cartError == null &&
      !busy &&
      !loading &&
      error == null &&
      selected.isNotEmpty &&
      summary?.total != null &&
      summary!.items.isNotEmpty &&
      summary!.items.length == selected.length &&
      summary!.items.every((i) => i.available && i.total != null);

  /// lines: Lấy các dòng thuốc phù hợp với lựa chọn hiện tại.
  List<CartLine> get lines => displayed?.items ?? home.cart?.items ?? const [];

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// _changed: Đồng bộ dữ liệu hoặc trạng thái sau thay đổi của nguồn đang lắng nghe.
  void _changed() {
    if (!identical(_previous, home.cart)) {
      final old = _previous?.items.map((i) => i.unitId).toSet() ?? <int>{};
      _previous = home.cart;
      final current = home.cart?.items.map((i) => i.unitId).toSet() ?? <int>{};
      selected.removeWhere((id) => !current.contains(id));
      selected.addAll(current.difference(old));
      refresh();
    }
    _emit();
  }

  /// toggle: Đổi trạng thái chọn của một dòng thuốc.
  void toggle(int id) {
    if (busy) return;
    if (!selected.add(id)) selected.remove(id);
    refresh();
  }

  /// selectAll: Chọn hoặc bỏ chọn tất cả dòng thuốc trong giỏ.
  void selectAll() {
    if (busy) return;
    if (allSelected) {
      selected.clear();
    } else {
      selected.addAll(home.cart?.items.map((i) => i.unitId) ?? const <int>[]);
    }
    refresh();
  }

  /// refresh: Làm mới dữ liệu hiện tại và đồng bộ giao diện sau khi hoàn tất.
  Future<void> refresh() async {
    if (_disposed) return;
    final version = ++_version;
    loading = true;
    error = null;
    summary = null;
    _emit();
    final items = home.cart?.items ?? const <CartLine>[];
    if (items.isEmpty) {
      displayed = const CustomerCart([]);
      summary = CustomerCart(
        const [],
        total: BigInt.zero,
        estimatedPoints: BigInt.zero,
      );
      loading = false;
      _emit();
      return;
    }
    try {
      final api = home.cartApi;
      if (api == null) throw const ApiException(ApiFailure.configuration);
      final full = await api.quote(items, authorized: home.customerId != null);
      if (_disposed || version != _version) return;
      displayed = full;
      final chosen = items.where((i) => selected.contains(i.unitId)).toList();
      final value = chosen.isEmpty
          ? CustomerCart(
              const [],
              total: BigInt.zero,
              estimatedPoints: BigInt.zero,
            )
          : chosen.length == items.length
          ? full
          : await api.quote(chosen, authorized: home.customerId != null);
      if (version == _version && !_disposed) {
        summary = value;
        final chosenPrices = {
          for (final item in value.items) item.unitId: item,
        };
        displayed = CustomerCart(
          full.items.map((item) => chosenPrices[item.unitId] ?? item).toList(),
        );
      }
    } on ApiException catch (failure) {
      if (version == _version) {
        error = 'Chưa tính được giá hiện tại. ${failure.message}';
      }
    } finally {
      if (version == _version) {
        loading = false;
        _emit();
      }
    }
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _version++;
    home.removeListener(_changed);
    super.dispose();
  }
}
