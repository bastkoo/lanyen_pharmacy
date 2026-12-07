import 'manager_dashboard.dart';

String promotionIso(DateTime date) => date.toIso8601String().substring(0, 10);

class ManagerPromotion {
  ManagerPromotion.fromJson(Map<String, dynamic> data, this.asOf)
    : id = managerCount(data['MaChuongTrinh']),
      name = managerText(data['TenChuongTrinh']),
      start = managerDate(data['NgayBatDau']),
      end = managerDate(data['NgayKetThuc']);
  final int id;
  final String name;
  final DateTime start, end, asOf;
  String get status => asOf.isBefore(start)
      ? 'upcoming'
      : asOf.isAfter(end)
      ? 'ended'
      : 'active';
  String get statusLabel => switch (status) {
    'upcoming' => 'Sắp diễn ra',
    'ended' => 'Đã kết thúc',
    _ => 'Đang diễn ra',
  };
}

class PromotionProduct {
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
  final int id, total, usable;
  final String name, image;
  final DateTime? expiry;
  final bool? percent;
  final String? discount;
  final int? quota;
  String get discountLabel => percent == true
      ? 'Giảm ${discount?.replaceFirst(RegExp(r'\.00$'), '')}%'
      : 'Giảm ${discount?.replaceAll('.', ',')}đ';
}

class PromotionPage<T> {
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
  final int page, pages, total;
  late final List<T> items;
}
