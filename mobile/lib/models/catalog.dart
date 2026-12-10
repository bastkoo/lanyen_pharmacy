// catalog.dart — Model danh mục, thuốc, đơn vị bán và khuyến mãi công khai.
// Dữ liệu công khai; giá giữ dạng số nguyên, không chuyển sang số thực.
/// catalogId: Kiểm tra mã danh mục hoặc thuốc là số nguyên dương.
int catalogId(dynamic value) {
  if (value is! int || value <= 0) throw const FormatException();
  return value;
}

/// catalogText: Kiểm tra trường chuỗi bắt buộc của danh mục công khai.
String catalogText(dynamic value) {
  if (value is! String || value.trim().isEmpty) throw const FormatException();
  return value;
}

/// Model CatalogPage dùng cho model danh mục, thuốc, đơn vị bán và khuyến mãi công khai.
class CatalogPage<T> {
  /// Khởi tạo CatalogPage với các dữ liệu và phụ thuộc được truyền vào.
  const CatalogPage(this.items, this.page, this.pages, this.total);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<T> items;
  final int page, pages, total;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CatalogPage theo cấu trúc model.
  factory CatalogPage.parse(
    Map<String, dynamic> data,
    String code,
    T Function(Map<String, dynamic>) parse,
    int requestedPage,
  ) {
    if (data['code'] != code ||
        data['items'] is! List ||
        data['page'] != requestedPage ||
        data['pages'] is! int ||
        data['total'] is! int ||
        data['pages'] < 0 ||
        data['total'] < 0) {
      throw const FormatException();
    }
    return CatalogPage(
      List.unmodifiable(
        (data['items'] as List).map((item) {
          if (item is! Map<String, dynamic>) throw const FormatException();
          return parse(item);
        }),
      ),
      requestedPage,
      data['pages'] as int,
      data['total'] as int,
    );
  }
}

/// Model CatalogCategory dùng cho model danh mục, thuốc, đơn vị bán và khuyến mãi công khai.
class CatalogCategory {
  /// Khởi tạo CatalogCategory với các dữ liệu và phụ thuộc được truyền vào.
  const CatalogCategory(this.id, this.name);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id;
  final String name;

  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CatalogCategory theo cấu trúc model.
  factory CatalogCategory.fromJson(Map<String, dynamic> data) =>
      CatalogCategory(
        catalogId(data['MaLoaiThuoc']),
        catalogText(data['TenLoaiThuoc']),
      );
}

/// Model CatalogPromotion dùng cho model danh mục, thuốc, đơn vị bán và khuyến mãi công khai.
class CatalogPromotion {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CatalogPromotion theo cấu trúc model.
  CatalogPromotion.fromJson(Map<String, dynamic> data)
    : id = catalogId(data['MaChuongTrinh']),
      name = catalogText(data['TenChuongTrinh']),
      start = catalogText(data['NgayBatDau']),
      end = catalogText(data['NgayKetThuc']),
      active = data['TrangThai'] == 'ACTIVE' {
    if (!['ACTIVE', 'UPCOMING'].contains(data['TrangThai']) ||
        DateTime.tryParse(start) == null ||
        DateTime.tryParse(end) == null) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id;
  final String name, start, end;
  final bool active;

  /// dates: Lấy khoảng ngày áp dụng của chương trình.
  String get dates =>
      '${start.split('-').reversed.join('/')} – ${end.split('-').reversed.join('/')}';
  // Cùng mốc Asia/Ho_Chi_Minh của Web: kết thúc hết ngày NgayKetThuc.
  /// startsAt: Lấy mốc bắt đầu chương trình.
  DateTime get startsAt => DateTime.parse('${start}T00:00:00+07:00');

  /// endsAt: Lấy mốc kết thúc chương trình.
  DateTime get endsAt =>
      DateTime.parse('${end}T00:00:00+07:00').add(const Duration(days: 1));

  /// stateAt: Xác định trạng thái chương trình tại thời điểm được truyền vào.
  String stateAt(DateTime now) => now.isBefore(startsAt)
      ? 'UPCOMING'
      : now.isBefore(endsAt)
      ? 'ACTIVE'
      : 'ENDED';

  /// remainingAt: Tính thời gian còn lại tới mốc bắt đầu hoặc kết thúc.
  Duration remainingAt(DateTime now) {
    final duration = (now.isBefore(startsAt) ? startsAt : endsAt).difference(
      now,
    );
    return duration.isNegative ? Duration.zero : duration;
  }
}

/// Model CatalogPrice dùng cho model danh mục, thuốc, đơn vị bán và khuyến mãi công khai.
class CatalogPrice {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CatalogPrice theo cấu trúc model.
  CatalogPrice.fromJson(Map<String, dynamic> data)
    : id = catalogId(data['MaDonGia']),
      unit = catalogText(data['DonViTinh']),
      original = _money(data['GiaBan']),
      sale = data['GiaKhuyenMai'] == null ? null : _money(data['GiaKhuyenMai']),
      available = data['ConHang'] == true,
      activeOffer =
          data['KhuyenMai'] is Map &&
          data['KhuyenMai']['TrangThai'] == 'ACTIVE',
      discountPercent = catalogPromotionPercent(data['KhuyenMai']),
      quota = data['SoLuongKhuyenMai'] is int
          ? data['SoLuongKhuyenMai'] as int
          : 0;
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String unit;
  final int id;
  final BigInt original;
  final BigInt? sale;
  final bool available;
  final bool activeOffer;
  final String? discountPercent;
  final int quota;

  /// discounted: Kiểm tra đơn vị hoặc dòng thuốc có mức giá ưu đãi.
  bool get discounted =>
      sale != null && sale! < original && quota > 0 && available;

  /// _money: Đọc số tiền nguyên theo định dạng dữ liệu của Backend.
  static BigInt _money(dynamic value) {
    // Từ chối số JSON vượt miền nguyên chính xác của Flutter Web.
    if (value is! int || value < 0 || value > 9007199254740991) {
      throw const FormatException();
    }
    return BigInt.from(value);
  }
}

/// formatVnd: Định dạng số tiền nguyên theo cách hiển thị Việt Nam.
String formatVnd(BigInt value) =>
    '${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}đ';

/// Model CatalogProduct dùng cho model danh mục, thuốc, đơn vị bán và khuyến mãi công khai.
class CatalogProduct {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo CatalogProduct theo cấu trúc model.
  CatalogProduct.fromJson(Map<String, dynamic> data)
    : id = catalogId(data['MaThuoc']),
      name = catalogText(data['TenThuoc']),
      image = data['HinhAnh'] is String ? data['HinhAnh'] as String : '',
      description = data['MoTa'] is String ? data['MoTa'] as String : '',
      packaging = _optionalText(data['QuyCachDongGoi']),
      categoryName = _optionalText(data['TenLoaiThuoc']),
      dosageForm = _optionalText(data['DangBaoChe']),
      manufacturer = _optionalText(data['NhaSanXuat']),
      origin = _optionalText(data['NuocSanXuat']),
      usage = _optionalText(data['CachDung']),
      contraindications = _optionalText(data['ChongChiDinh']),
      storage = _optionalText(data['BaoQuan']),
      registrationNumber = _optionalText(data['SoDangKy']),
      drugCode = _optionalText(data['MaDuoc']),
      barcode = _optionalText(data['MaVach']),
      promotionId =
          data['KhuyenMai'] is Map && data['KhuyenMai']['MaChuongTrinh'] is int
          ? data['KhuyenMai']['MaChuongTrinh'] as int
          : null,
      prescription = data['KeDon'] == true,
      consultation = data['PhanLoai'] == true,
      upcomingOffer =
          data['KhuyenMai'] is Map &&
          data['KhuyenMai']['TrangThai'] == 'UPCOMING',
      hasOffer = data['KhuyenMai'] is Map,
      discountPercent = catalogPromotionPercent(data['KhuyenMai']),
      activeOffer =
          data['KhuyenMai'] is Map &&
          data['KhuyenMai']['TrangThai'] == 'ACTIVE',
      prices = (data['DonViGia'] is List ? data['DonViGia'] as List : const [])
          .map((value) {
            if (value is! Map<String, dynamic>) throw const FormatException();
            return CatalogPrice.fromJson(value);
          })
          .toList(growable: false);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id;
  final String name, image, description;
  final String packaging,
      categoryName,
      dosageForm,
      manufacturer,
      origin,
      usage,
      contraindications,
      storage,
      registrationNumber,
      drugCode,
      barcode;
  final int? promotionId;

  /// displayName: Lấy tên thuốc và thông tin hiển thị liên quan.
  String get displayName => packaging.isEmpty ? name : '$name ($packaging)';
  final bool prescription, activeOffer;
  final bool consultation, upcomingOffer, hasOffer;
  final String? discountPercent;
  final List<CatalogPrice> prices;

  /// offerBadge: Lấy nhãn ưu đãi của thuốc theo thông tin khuyến mãi.
  String? get offerBadge {
    if (!hasOffer && !prices.any((price) => price.activeOffer)) return null;
    final percent = discountPercent ?? displayPrice?.discountPercent;
    return percent == null ? 'Ưu đãi' : '-$percent%';
  }

  /// displayPrice: Lấy nhãn giá thuốc từ các đơn vị bán hiện có.
  CatalogPrice? get displayPrice {
    if (upcomingOffer) {
      final planned = prices.where((price) => price.quota > 0).firstOrNull;
      if (planned != null) return planned;
    }
    for (final price in prices) {
      if ((activeOffer || price.activeOffer) && price.discounted) return price;
    }
    for (final price in prices) {
      if (price.available) return price;
    }
    return prices.firstOrNull;
  }

  /// discounted: Kiểm tra đơn vị hoặc dòng thuốc có mức giá ưu đãi.
  bool get discounted =>
      (activeOffer || (displayPrice?.activeOffer ?? false)) &&
      (displayPrice?.discounted ?? false);
}

/// _optionalText: Đọc chuỗi tùy chọn, cho phép không có giá trị theo model.
String _optionalText(dynamic value) => value is String ? value.trim() : '';

// Chỉ dùng tỷ lệ do Backend công bố; không suy ngược giảm tiền thành phần trăm.
/// catalogPromotionPercent: Tính tỷ lệ ưu đãi hiển thị của thuốc theo dữ liệu giá hiện hành.
String? catalogPromotionPercent(dynamic offer) {
  if (offer is! Map || offer['LoaiGiamGia'] != true) return null;
  final value = num.tryParse('${offer['GiaTriGiam']}');
  if (value == null || !value.isFinite || value <= 0 || value > 100) {
    return null;
  }
  return value.toString().replaceFirst(RegExp(r'\.0$'), '');
}
