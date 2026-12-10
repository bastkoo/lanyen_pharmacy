// employee_orders_controller.dart — Danh sách đơn nhân viên, lọc, tìm kiếm và chuyển trạng thái.
import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/employee_order.dart';
import '../auth/auth_controller.dart';

/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho danh sách đơn nhân viên, lọc, tìm kiếm và chuyển trạng thái.
class EmployeeOrdersController extends ChangeNotifier {
  /// Khởi tạo EmployeeOrdersController với các dữ liệu và phụ thuộc được truyền vào.
  EmployeeOrdersController(this.auth)
    : api = EmployeeOrdersApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(_sessionChanged);
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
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

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      !_disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;

  /// hasMore: Kiểm tra còn trang dữ liệu tiếp theo có thể tải.
  bool get hasMore => page < pages;

  /// acceptVerifiedRead: Áp dữ liệu đơn đã được đọc lại, dùng để đồng bộ sau thao tác.
  void acceptVerifiedRead(EmployeeOrderPreview order) {
    if (active && uncertain.remove(order.id)) _emit();
  }

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// _sessionChanged: Dọn dữ liệu hoặc vô hiệu tác vụ cũ khi phiên hay tài khoản thay đổi.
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

  /// handleAccessFailure: Xử lý lỗi xác thực, vai trò và trạng thái truy cập của nhân viên.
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

  /// loadHome: Tải các số liệu tổng quan cho màn hình nhân viên.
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

  /// filter: Đổi bộ lọc trạng thái và tải lại danh sách đơn.
  Future<void> filter(String value) async {
    if (value == status) return;
    status = value;
    await load(reset: true);
  }

  /// searchFor: Áp từ khóa và tải lại danh sách theo tìm kiếm mới.
  Future<void> searchFor(String value) async {
    search = value.trim();
    await load(reset: true);
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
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

  /// retry: Thử lại thao tác tải sau lỗi theo trạng thái hiện tại.
  Future<void> retry() => load(reset: orders == null);

  /// updateOrder: Gửi chuyển trạng thái và đồng bộ dữ liệu đơn sau xác nhận.
  Future<void> updateOrder(EmployeeOrderPreview order) async {
    if (order.nextStatus == null) return;
    await _mutate(order, cancel: false, target: order.nextStatus!);
  }

  /// cancelOrder: Yêu cầu hủy đơn và cập nhật lại trạng thái liên quan.
  Future<void> cancelOrder(EmployeeOrderPreview order) =>
      _mutate(order, cancel: true, target: 4);

  /// _refreshAfterMutation: Đọc lại dữ liệu sau khi đơn đã được thay đổi trên Backend.
  Future<void> _refreshAfterMutation() async {
    _homeVersion++;
    homeLoading = false;
    await Future.wait([load(reset: true), loadHome()]);
  }

  /// _mutate: Thực hiện thay đổi đơn, chặn gửi trùng và quản lý lỗi.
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

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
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
