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
  int page = 0, pages = 0, _version = 0, _homeVersion = 0;
  bool loading = false, homeLoading = false, _disposed = false;
  String? error, homeError;
  bool get active =>
      !_disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;
  bool get hasMore => page < pages;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _sessionChanged() {
    if (active) return;
    _version++;
    _homeVersion++;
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
      final data = await api.orders(status: status, page: requested);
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
  @override
  void dispose() {
    _disposed = true;
    _version++;
    _homeVersion++;
    auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
