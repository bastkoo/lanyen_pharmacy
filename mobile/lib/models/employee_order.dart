// employee_order.dart — Model danh sách và chi tiết đơn nhân viên xử lý.
import 'checkout.dart';
import 'customer_cart.dart';

// Dữ liệu đơn nhân viên từ API JWT; giữ giá đã lưu bằng số nguyên chính xác.
/// Model EmployeeOrderPreview dùng cho model danh sách và chi tiết đơn nhân viên xử lý.
class EmployeeOrderPreview {
  /// Khởi tạo EmployeeOrderPreview với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeOrderPreview({
    required this.reference,
    required this.customerName,
    required this.createdAt,
    required this.status,
    this.customerPhone,
    this.total,
    this.original,
    this.discount,
    this.paymentMethod,
    this.paymentStatus,
    this.receipt,
    this.recipient,
    this.recipientPhone,
    this.address,
    this.note,
    this.items,
    this.id,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String reference, customerName;
  final String? id;
  final DateTime createdAt;
  final int status;
  final String? customerPhone,
      receipt,
      recipient,
      recipientPhone,
      address,
      note;
  final BigInt? total, original, discount;
  final int? paymentMethod, paymentStatus;
  final List<OrderLine>? items;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo EmployeeOrderPreview theo cấu trúc model.
  factory EmployeeOrderPreview.fromJson(
    Map<String, dynamic> data, {
    bool detail = false,
  }) {
    final id = data['MaDonHang'];
    final status = data['TrangThaiDonHang'];
    final method = data['PhuongThucThanhToan'];
    final payment = data['TrangThaiThanhToan'];
    final date = data['NgayDat'] is String
        ? DateTime.tryParse(data['NgayDat'])
        : null;
    if (id is! String ||
        !RegExp(r'^[1-9]\d{0,18}$').hasMatch(id) ||
        BigInt.parse(id) > BigInt.parse('9223372036854775807') ||
        status is! int ||
        status < 0 ||
        status > 5 ||
        method is! int ||
        ![0, 1].contains(method) ||
        payment is! int ||
        ![0, 1].contains(payment) ||
        date == null ||
        (data['items'] != null && data['items'] is! List) ||
        (detail && data['items'] is! List)) {
      throw const FormatException();
    }
    final customer = data['KhachHang'];
    if (customer != null && customer is! Map<String, dynamic>) {
      throw const FormatException();
    }

    /// text: Kiểm tra hoặc lấy chuỗi thông tin trong dữ liệu đơn nhân viên.
    String? text(dynamic value) {
      if (value == null) return null;
      if (value is! String) throw const FormatException();
      return value;
    }

    /// money: Đọc số tiền trong dữ liệu đơn dưới dạng số nguyên.
    BigInt money(String key) =>
        cartMoney(data[key]) ?? (throw const FormatException());
    final rawNote = text(data['GhiChu']) ?? '';
    final lines = rawNote.split('\n');
    String? recipient, phone, address, receipt;
    var note = rawNote;
    if (lines.length >= 2 &&
        lines.first.startsWith('Người nhận: ') &&
        (lines[1].startsWith('Giao tận nơi: ') ||
            lines[1].startsWith('Nhận tại nhà thuốc: '))) {
      final raw = lines.first.substring('Người nhận: '.length);
      final divider = raw.lastIndexOf(' · ');
      recipient = divider < 0 ? raw : raw.substring(0, divider);
      phone = divider < 0 ? null : raw.substring(divider + 3);
      receipt = lines[1].startsWith('Giao tận nơi: ') ? 'delivery' : 'pickup';
      address = lines[1].substring(
        (receipt == 'delivery' ? 'Giao tận nơi: ' : 'Nhận tại nhà thuốc: ')
            .length,
      );
      note = lines.skip(2).join('\n');
    }
    return EmployeeOrderPreview(
      id: id,
      reference: '#$id',
      customerName: text(customer?['HoTen']) ?? '',
      customerPhone: text(customer?['SDT']),
      createdAt: date,
      status: status,
      total: money('TongThanhToan'),
      original: money('TongTien'),
      discount: money('TienGiamGia'),
      paymentMethod: method,
      paymentStatus: payment,
      recipient: recipient,
      recipientPhone: phone,
      address: address,
      receipt: receipt,
      note: note,
      items: data['items'] == null
          ? null
          : List.unmodifiable(
              (data['items'] as List).map((item) {
                if (item is! Map<String, dynamic>) {
                  throw const FormatException();
                }
                return OrderLine.fromJson(item);
              }),
            ),
    );
  }

  /// waiting: Kiểm tra đơn thuộc nhóm chờ nhân viên xử lý.
  bool get waiting => status == 0 || status == 1;

  /// nextStatus: Lấy trạng thái tiếp theo được phép hiển thị cho thao tác xử lý đơn.
  int? get nextStatus => status == 0
      ? (receipt == 'pickup' ? 3 : null)
      : status == 1
      ? 2
      : status == 2
      ? 3
      : null;

  /// canCancel: Xác định đơn còn được hiển thị thao tác hủy theo trạng thái.
  bool get canCancel => status >= 0 && status <= 2;

  /// statusLabel: Chuyển trạng thái đơn hoặc chương trình thành nhãn hiển thị.
  String get statusLabel => switch (status) {
    0 || 1 => 'Đang chờ xử lý',
    2 => 'Đang giao',
    3 => 'Đã giao',
    4 => 'Đã hủy',
    5 => 'Đổi trả',
    _ => 'Chưa có thông tin trạng thái',
  };

  /// paymentLabel: Chuyển phương thức thanh toán thành nhãn.
  String get paymentLabel => switch (paymentMethod) {
    0 => receipt == 'delivery' ? 'Thanh toán khi nhận hàng (COD)' : 'Tiền mặt',
    1 => 'Chuyển khoản (QR)',
    _ => 'Chưa có thông tin',
  };

  /// paymentStatusLabel: Chuyển trạng thái thanh toán thành nhãn.
  String get paymentStatusLabel => switch (paymentStatus) {
    0 => 'Chưa thanh toán',
    1 => 'Đã thanh toán',
    _ => 'Chưa có thông tin',
  };

  /// receiptLabel: Lấy nhãn hình thức nhận hàng.
  String get receiptLabel => switch (receipt) {
    'pickup' => 'Nhận tại nhà thuốc',
    'delivery' => 'Giao hàng tận nơi',
    _ => 'Chưa có thông tin',
  };

  /// placedAtLabel: Định dạng thời gian đặt đơn cho thẻ hiển thị.
  String get placedAtLabel {
    // ISO có offset được Dart chuẩn hóa UTC; luôn hiển thị giờ Việt Nam.
    final date = createdAt.isUtc
        ? createdAt.add(const Duration(hours: 7))
        : createdAt;

    /// two: Định dạng số với hai chữ số, thêm 0 ở đầu khi cần.
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.hour)}:${two(date.minute)} · '
        '${two(date.day)}/${two(date.month)}/${date.year}';
  }
}

/// Model EmployeeOrderPage dùng cho model danh sách và chi tiết đơn nhân viên xử lý.
class EmployeeOrderPage {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo EmployeeOrderPage theo cấu trúc model.
  EmployeeOrderPage.fromJson(
    Map<String, dynamic> data,
    int requestedPage,
    String status,
  ) {
    if (data['code'] != 'EMPLOYEE_ORDERS_LISTED' ||
        data['items'] is! List ||
        data['page'] != requestedPage ||
        data['status'] != status ||
        data['total'] is! int ||
        data['total'] < 0 ||
        data['pages'] is! int ||
        data['pages'] < 0) {
      throw const FormatException();
    }
    items = List.unmodifiable(
      (data['items'] as List).map((item) {
        if (item is! Map<String, dynamic>) throw const FormatException();
        final order = EmployeeOrderPreview.fromJson(item);
        final matches = switch (status) {
          'processing' => order.waiting,
          'shipping' => order.status == 2,
          'delivered' => order.status == 3,
          'returns' => order.status == 5,
          _ => false,
        };
        if (!matches) {
          throw const FormatException();
        }
        return order;
      }),
    );
    total = data['total'];
    pages = data['pages'];
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final List<EmployeeOrderPreview> items;
  late final int total, pages;
}

/// Model EmployeeHomeResponse dùng cho model danh sách và chi tiết đơn nhân viên xử lý.
class EmployeeHomeResponse {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo EmployeeHomeResponse theo cấu trúc model.
  EmployeeHomeResponse.fromJson(Map<String, dynamic> data) {
    if (data['code'] != 'EMPLOYEE_HOME' ||
        data['pending_count'] is! int ||
        data['pending_count'] < 0 ||
        data['items'] is! List ||
        data['items'].length > 5) {
      throw const FormatException();
    }
    count = data['pending_count'];
    orders = List.unmodifiable(
      (data['items'] as List).map((item) {
        if (item is! Map<String, dynamic>) throw const FormatException();
        final order = EmployeeOrderPreview.fromJson(item);
        if (order.status != 1) throw const FormatException();
        return order;
      }),
    );
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final int count;
  late final List<EmployeeOrderPreview> orders;
}
