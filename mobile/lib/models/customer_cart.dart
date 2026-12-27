// customer_cart.dart — Model dòng giỏ và tổng giá trị thuốc theo phản hồi Backend.
import 'catalog.dart';

/// Model CartLine dùng cho model dòng giỏ và tổng giá trị thuốc theo phản hồi Backend.
class CartLine {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CartLine theo cấu trúc model.
  CartLine.fromJson(Map<String, dynamic> data)
    : productId = catalogId(data['MaThuoc']),
      unitId = catalogId(data['MaDonGia']),
      quantity = catalogId(data['SoLuong']),
      name = catalogText(data['TenThuoc']),
      unit = data['DonViTinh'] is String ? data['DonViTinh'] as String : '',
      available = data['ConHang'] == true && data['NgungSuDung'] != true,
      promotionalQuantity = data['SoLuongKhuyenMai'] is int
          ? data['SoLuongKhuyenMai'] as int
          : 0,
      consultation = data['PhanLoai'] == true,
      image = data['HinhAnh'] is String ? data['HinhAnh'] as String : '',
      packaging = data['QuyCachDongGoi'] is String
          ? data['QuyCachDongGoi'] as String
          : '',
      price = cartMoney(data['GiaBan']),
      original = cartMoney(data['GiaGoc'] ?? data['GiaBan']),
      total = cartMoney(data['ThanhTien']),
      promotion = data['KhuyenMai'] is Map
          ? Map<String, dynamic>.from(data['KhuyenMai'] as Map)
          : null,
      units = data['DonViGia'] is List
          ? List<Map<String, dynamic>>.from(
              (data['DonViGia'] as List).map(
                (i) => Map<String, dynamic>.from(i as Map),
              ),
            )
          : const [];
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int productId, unitId, quantity;
  final int promotionalQuantity;
  final String name, unit;
  final bool available;
  bool get canSelect => available && price != null && total != null;
  final bool consultation;
  final String image, packaging;
  final BigInt? price, original, total;
  final Map<String, dynamic>? promotion;
  final List<Map<String, dynamic>> units;

  /// discounted: Kiểm tra đơn vị hoặc dòng thuốc có mức giá ưu đãi.
  bool get discounted =>
      promotion != null &&
      original != null &&
      total != null &&
      total! < original! * BigInt.from(quantity);

  /// promotionName: Lấy tên chương trình áp dụng cho dòng thuốc.
  String get promotionName => promotion?['TenChuongTrinh'] is String
      ? promotion!['TenChuongTrinh'] as String
      : '';

  /// discountPercent: Tính tỷ lệ giảm để hiển thị từ dữ liệu giá đã có.
  String? get discountPercent => catalogPromotionPercent(promotion);

  /// toEntry: Chuyển dòng giỏ sang dữ liệu thuốc, đơn vị bán và số lượng gửi API.
  Map<String, dynamic> toEntry() => {
    'MaThuoc': productId,
    'MaDonGia': unitId,
    'SoLuong': quantity,
  };
}

/// cartMoney: Đọc số tiền của giỏ dưới dạng số nguyên chính xác.
BigInt? cartMoney(dynamic value) {
  if (value == null) return null;
  if (value is int && (value < 0 || value > 9007199254740991)) {
    throw const FormatException();
  }
  final text = value.toString();
  if (!RegExp(r'^\d+(\.0+)?$').hasMatch(text)) throw const FormatException();
  return BigInt.parse(text.split('.').first);
}

/// Model CustomerCart dùng cho model dòng giỏ và tổng giá trị thuốc theo phản hồi Backend.
class CustomerCart {
  /// Khởi tạo CustomerCart với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerCart(this.items, {this.total, this.estimatedPoints});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<CartLine> items;
  final BigInt? total, estimatedPoints;

  /// originalTotal: Tính tổng giá gốc của các dòng giỏ.
  BigInt get originalTotal => items.fold(
    BigInt.zero,
    (sum, item) =>
        sum + (item.original ?? BigInt.zero) * BigInt.from(item.quantity),
  );

  /// savings: Tính chênh lệch giữa tổng giá gốc và tổng tiền sau ưu đãi.
  BigInt get savings {
    final value = originalTotal - (total ?? originalTotal);
    return value.isNegative ? BigInt.zero : value;
  }

  // Một thuốc có nhiều đơn vị tính vẫn chỉ đếm một sản phẩm trên huy hiệu.
  /// productCount: Tính số lượng thuốc trong giỏ theo dữ liệu hiện tại.
  int get productCount => items.map((item) => item.productId).toSet().length;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CustomerCart theo cấu trúc model.
  factory CustomerCart.fromJson(Map<String, dynamic> data) {
    if (data['code'] != 'CART_LISTED' ||
        data['authenticated'] is! bool ||
        data['items'] is! List) {
      throw const FormatException();
    }
    return CustomerCart(
      List.unmodifiable(
        (data['items'] as List).map((item) {
          if (item is! Map<String, dynamic>) throw const FormatException();
          return CartLine.fromJson(item);
        }),
      ),
      total: cartMoney(data['total']),
      estimatedPoints: cartMoney(data['estimated_points']),
    );
  }
}
