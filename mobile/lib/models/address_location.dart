// Danh mục địa giới công khai; không chứa địa chỉ hoặc dữ liệu cá nhân.
class AddressLocation {
  const AddressLocation(this.code, this.name);
  final int code;
  final String name;
  static List<AddressLocation> parse(Object? value, {int? province}) {
    if (value is! List || value.isEmpty) throw const FormatException();
    final codes = <int>{};
    return value
        .map((item) {
          if (item is! Map || item['code'] is! int || item['name'] is! String) {
            throw const FormatException();
          }
          final code = item['code'] as int,
              name = (item['name'] as String).trim();
          if (code < 1 ||
              !codes.add(code) ||
              name.isEmpty ||
              name.length > 255 ||
              name.runes.any((c) => c < 32) ||
              (province != null && item['province_code'] != province)) {
            throw const FormatException();
          }
          return AddressLocation(code, name);
        })
        .toList(growable: false);
  }
}
