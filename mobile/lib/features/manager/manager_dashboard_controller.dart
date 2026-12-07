import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/manager_dashboard.dart';
import '../auth/auth_controller.dart';

class ManagerDashboardController extends ChangeNotifier {
  ManagerDashboardController(this.auth)
    : api = ManagerApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(sessionChanged);
  }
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
  bool get active =>
      !disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.manager;
  void emit() {
    if (!disposed) notifyListeners();
  }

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

  Future<void> load() =>
      Future.wait([loadRevenue(days), loadStock(false), loadStock(true)]);
  Future<void> loadRevenue(int value) async {
    if (!active) return;
    final current = ++version;
    days = value;
    revenue = null;
    revenueError = null;
    revenueLoading = true;
    summary = null;
    summaryError = null;
    summaryLoading = true;
    emit();
    final stats = loadSummary(value, current);
    try {
      final data = await api.revenue(value);
      if (active && version == current) revenue = data;
    } on ApiException catch (e) {
      if (active && version == current) {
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

  Future<void> loadSummary(int days, int current) async {
    try {
      final data = await api.summary(days);
      if (active && version == current) summary = data;
    } on ApiException catch (e) {
      if (active && version == current) {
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

  @override
  void dispose() {
    disposed = true;
    version++;
    auth.removeListener(sessionChanged);
    super.dispose();
  }
}
