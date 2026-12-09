import 'catalog.dart';
import 'customer_cart.dart';

class CounterCustomer {
  CounterCustomer.fromJson(Map<String, dynamic> data)
    : phone = data['SDT'] as String,
      name = data['HoTen'] as String,
      exists = data['exists'] as bool,
      avatar = data['AnhDaiDien'] as String?,
      points = cartMoney(data['SoXu']) ?? (throw const FormatException());
  final String? avatar;
  final String phone, name;
  final bool exists;
  final BigInt points;
}

class CounterSelection {
  CounterSelection(this.product, this.unit, {this.quantity = 1});
  final CatalogProduct product;
  final CatalogPrice unit;
  int quantity;
  Map<String, dynamic> toJson() => {
    'MaThuoc': product.id,
    'MaDonGia': unit.id,
    'SoLuong': quantity,
  };
}

class CounterQuote {
  CounterQuote.fromJson(Map<String, dynamic> data)
    : total =
          cartMoney(data['TongThanhToan']) ?? (throw const FormatException()),
      original = cartMoney(data['TongTien']) ?? (throw const FormatException()),
      balance = cartMoney(data['SoXu']) ?? (throw const FormatException()),
      earned = cartMoney(data['XuSeCong']) ?? (throw const FormatException()),
      used = cartMoney(data['XuSuDung']) ?? (throw const FormatException()),
      lines = List.unmodifiable(
        (data['items'] as List).map(
          (v) => CartLine.fromJson(v as Map<String, dynamic>),
        ),
      );
  final BigInt total, original, balance, earned, used;
  final List<CartLine> lines;
}

class CounterCatalog {
  CounterCatalog.fromJson(Map<String, dynamic> data)
    : items = List.unmodifiable(
        (data['items'] as List).map(
          (v) => CatalogProduct.fromJson(v as Map<String, dynamic>),
        ),
      ),
      page = data['page'] as int,
      total = data['total'] as int;
  final List<CatalogProduct> items;
  final int page, total;
}
