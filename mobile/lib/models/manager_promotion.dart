// manager_promotion.dart — Model chương trình và thuốc khuyến mãi dành cho quản lý.
import 'manager_dashboard.dart';

/// promotionIso: Định dạng ngày cấu hình khuyến mãi theo ISO.
String promotionIso(DateTime date) => date.toIso8601String().substring(0, 10);

/// Số ngày mặc định (~5 tháng) để cảnh báo sản phẩm sắp hết hạn.
const promotionNearExpiryDays = 150;

/// promotionCountLabel: Định dạng số lượng nguyên với dấu chấm phân cách hàng nghìn.
String promotionCountLabel(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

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
  PromotionProduct.fromJson(Map<String, dynamic> data, {this.asOf})
    : id = managerCount(data['MaThuoc']),
      name = managerText(data['TenThuoc']),
      barcode = data['MaVach'] is String
          ? (data['MaVach'] as String).trim()
          : '',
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
  final String name, barcode, image;
  final DateTime? expiry, asOf;
  final bool? percent;
  final String? discount;
  final int? quota;

  /// daysUntilExpiry: Số ngày còn lại tới hạn sử dụng gần nhất theo ngày đối chiếu.
  int? get daysUntilExpiry {
    final target = expiry;
    final reference = asOf;
    if (target == null || reference == null) return null;
    return DateTime.utc(target.year, target.month, target.day)
        .difference(
          DateTime.utc(reference.year, reference.month, reference.day),
        )
        .inDays;
  }

  /// isNearExpiry: Kiểm tra thuốc còn tồn còn hạn và sắp hết hạn trong khoảng 5 tháng (≤ 150 ngày).
  bool get isNearExpiry {
    final days = daysUntilExpiry;
    return usable > 0 &&
        days != null &&
        days >= 0 &&
        days <= promotionNearExpiryDays;
  }

  /// nearExpiryNotice: Thông báo số sản phẩm còn hạn và số ngày còn lại trước khi hết hạn.
  String? get nearExpiryNotice {
    if (!isNearExpiry) return null;
    final days = daysUntilExpiry!;
    final count = promotionCountLabel(usable);
    return days == 0
        ? 'Còn $count sản phẩm hết hạn hôm nay'
        : 'Còn $count sản phẩm hết hạn sau ${promotionCountLabel(days)} ngày';
  }

  /// discountLabel: Định dạng mức giảm trực tiếp (làm tròn không có phần thập phân) hoặc phần trăm.
  String get discountLabel => percent == true
      ? 'Giảm ${discount?.replaceFirst(RegExp(r'\.00$'), '')}%'
      : 'Giảm ${_roundMoneyLabel(discount)}đ';
}

/// _roundMoneyLabel: Làm tròn số tiền giảm trực tiếp theo chuỗi thập phân và phân cách hàng nghìn.
String _roundMoneyLabel(String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) return '0';
  final parts = text.split('.');
  final whole = int.tryParse(parts.first);
  if (whole == null) return text;
  final fraction = parts.length > 1 ? parts[1] : '';
  final roundUp = fraction.isNotEmpty && fraction.codeUnitAt(0) >= 53;
  return promotionCountLabel(whole + (roundUp ? 1 : 0));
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
