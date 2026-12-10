// manager_promotion.dart — Model chương trình và thuốc khuyến mãi dành cho quản lý.
import 'manager_dashboard.dart';

/// promotionIso: Định dạng ngày cấu hình khuyến mãi theo ISO.
String promotionIso(DateTime date) => date.toIso8601String().substring(0, 10);

/// Model ManagerPromotion dùng cho model chương trình và thuốc khuyến mãi dành cho quản lý.
class ManagerPromotion {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ManagerPromotion theo cấu trúc model.
  ManagerPromotion.fromJson(Map<String, dynamic> data, this.asOf)
    : id = managerCount(data['MaChuongTrinh']),
      name = managerText(data['TenChuongTrinh']),
      start = managerDate(data['NgayBatDau']),
      end = managerDate(data['NgayKetThuc']);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id;
  final String name;
  final DateTime start, end, asOf;

  /// status: Xác định trạng thái chương trình theo ngày hiện tại.
  String get status => asOf.isBefore(start)
      ? 'upcoming'
      : asOf.isAfter(end)
      ? 'ended'
      : 'active';

  /// statusLabel: Chuyển trạng thái đơn hoặc chương trình thành nhãn hiển thị.
  String get statusLabel => switch (status) {
    'upcoming' => 'Sắp diễn ra',
    'ended' => 'Đã kết thúc',
    _ => 'Đang diễn ra',
  };
}

/// Model PromotionProduct dùng cho model chương trình và thuốc khuyến mãi dành cho quản lý.
class PromotionProduct {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo PromotionProduct theo cấu trúc model.
  PromotionProduct.fromJson(Map<String, dynamic> data)
    : id = managerCount(data['MaThuoc']),
      name = managerText(data['TenThuoc']),
      image = data['HinhAnh'] is String ? data['HinhAnh'] : '',
      total = managerCount(data['TongSoLuongTon']),
      usable = managerCount(data['TonConHan']),
      expiry = data['HanGanNhat'] == null
          ? null
          : managerDate(data['HanGanNhat']),
      percent = data['LoaiGiamGia'] as bool?,
      discount = data['GiaTriGiam'] as String?,
      quota = data['SoLuong'] == null ? null : managerCount(data['SoLuong']);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id, total, usable;
  final String name, image;
  final DateTime? expiry;
  final bool? percent;
  final String? discount;
  final int? quota;

  /// discountLabel: Định dạng mức giảm trực tiếp hoặc phần trăm.
  String get discountLabel => percent == true
      ? 'Giảm ${discount?.replaceFirst(RegExp(r'\.00$'), '')}%'
      : 'Giảm ${discount?.replaceAll('.', ',')}đ';
}

/// Model PromotionPage dùng cho model chương trình và thuốc khuyến mãi dành cho quản lý.
class PromotionPage<T> {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo PromotionPage theo cấu trúc model.
  PromotionPage.fromJson(
    Map<String, dynamic> data,
    T Function(Map<String, dynamic>, DateTime) parse,
  ) : page = managerCount(data['page']),
      pages = managerCount(data['pages']),
      total = managerCount(data['total']) {
    final today = managerDate(data['as_of']);
    items = List.unmodifiable(
      (data['items'] as List).map(
        (v) => parse(v as Map<String, dynamic>, today),
      ),
    );
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int page, pages, total;
  late final List<T> items;
}
