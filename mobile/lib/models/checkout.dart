// checkout.dart — Model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
import 'catalog.dart';
import 'customer_cart.dart';

/// Model DeliveryAddress dùng cho model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
class DeliveryAddress {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo DeliveryAddress theo cấu trúc model.
  DeliveryAddress.fromJson(Map<String, dynamic> data)
    : id = '${data['MaDiaChi']}',
      city = catalogText(data['TinhThanh']),
      ward = catalogText(data['PhuongXa']),
      street = catalogText(data['DiaChiCuThe']),
      primary = data['DiaChiGiao'] == true {
    if (!RegExp(r'^[1-9]\d{0,18}$').hasMatch(id)) throw const FormatException();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String id, city, ward, street;
  final bool primary;

  /// full: Ghép các phần địa chỉ thành chuỗi hiển thị đầy đủ.
  String get full => '$street, $ward, $city';
}

/// Model CheckoutQuote dùng cho model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
class CheckoutQuote {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CheckoutQuote theo cấu trúc model.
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
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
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

/// Model PlacedOrder dùng cho model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
class PlacedOrder {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo PlacedOrder theo cấu trúc model.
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
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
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

  /// updated: Tạo bản dữ liệu cập nhật theo giá trị mới mà không sửa đối tượng gốc.
  PlacedOrder updated(PlacedOrder state) =>
      PlacedOrder.fromJson({..._source, ...state._source});

  /// canReorder: Xác định đơn có đủ điều kiện hiển thị thao tác mua lại.
  bool get canReorder => const [3, 4, 5].contains(status);

  /// canCancel: Xác định đơn còn được hiển thị thao tác hủy theo trạng thái.
  bool get canCancel => status == 1 || status == 2;

  /// pendingPayment: Kiểm tra đơn QR còn chờ xác nhận thanh toán.
  bool get pendingPayment =>
      paymentMethod == 1 && paymentStatus == 0 && status == 0;

  /// statusLabel: Chuyển trạng thái đơn hoặc chương trình thành nhãn hiển thị.
  String get statusLabel => const [
    'Chờ thanh toán / duyệt',
    'Đang xử lý',
    'Đang giao',
    'Đã giao',
    'Đã hủy',
    'Đổi trả',
  ][status];
}

/// Model OrderLine dùng cho model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
class OrderLine {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo OrderLine theo cấu trúc model.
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
      available = data['ConHang'] == true && data['NgungSuDung'] != true,
      recordedPrice = cartMoney(data['DonGia']),
      price = data['PhanLoai'] == true
          ? null
          : cartMoney(
              data.containsKey('GiaBan') ? data['GiaBan'] : data['DonGia'],
            ) {
    if (!RegExp(r'^[1-9]\d{0,18}$').hasMatch(id)) throw const FormatException();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String id, name, packaging, image, unit;
  final int quantity;
  final bool consultation, available;
  final BigInt? price;
  final BigInt? recordedPrice;

  /// needsAdvice: Kiểm tra lựa chọn có thuốc cần dược sĩ tư vấn.
  bool get needsAdvice => consultation || !available || price == null;
  bool get canSelectForReorder => available && (consultation || price != null);

  /// title: Lấy tiêu đề phù hợp với lựa chọn hoặc dữ liệu hiện tại.
  String get title => packaging.isEmpty ? name : '$name ($packaging)';
}

/// Model OrderPage dùng cho model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
class OrderPage {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo OrderPage theo cấu trúc model.
  OrderPage.fromJson(Map<String, dynamic> data)
    : items = checkoutOrders(data['items']),
      processing = _integer(data['processing_count']),
      total = _integer(data['total']) {
    if (data['code'] != 'ORDERS_LISTED' || processing < 0 || total < 0) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<PlacedOrder> items;
  final int processing, total;
}

/// Model PaymentQrInfo chứa thông tin VietQR hiển thị trong ứng dụng Mobile.
class PaymentQrInfo {
  /// Đọc thông tin QR chuyển khoản từ phản hồi máy chủ.
  PaymentQrInfo.fromJson(Map<String, dynamic> data)
    : qrUrl = catalogText(data['qr_url']),
      bank = catalogText(data['bank']),
      account = catalogText(data['account']),
      holder = data['holder'] is String ? data['holder'] as String : '',
      amount = _money(data['amount']),
      content = catalogText(data['content']) {
    final parsed = Uri.tryParse(qrUrl);
    if (parsed == null || parsed.scheme != 'https' || parsed.host.isEmpty) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String qrUrl, bank, account, holder, content;
  final BigInt amount;
}

/// Model MobilePaymentInfo gộp liên kết thanh toán SePay và thông tin QR (nếu có).
class MobilePaymentInfo {
  /// Khởi tạo MobilePaymentInfo với liên kết cổng và dữ liệu QR tùy chọn.
  const MobilePaymentInfo({required this.uri, this.qr});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Uri uri;
  final PaymentQrInfo? qr;
}

/// Model ReorderSelection dùng cho model địa chỉ, báo giá, đơn hàng và lựa chọn mua lại.
class ReorderSelection {
  /// Khởi tạo ReorderSelection với các dữ liệu và phụ thuộc được truyền vào.
  ReorderSelection(this.orderId, List<String> ids)
    : lineIds = List.unmodifiable(ids);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String orderId;
  final List<String> lineIds;
}

/// _money: Đọc số tiền nguyên theo định dạng dữ liệu của Backend.
BigInt _money(dynamic value) =>
    cartMoney(value) ?? (throw const FormatException());

/// _integer: Kiểm tra giá trị nguyên của dữ liệu đầu vào.
int _integer(dynamic value) =>
    value is int ? value : (throw const FormatException());

/// _environment: Kiểm tra nhãn môi trường thanh toán trong dữ liệu đơn.
String? _environment(dynamic value) =>
    value == null || value == 'sandbox' || value == 'production'
    ? value as String?
    : (throw const FormatException());

/// _records: Kiểm tra danh sách bản ghi JSON trước khi tạo model.
List<T> _records<T>(dynamic data, T Function(Map<String, dynamic>) parse) {
  if (data is! List) throw const FormatException();
  return List.unmodifiable(
    data.map((value) {
      if (value is! Map<String, dynamic>) throw const FormatException();
      return parse(value);
    }),
  );
}

/// checkoutAddresses: Kiểm tra và chuyển danh sách địa chỉ từ JSON.
List<DeliveryAddress> checkoutAddresses(dynamic values) =>
    _records(values, DeliveryAddress.fromJson);

/// checkoutOrders: Kiểm tra và chuyển danh sách đơn từ JSON.
List<PlacedOrder> checkoutOrders(dynamic values) =>
    _records(values, PlacedOrder.fromJson);
