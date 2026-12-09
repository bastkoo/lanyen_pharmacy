import 'catalog.dart';
import 'customer_cart.dart';

class DeliveryAddress {
  DeliveryAddress.fromJson(Map<String, dynamic> data)
    : id = '${data['MaDiaChi']}',
      city = catalogText(data['TinhThanh']),
      ward = catalogText(data['PhuongXa']),
      street = catalogText(data['DiaChiCuThe']),
      primary = data['DiaChiGiao'] == true {
    if (!RegExp(r'^[1-9]\d{0,18}$').hasMatch(id)) throw const FormatException();
  }
  final String id, city, ward, street;
  final bool primary;
  String get full => '$street, $ward, $city';
}

class CheckoutQuote {
  CheckoutQuote.fromJson(Map<String, dynamic> data)
    : original = _money(data['original']),
      subtotal = _money(data['subtotal']),
      total = _money(data['total']),
      productDiscount = _money(data['product_discount']),
      pointsDiscount = _money(data['points_discount']),
      redeemed = _money(data['redeemed']),
      balance = _money(data['balance']),
      earned = _money(data['estimated_points']),
      lines = _records(data['items'], CartLine.fromJson) {
    if (data['code'] != 'CHECKOUT_QUOTED' ||
        original - productDiscount != subtotal ||
        subtotal - pointsDiscount != total) {
      throw const FormatException();
    }
  }
  final BigInt original,
      subtotal,
      total,
      productDiscount,
      pointsDiscount,
      redeemed,
      balance,
      earned;
  final List<CartLine> lines;
}

class PlacedOrder {
  PlacedOrder.fromJson(Map<String, dynamic> data)
    : _source = Map.unmodifiable(data),
      id = '${data['MaDonHang']}',
      original = _money(data['TongTien']),
      discount = _money(data['TienGiamGia']),
      total = _money(data['TongThanhToan']),
      status = _integer(data['TrangThaiDonHang']),
      paymentStatus = _integer(data['TrangThaiThanhToan']),
      paymentMethod = _integer(data['PhuongThucThanhToan']),
      environment = _environment(data['payment_environment']),
      placedAt = data['NgayDat'] is String
          ? DateTime.tryParse(data['NgayDat'])
          : null,
      receipt = data['HinhThucNhanHang'] as String?,
      note = data['GhiChu'] is String ? data['GhiChu'] as String : '',
      productDiscount = cartMoney(data['product_discount']),
      pointsDiscount = cartMoney(data['points_discount']),
      earnedPoints = cartMoney(data['XuDaCong']),
      estimatedPoints = cartMoney(data['estimated_points']),
      items = data['items'] == null
          ? const <OrderLine>[]
          : _records(data['items'], OrderLine.fromJson) {
    if (!RegExp(r'^[1-9]\d{0,18}$').hasMatch(id) ||
        !{0, 1, 2, 3, 4, 5}.contains(status) ||
        !{0, 1}.contains(paymentMethod) ||
        !{0, 1}.contains(paymentStatus)) {
      throw const FormatException();
    }
  }
  final String id;
  final Map<String, dynamic> _source;
  final DateTime? placedAt;
  final String? receipt;
  final String note;
  final BigInt? productDiscount, pointsDiscount, earnedPoints, estimatedPoints;
  final List<OrderLine> items;
  final BigInt original, discount, total;
  final int status, paymentStatus, paymentMethod;
  final String? environment;
  PlacedOrder updated(PlacedOrder state) =>
      PlacedOrder.fromJson({..._source, ...state._source});
  bool get canReorder => const [3, 4, 5].contains(status);
  bool get canCancel => status == 1 || status == 2;
  bool get pendingPayment =>
      paymentMethod == 1 && paymentStatus == 0 && status == 0;
  String get statusLabel => const [
    'Chờ thanh toán / duyệt',
    'Đang xử lý',
    'Đang giao',
    'Đã giao',
    'Đã hủy',
    'Đổi trả',
  ][status];
}

class OrderLine {
  OrderLine.fromJson(Map<String, dynamic> data)
    : id = '${data['MaChiTiet']}',
      name = catalogText(data['TenThuoc']),
      packaging = data['QuyCachDongGoi'] is String
          ? data['QuyCachDongGoi'] as String
          : '',
      image = data['HinhAnh'] is String ? data['HinhAnh'] as String : '',
      unit = data['DonViTinh'] is String ? data['DonViTinh'] as String : '',
      quantity = catalogId(data['SoLuong']),
      consultation = data['PhanLoai'] == true,
      available = data['ConHang'] == true,
      recordedPrice = cartMoney(data['DonGia']),
      price = data['PhanLoai'] == true
          ? null
          : cartMoney(
              data.containsKey('GiaBan') ? data['GiaBan'] : data['DonGia'],
            ) {
    if (!RegExp(r'^[1-9]\d{0,18}$').hasMatch(id)) throw const FormatException();
  }
  final String id, name, packaging, image, unit;
  final int quantity;
  final bool consultation, available;
  final BigInt? price;
  final BigInt? recordedPrice;
  bool get needsAdvice => consultation || !available || price == null;
  String get title => packaging.isEmpty ? name : '$name ($packaging)';
}

class OrderPage {
  OrderPage.fromJson(Map<String, dynamic> data)
    : items = checkoutOrders(data['items']),
      processing = _integer(data['processing_count']),
      total = _integer(data['total']) {
    if (data['code'] != 'ORDERS_LISTED' || processing < 0 || total < 0) {
      throw const FormatException();
    }
  }
  final List<PlacedOrder> items;
  final int processing, total;
}

class ReorderSelection {
  ReorderSelection(this.orderId, List<String> ids)
    : lineIds = List.unmodifiable(ids);
  final String orderId;
  final List<String> lineIds;
}

BigInt _money(dynamic value) =>
    cartMoney(value) ?? (throw const FormatException());
int _integer(dynamic value) =>
    value is int ? value : (throw const FormatException());
String? _environment(dynamic value) =>
    value == null || value == 'sandbox' || value == 'production'
    ? value as String?
    : (throw const FormatException());
List<T> _records<T>(dynamic data, T Function(Map<String, dynamic>) parse) {
  if (data is! List) throw const FormatException();
  return List.unmodifiable(
    data.map((value) {
      if (value is! Map<String, dynamic>) throw const FormatException();
      return parse(value);
    }),
  );
}

List<DeliveryAddress> checkoutAddresses(dynamic values) =>
    _records(values, DeliveryAddress.fromJson);
List<PlacedOrder> checkoutOrders(dynamic values) =>
    _records(values, PlacedOrder.fromJson);
