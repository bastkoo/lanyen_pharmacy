// manager_dashboard.dart — Model thống kê doanh thu và cảnh báo tồn kho, hạn dùng.
import 'customer_cart.dart';

/// managerCount: Kiểm tra số lượng nguyên trong phản hồi quản lý.
int managerCount(dynamic value) {
  if (value is! int || value < 0) throw const FormatException();
  return value;
}

/// managerText: Kiểm tra chuỗi bắt buộc trong phản hồi quản lý.
String managerText(dynamic value) {
  if (value is! String || value.isEmpty) throw const FormatException();
  return value;
}

/// managerDate: Đọc và kiểm tra ngày thống kê từ Backend.
DateTime managerDate(dynamic value) {
  final date = value is String ? DateTime.tryParse(value) : null;
  if (date == null) throw const FormatException();
  return date;
}

/// managerDateLabel: Định dạng ngày thống kê để hiển thị.
String managerDateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Model RevenuePoint dùng cho model thống kê doanh thu và cảnh báo tồn kho, hạn dùng.
class RevenuePoint {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo RevenuePoint theo cấu trúc model.
  RevenuePoint.fromJson(Map<String, dynamic> data)
    : date = managerDate(data['date']),
      amount = cartMoney(data['amount']) ?? (throw const FormatException());
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final DateTime date;
  final BigInt amount;
}

/// Model ManagerSummary dùng cho model thống kê doanh thu và cảnh báo tồn kho, hạn dùng.
class ManagerSummary {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ManagerSummary theo cấu trúc model.
  ManagerSummary.fromJson(Map<String, dynamic> data, int days)
    : orders = managerCount(data['orders']),
      customers = managerCount(data['customers']),
      products = managerCount(data['products']) {
    if ((data['period'] as Map<String, dynamic>)['days'] != days) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int orders, customers, products;
}

/// Model ManagerRevenue dùng cho model thống kê doanh thu và cảnh báo tồn kho, hạn dùng.
class ManagerRevenue {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ManagerRevenue theo cấu trúc model.
  ManagerRevenue.fromJson(Map<String, dynamic> data, int requestedDays)
    : total = cartMoney(data['total']) ?? (throw const FormatException()),
      points = List.unmodifiable(
        (data['items'] as List).map(
          (v) => RevenuePoint.fromJson(v as Map<String, dynamic>),
        ),
      ) {
    final period = data['period'] as Map<String, dynamic>;
    if (period['days'] != requestedDays ||
        points.length != requestedDays ||
        data['order_status'] != 3 ||
        data['payment_status'] != 1) {
      throw const FormatException();
    }
    if (points.fold(BigInt.zero, (sum, v) => sum + v.amount) != total) {
      throw const FormatException();
    }
    for (var i = 1; i < points.length; i++) {
      if (points[i].date.difference(points[i - 1].date).inDays != 1) {
        throw const FormatException();
      }
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final BigInt total;
  final List<RevenuePoint> points;
}

/// Model ManagerStockItem dùng cho model thống kê doanh thu và cảnh báo tồn kho, hạn dùng.
class ManagerStockItem {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ManagerStockItem theo cấu trúc model.
  ManagerStockItem.fromJson(Map<String, dynamic> data, {required bool expiring})
    : id = managerCount(data[expiring ? 'MaLo' : 'MaThuoc']),
      name = managerText(data['TenThuoc']),
      image = data['HinhAnh'] is String ? data['HinhAnh'] as String : '',
      quantity = managerCount(data[expiring ? 'SoLuongTon' : 'TongSoLuongTon']),
      threshold = expiring ? null : managerCount(data['NguongTonKho']),
      batch = expiring ? managerText(data['SoLoSanXuat']) : null,
      expiry = expiring ? managerDate(data['HanSuDung']) : null {
    if (expiring
        ? data['TrangThaiHan'] != 'EXPIRING'
        : data['TonKhoThap'] != true) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id, quantity;
  final String name, image;
  final int? threshold;
  final String? batch;
  final DateTime? expiry;
}

/// Model ManagerStockPage dùng cho model thống kê doanh thu và cảnh báo tồn kho, hạn dùng.
class ManagerStockPage {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ManagerStockPage theo cấu trúc model.
  ManagerStockPage.fromJson(
    Map<String, dynamic> data, {
    required bool expiring,
    required int requestedPage,
  }) : items = List.unmodifiable(
         (data['items'] as List).map(
           (v) => ManagerStockItem.fromJson(
             v as Map<String, dynamic>,
             expiring: expiring,
           ),
         ),
       ),
       total = managerCount(data['total']),
       page = managerCount(data['page']),
       pages = managerCount(data['pages']),
       asOf = expiring ? managerDate(data['as_of']) : null {
    if (page != requestedPage ||
        (expiring && (data['days'] != 30 || data['status'] != 'expiring'))) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<ManagerStockItem> items;
  final int total, page, pages;
  final DateTime? asOf;
}
