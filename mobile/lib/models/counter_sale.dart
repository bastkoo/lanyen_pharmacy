// counter_sale.dart — Model khách hàng, lựa chọn thuốc và báo giá tại quầy.
import 'catalog.dart';
import 'customer_cart.dart';

/// Model CounterCustomer dùng cho model khách hàng, lựa chọn thuốc và báo giá tại quầy.
class CounterCustomer {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CounterCustomer theo cấu trúc model.
  CounterCustomer.fromJson(Map<String, dynamic> data)
    : phone = data['SDT'] as String,
      name = data['HoTen'] as String,
      exists = data['exists'] as bool,
      avatar = data['AnhDaiDien'] as String?,
      points = cartMoney(data['SoXu']) ?? (throw const FormatException());
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String? avatar;
  final String phone, name;
  final bool exists;
  final BigInt points;
}

/// Model CounterSelection dùng cho model khách hàng, lựa chọn thuốc và báo giá tại quầy.
class CounterSelection {
  /// Khởi tạo CounterSelection với các dữ liệu và phụ thuộc được truyền vào.
  CounterSelection(this.product, this.unit, {this.quantity = 1});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  final CatalogPrice unit;
  int quantity;

  /// toJson: Chuyển đối tượng sang JSON theo contract đang dùng.
  Map<String, dynamic> toJson() => {
    'MaThuoc': product.id,
    'MaDonGia': unit.id,
    'SoLuong': quantity,
  };
}

/// Model CounterQuote dùng cho model khách hàng, lựa chọn thuốc và báo giá tại quầy.
class CounterQuote {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CounterQuote theo cấu trúc model.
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
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final BigInt total, original, balance, earned, used;
  final List<CartLine> lines;
}

/// Model CounterCatalog dùng cho model khách hàng, lựa chọn thuốc và báo giá tại quầy.
class CounterCatalog {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CounterCatalog theo cấu trúc model.
  CounterCatalog.fromJson(Map<String, dynamic> data)
    : items = List.unmodifiable(
        (data['items'] as List).map(
          (v) => CatalogProduct.fromJson(v as Map<String, dynamic>),
        ),
      ),
      page = data['page'] as int,
      total = data['total'] as int;
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<CatalogProduct> items;
  final int page, total;
}
