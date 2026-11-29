import 'customer_cart.dart';
import 'session_user.dart';

class AccountSummary {
  AccountSummary.fromJson(Map<String, dynamic> data)
    : user = SessionUser.fromJson(_record(data['user'])),
      balance = cartMoney(data['balance']) ?? (throw const FormatException()) {
    if (data['code'] != 'ACCOUNT_READ') throw const FormatException();
  }
  final SessionUser user;
  final BigInt balance;
}

Map<String, dynamic> _record(dynamic value) =>
    value is Map<String, dynamic> ? value : (throw const FormatException());
