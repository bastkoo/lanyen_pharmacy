import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/employee_order.dart';
import '../auth/auth_controller.dart';

class EmployeeOrdersController extends ChangeNotifier {
  EmployeeOrdersController(this.auth)
    : api = EmployeeOrdersApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(_sessionChanged);
  }
  final AuthController auth;
  final EmployeeOrdersApi api;
  final int owner;
  List<EmployeeOrderPreview>? orders, homeOrders;
  int? pendingCount, total;
  String status = 'processing';
  String search = '';
  String? mutatingId, actionMessage, actionOrderId;
  final Set<String> uncertain = {};
  int _actionVersion = 0;
  int page = 0, pages = 0, _version = 0, _homeVersion = 0;
  bool loading = false, homeLoading = false, _disposed = false;
  String? error, homeError;
  bool get active =>
      !_disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;
  bool get hasMore => page < pages;
  void acceptVerifiedRead(EmployeeOrderPreview order) {
    if (active && uncertain.remove(order.id)) _emit();
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _sessionChanged() {
    if (active) return;
    _version++;
    _homeVersion++;
    _actionVersion++;
    mutatingId = null;
    uncertain.clear();
    actionMessage = null;
    actionOrderId = null;
    orders = null;
    homeOrders = null;
    pendingCount = null;
    total = null;
    loading = false;
    homeLoading = false;
    _emit();
  }

  void handleAccessFailure(ApiException failure) {
    if (failure.status == 401 || failure.status == 403) {
      _version++;
      _homeVersion++;
      orders = null;
      homeOrders = null;
      pendingCount = null;
      total = null;
      loading = false;
      homeLoading = false;
      error = failure.message;
      homeError = failure.message;
      _emit();
    }
  }

  Future<void> loadHome() async {
    if (!active || homeLoading) return;
    final version = ++_homeVersion;
    homeLoading = true;
    homeError = null;
    _emit();
    try {
      final data = await api.home();
      if (!active || version != _homeVersion) return;
      homeOrders = data.orders;
      pendingCount = data.count;
    } on ApiException catch (failure) {
      if (!active || version != _homeVersion) return;
      handleAccessFailure(failure);
      homeError = failure.message;
    } finally {
      if (!_disposed && version == _homeVersion) {
        homeLoading = false;
        _emit();
      }
    }
  }

  Future<void> filter(String value) async {
    if (value == status) return;
    status = value;
    await load(reset: true);
  }

  Future<void> searchFor(String value) async {
    search = value.trim();
    await load(reset: true);
  }

  Future<void> load({bool reset = false}) async {
    if (!active || (loading && !reset)) return;
    final version = ++_version;
    final requested = reset ? 1 : page + 1;
    if (reset) {
      orders = null;
      total = null;
      page = 0;
      pages = 0;
    }
    loading = true;
    error = null;
    _emit();
    try {
      final data = await api.orders(
        status: status,
        page: requested,
        search: search,
      );
      if (!active || version != _version) return;
      final combined = {
        ...{
          for (final order in orders ?? <EmployeeOrderPreview>[])
            order.id!: order,
        },
        for (final order in data.items) order.id!: order,
      };
      orders = combined.values.toList();
      total = data.total;
      pages = data.pages;
      page = requested;
      uncertain.removeAll(data.items.map((order) => order.id!));
    } on ApiException catch (failure) {
      if (!active || version != _version) return;
      handleAccessFailure(failure);
      error = failure.message;
    } finally {
      if (!_disposed && version == _version) {
        loading = false;
        _emit();
      }
    }
  }

  Future<void> retry() => load(reset: orders == null);

  Future<void> updateOrder(EmployeeOrderPreview order) async {
    if (order.nextStatus == null) return;
    await _mutate(order, cancel: false, target: order.nextStatus!);
  }

  Future<void> cancelOrder(EmployeeOrderPreview order) =>
      _mutate(order, cancel: true, target: 4);
  Future<void> _refreshAfterMutation() async {
    _homeVersion++;
    homeLoading = false;
    await Future.wait([load(reset: true), loadHome()]);
  }

  Future<void> _mutate(
    EmployeeOrderPreview order, {
    required bool cancel,
    required int target,
  }) async {
    final id = order.id;
    if (!active || id == null || mutatingId != null || uncertain.contains(id)) {
      return;
    }
    final version = ++_actionVersion;
    _version++;
    _homeVersion++;
    loading = false;
    homeLoading = false;
    mutatingId = id;
    actionOrderId = id;
    actionMessage = null;
    _emit();
    try {
      if (cancel) {
        await api.cancel(order);
      } else {
        await api.update(order, target);
      }
      if (!active || version != _actionVersion) return;
      actionMessage = cancel ? 'Đã hủy đơn $id.' : 'Đã cập nhật đơn $id.';
      await _refreshAfterMutation();
      if (active && version == _actionVersion && error != null) {
        actionMessage = 'Thao tác đã thành công, nhưng chưa tải lại được danh sách. Vui lòng làm mới.';
      }
    } on ApiException catch (failure) {
      if (!active || version != _actionVersion) return;
      if (failure.status == 401 || failure.status == 403) {
        handleAccessFailure(failure);
        actionMessage = failure.message;
      } else {
        var confirmed = false;
        try {
          final actual = await api.detail(id);
          if (!active || version != _actionVersion) return;
          confirmed =
              actual.status == target &&
              (target != 3 || actual.paymentStatus == 1);
        } on ApiException {
          /* Chỉ đối chiếu bằng GET, tuyệt đối không phát lại lệnh ghi. */
        }
        if (!active || version != _actionVersion) return;
        if (confirmed) {
          actionMessage = 'Đã xác minh trạng thái hiện tại của đơn $id.';
          await _refreshAfterMutation();
        } else {
          if (failure.status == null || failure.status! >= 500) {
            uncertain.add(id);
          }
          actionMessage = uncertain.contains(id)
              ? 'Chưa xác định được kết quả. Hãy tải lại danh sách trước khi thử tiếp.'
              : switch (failure.code) {
                  'ORDER_REFUND_REVIEW_REQUIRED' => 'Dữ liệu hoàn trả của đơn cần được đối soát, chưa thể tự động hủy.',
                  'ORDER_STATE_CHANGED' => 'Đơn đã được người khác cập nhật. Vui lòng tải lại danh sách.',
                  'ORDER_EXPIRED' =>
                    'Đơn đã quá hạn thanh toán. Vui lòng tải lại để kiểm tra.',
                  'ORDER_NOT_CANCELLABLE' =>
                    'Trạng thái hiện tại không cho phép hủy đơn.',
                  'INVALID_TRANSITION' => 'Trạng thái hoặc hình thức nhận hàng không cho phép thao tác này.',
                  _ => failure.message,
                };
        }
      }
    } finally {
      if (!_disposed && version == _actionVersion) {
        mutatingId = null;
        _emit();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _version++;
    _homeVersion++;
    _actionVersion++;
    auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
