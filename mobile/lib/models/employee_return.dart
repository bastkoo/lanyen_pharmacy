import 'checkout.dart';
import 'customer_cart.dart';
import 'employee_order.dart';

// Số tiền và số lượng đều lấy từ snapshot được Backend kiểm tra.
class EmployeeReturnLine {
  EmployeeReturnLine.fromJson(
    Map<String, dynamic> data, {
    required bool canReturn,
  }) : product = OrderLine.fromJson(data),
       returned = _count(data['DaTra']),
       remaining = _count(data['ConLai']),
       paid = data['TienSauGiam'] == null
           ? null
           : cartMoney(data['TienSauGiam']) {
    if (product.quantity <= 0 ||
        returned + remaining > product.quantity ||
        (canReturn &&
            (paid == null || returned + remaining != product.quantity))) {
      throw const FormatException();
    }
  }
  final OrderLine product;
  final int returned, remaining;
  final BigInt? paid;
  BigInt refund(int quantity) {
    if (paid == null || quantity < 1 || quantity > remaining) {
      throw const FormatException();
    }
    final bought = BigInt.from(product.quantity);
    return paid! * BigInt.from(returned + quantity) ~/ bought -
        paid! * BigInt.from(returned) ~/ bought;
  }
}

int _count(dynamic value) {
  if (value is! int || value < 0 || value > 2147483647) {
    throw const FormatException();
  }
  return value;
}

class EmployeeReturnReceipt {
  EmployeeReturnReceipt.fromJson(Map<String, dynamic> data)
    : requestId = data['request_id'] is String ? data['request_id'] : '',
      lineId = data['MaChiTiet'] is String ? data['MaChiTiet'] : '',
      quantity = _count(data['SoLuong']),
      previous = _count(data['DaTra']),
      amount = cartMoney(data['amount']) ?? (throw const FormatException()),
      at = data['at'] is String ? DateTime.tryParse(data['at']) : null {
    if (!RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(requestId) ||
        !RegExp(r'^[1-9]\d{0,18}$').hasMatch(lineId) ||
        quantity == 0 ||
        at == null) {
      throw const FormatException();
    }
  }
  final String requestId, lineId;
  final int quantity, previous;
  final BigInt amount;
  final DateTime? at;
}

class EmployeeReturnDetail {
  EmployeeReturnDetail.fromJson(Map<String, dynamic> data)
    : order = EmployeeOrderPreview.fromJson(data, detail: true),
      canReturn = data['CanReturn'] == true {
    if (data['CanReturn'] is! bool ||
        ![3, 5].contains(order.status) ||
        data['history'] is! List) {
      throw const FormatException();
    }
    lines = List.unmodifiable(
      (data['items'] as List).map(
        (item) => EmployeeReturnLine.fromJson(
          item as Map<String, dynamic>,
          canReturn: canReturn,
        ),
      ),
    );
    history = List.unmodifiable(
      (data['history'] as List).map(
        (item) => EmployeeReturnReceipt.fromJson(item as Map<String, dynamic>),
      ),
    );
  }
  final EmployeeOrderPreview order;
  final bool canReturn;
  late final List<EmployeeReturnLine> lines;
  late final List<EmployeeReturnReceipt> history;
}
