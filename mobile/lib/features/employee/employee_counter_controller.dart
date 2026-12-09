import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/counter_sale.dart';
import '../../models/catalog.dart';
import '../../models/employee_order.dart';
import '../auth/auth_controller.dart';

class EmployeeCounterController extends ChangeNotifier {
  EmployeeCounterController(this.auth)
    : api = EmployeeOrdersApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(sessionChanged);
  }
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
  bool verifyRequired = false;
  int step = 0, method = 0, page = 0, total = 0, epoch = 0;
  final List<int> stepHistory = [];
  String search = '', name = '';
  String? error;
  Uri? payment;
  Map<String, dynamic>? submitted;
  bool get active =>
      !disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;
  bool get editable => !busy && submitted == null && order == null;
  void emit() {
    if (!disposed) notifyListeners();
  }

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
    payment = null;
    busy = false;
    emit();
  }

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

  Future<void> lookup(String phone) => run(() async {
    final value = await api.counterCustomer(phone.trim());
    if (!active) return;
    customer = value;
    name = value.name;
    quote = null;
  });
  void changeCustomer() {
    if (!editable) return;
    customer = null;
    quote = null;
    redeem = false;
    step = 0;
    stepHistory.clear();
    emit();
  }

  void go(int value) {
    if (!editable) return;
    if (value == step) return;
    stepHistory.add(step);
    step = value;
    quote = null;
    emit();
  }

  void back() {
    if (!editable || stepHistory.isEmpty) return;
    step = stepHistory.removeLast();
    emit();
  }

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

  Map<String, dynamic> get payload => {
    'SDT': customer!.phone,
    'DoiDiem': redeem,
    'items': cart.map((v) => v.toJson()).toList(),
  };
  Future<void> pricing() => run(() async {
    quote = null;
    final value = await api.counterQuote(payload);
    if (active) quote = value;
  });
  void usePoints(bool value) {
    if (!editable) return;
    redeem = value;
    quote = null;
    emit();
  }

  void paymentMethod(int value) {
    if (!editable) return;
    method = value;
    emit();
  }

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
      payment = null;
    }
  });
  Future<void> readOrder() => run(() async {
    final result = await api.counterRead(order!.id!);
    if (active) {
      order = result;
      payment = null;
      verifyRequired = false;
    }
  });
  Future<void> cancel() => run(() async {
    if (order?.canCancel != true || verifyRequired) return;
    // Chỉ mở thao tác khác sau khi đọc lại kết quả hủy từ máy chủ.
    verifyRequired = true;
    payment = null;
    await api.cancel(order!);
    final result = await api.counterRead(order!.id!);
    if (active) {
      order = result;
      verifyRequired = false;
    }
  });
  Future<void> preparePayment() => run(() async {
    if (verifyRequired) return;
    final result = await api.counterPayment(order!.id!);
    if (active) payment = result;
  });
  Future<void> complete() => run(() async {
    if (verifyRequired) return;
    final result = await api.counterComplete(order!.id!);
    if (active) {
      order = result;
      payment = null;
    }
  });
  Future<void> loadPending() => run(() async {
    final result = await api.counterPending();
    if (active) pending = result;
  });
  Future<void> resume(EmployeeOrderPreview value) => run(() async {
    final result = await api.counterRead(value.id!);
    if (active) {
      order = result;
      payment = null;
    }
  });
  void reset() {
    if (busy || (submitted != null && order == null)) return;
    customer = null;
    order = null;
    submitted = null;
    payment = null;
    quote = null;
    cart.clear();
    step = 0;
    stepHistory.clear();
    redeem = false;
    error = null;
    verifyRequired = false;
    emit();
  }

  @override
  void dispose() {
    disposed = true;
    epoch++;
    auth.removeListener(sessionChanged);
    super.dispose();
  }
}
