// manager_dashboard_controller.dart — Dữ liệu doanh thu, chỉ số tổng quan và cảnh báo kho cho quản lý.
import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/manager_dashboard.dart';
import '../auth/auth_controller.dart';

/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho dữ liệu doanh thu, chỉ số tổng quan và cảnh báo kho cho quản lý.
class ManagerDashboardController extends ChangeNotifier {
  /// Khởi tạo ManagerDashboardController với các dữ liệu và phụ thuộc được truyền vào.
  ManagerDashboardController(this.auth)
    : api = ManagerApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(sessionChanged);
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final ManagerApi api;
  final int owner;
  ManagerRevenue? revenue;
  ManagerSummary? summary;
  String? summaryError;
  bool summaryLoading = false;
  final Map<bool, ManagerStockPage> stock = {};
  final Map<bool, String> stockError = {};
  final Set<bool> stockLoading = {};
  String? revenueError;
  bool revenueLoading = false, disposed = false;
  int days = 7, version = 0, sessionVersion = 0;

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      !disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.manager;

  /// emit: Thông báo các thay đổi state cho thành phần đang lắng nghe.
  void emit() {
    if (!disposed) notifyListeners();
  }

  /// sessionChanged: Đồng bộ state và dữ liệu riêng tư khi phiên người dùng thay đổi.
  void sessionChanged() {
    if (active) return;
    version++;
    sessionVersion++;
    revenue = null;
    summary = null;
    summaryError = null;
    summaryLoading = false;
    stock.clear();
    stockError.clear();
    stockLoading.clear();
    revenueError = null;
    revenueLoading = false;
    emit();
  }

  /// accessFailure: Xử lý lỗi phiên, vai trò và quyền xem dữ liệu quản lý.
  void accessFailure(ApiException failure) {
    if (![401, 403].contains(failure.status)) return;
    version++;
    sessionVersion++;
    revenue = null;
    summary = null;
    summaryError = failure.message;
    summaryLoading = false;
    stock.clear();
    stockLoading.clear();
    revenueLoading = false;
    revenueError = failure.message;
    stockError[false] = failure.message;
    stockError[true] = failure.message;
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() =>
      Future.wait([loadRevenue(days), loadStock(false), loadStock(true)]);

  /// loadRevenue: Tải doanh thu theo số ngày đang chọn.
  Future<void> loadRevenue(int value) async {
    if (!active) return;
    final current = ++version;
    final rangeChanged = days != value;
    days = value;
    if (rangeChanged) {
      revenue = null;
      summary = null;
    }
    revenueError = null;
    revenueLoading = true;
    summaryError = null;
    summaryLoading = true;
    emit();
    final stats = loadSummary(value, current);
    try {
      final data = await api.revenue(value);
      if (active && version == current) revenue = data;
    } on ApiException catch (e) {
      if (active && version == current) {
        revenue = null;
        revenueError = e.message;
        accessFailure(e);
        emit();
      }
    } finally {
      await stats;
      if (active && version == current) {
        revenueLoading = false;
        emit();
      }
    }
  }

  /// loadSummary: Tải tổng số đơn, khách hàng và thuốc cho dashboard.
  Future<void> loadSummary(int days, int current) async {
    try {
      final data = await api.summary(days);
      if (active && version == current) summary = data;
    } on ApiException catch (e) {
      if (active && version == current) {
        summary = null;
        summaryError = e.message;
        accessFailure(e);
        emit();
      }
    } finally {
      if (active && version == current) {
        summaryLoading = false;
        emit();
      }
    }
  }

  /// loadStock: Tải cảnh báo thuốc tồn thấp hoặc lô sắp hết hạn.
  Future<void> loadStock(bool expiring) async {
    if (!active || stockLoading.contains(expiring)) return;
    final session = sessionVersion;
    stockLoading.add(expiring);
    stockError.remove(expiring);
    emit();
    try {
      final data = await api.stock(expiring: expiring);
      if (active && session == sessionVersion) stock[expiring] = data;
    } on ApiException catch (e) {
      if (active && session == sessionVersion) {
        stockError[expiring] = e.message;
        accessFailure(e);
        emit();
      }
    } finally {
      if (active && session == sessionVersion) {
        stockLoading.remove(expiring);
        emit();
      }
    }
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    disposed = true;
    version++;
    auth.removeListener(sessionChanged);
    super.dispose();
  }
}
