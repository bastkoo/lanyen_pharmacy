import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/employee_return.dart';
import '../auth/auth_controller.dart';

class EmployeeReturnController extends ChangeNotifier {
  EmployeeReturnController(this.auth, this.id)
    : api = EmployeeOrdersApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(_sessionChanged);
  }
  final AuthController auth;
  final EmployeeOrdersApi api;
  final String id;
  final int owner;
  EmployeeReturnDetail? data;
  bool loading = false, saving = false, blocked = false, _disposed = false;
  String? error, message, _pendingRequest;
  int _version = 0;
  bool get active =>
      !_disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _sessionChanged() {
    if (active) return;
    _version++;
    data = null;
    error = null;
    message = null;
    _pendingRequest = null;
    loading = false;
    saving = false;
    blocked = true;
    _emit();
  }

  Future<void> load() async {
    if (!active || loading || saving) return;
    final version = ++_version;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.returnDetail(id);
      if (!active || version != _version) return;
      data = result;
      blocked = false;
      // Đọc lịch sử để đối soát phản hồi ghi bị mất; tuyệt đối không tự gửi lại.
      if (_pendingRequest != null) {
        final confirmed = result.history.any(
          (r) => r.requestId == _pendingRequest,
        );
        message = confirmed
            ? 'Đã ghi nhận đổi trả. Lịch sử đã được đối soát với máy chủ.'
            : 'Chưa tìm thấy giao dịch trong lịch sử. Kết quả gửi vẫn chưa rõ; hãy chờ và tải lại để đối soát.';
        blocked = !confirmed;
        if (confirmed) _pendingRequest = null;
      }
    } on ApiException catch (failure) {
      if (!active || version != _version) return;
      if ([401, 403, 404, 409].contains(failure.status)) data = null;
      blocked = true;
      error = _explain(failure);
    } finally {
      if (active && version == _version) {
        loading = false;
        _emit();
      }
    }
  }

  Future<void> submit(EmployeeReturnLine line, int quantity) async {
    if (!active ||
        saving ||
        loading ||
        blocked ||
        data?.canReturn != true ||
        !data!.lines.contains(line) ||
        quantity < 1 ||
        quantity > line.remaining) {
      return;
    }
    saving = true;
    final version = ++_version;
    error = null;
    message = null;
    // UUID v4 dùng làm khóa chống ghi trùng của API hiện có.
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final requestId =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    _pendingRequest = requestId;
    _emit();
    try {
      final result = await api.submitReturn(id, line, quantity, requestId);
      if (!active || version != _version) return;
      data = result;
      _pendingRequest = null;
      message =
          'Đã ghi nhận trả $quantity ${line.product.unit} ${line.product.name}.';
    } on ApiException catch (failure) {
      if (!active || version != _version) return;
      blocked = true;
      // Lỗi validation/xung đột xác nhận máy chủ từ chối trước khi ghi.
      if ([400, 401, 403, 404, 409, 413, 415].contains(failure.status)) {
        _pendingRequest = null;
      }
      if ([401, 403, 404].contains(failure.status)) data = null;
      error =
          '${_explain(failure)} Tải lại để kiểm tra kết quả trước khi thao tác tiếp.';
    } finally {
      if (active && version == _version) {
        saving = false;
        _emit();
      }
    }
  }

  String _explain(ApiException failure) => switch (failure.code) {
    'ORDER_REFUND_REVIEW_REQUIRED' =>
      'Đơn hàng cần được kiểm tra dữ liệu hoàn trả.',
    'ORDER_NOT_RETURNABLE' =>
      'Đơn hàng hiện không ở trạng thái cho phép đổi trả.',
    'RETURN_QUANTITY_CHANGED' => 'Số lượng đã thay đổi bởi một thao tác khác.',
    'RETURN_REQUEST_CONFLICT' => 'Yêu cầu trùng mã nhưng khác nội dung.',
    'ORDER_NOT_FOUND' => 'Không tìm thấy đơn hàng.',
    _ => failure.message,
  };
  @override
  void dispose() {
    _disposed = true;
    auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
