// customer_products_controller.dart — Tìm kiếm, lọc và phân trang danh sách thuốc.
import 'package:flutter/foundation.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/catalog.dart';

// State riêng của trang danh sách: query, hai bộ lọc và phân trang không trộn vào trang chủ.
/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho tìm kiếm, lọc và phân trang danh sách thuốc.
class CustomerProductsController extends ChangeNotifier {
  /// Khởi tạo CustomerProductsController với các dữ liệu và phụ thuộc được truyền vào.
  CustomerProductsController(
    this.api, {
    this.search = '',
    this.categoryId,
    List<CatalogCategory> categories = const [],
  }) : categories = List.of(categories);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogApi api;
  String search;
  int? categoryId;
  bool? prescription;
  List<CatalogCategory> categories;
  List<CatalogProduct> items = [];
  bool loading = false, categoriesLoading = false;
  String? error, categoriesError;
  int page = 1, pages = 0, total = 0;

  /// hasFilters: Kiểm tra có bộ lọc nào khác mặc định.
  bool get hasFilters => categoryId != null || prescription != null;

  /// title: Lấy tiêu đề phù hợp với lựa chọn hoặc dữ liệu hiện tại.
  String get title {
    for (final category in categories) {
      if (category.id == categoryId) return category.name;
    }
    return search.isEmpty ? 'Sản phẩm' : 'Kết quả tìm kiếm';
  }

  int _version = 0;
  bool _disposed = false;

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// initialize: Chuẩn bị dữ liệu và liên kết các thành phần khi bắt đầu chức năng.
  Future<void> initialize() =>
      Future.wait([load(), if (categories.isEmpty) loadCategories()]);

  /// loadCategories: Tải danh mục thuốc cho giao diện và bộ lọc.
  Future<void> loadCategories() async {
    if (categoriesLoading) return;
    categoriesLoading = true;
    categoriesError = null;
    _emit();
    try {
      final records = <CatalogCategory>[];
      var index = 1, last = 1;
      do {
        final data = await api.categories(page: index);
        if (_disposed) return;
        records.addAll(data.items);
        last = data.pages;
        index++;
      } while (index <= last);
      categories = records;
    } on ApiException catch (failure) {
      categoriesError = failure.message;
    } finally {
      categoriesLoading = false;
      _emit();
    }
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load({int requestedPage = 1}) async {
    final version = ++_version;
    loading = true;
    error = null;
    items = [];
    page = requestedPage;
    _emit();
    if (search.runes.length > 255 || search.contains('\u0000')) {
      error = 'Nhập từ khóa tối đa 255 ký tự.';
      loading = false;
      _emit();
      return;
    }
    try {
      final data = await api.products(
        search: search.trim(),
        categoryId: categoryId,
        prescription: prescription,
        includeOffers: true,
        page: requestedPage,
      );
      if (_disposed || version != _version) return;
      if (requestedPage > 1 && requestedPage > data.pages) {
        await load(requestedPage: data.pages > 0 ? data.pages : 1);
        return;
      }
      items = data.items;
      pages = data.pages;
      total = data.total;
    } on ApiException catch (failure) {
      if (version == _version) error = failure.message;
    } finally {
      if (version == _version) {
        loading = false;
        _emit();
      }
    }
  }

  /// updateSearch: Áp từ khóa và tải lại danh sách thuốc.
  Future<void> updateSearch(String value) {
    search = value.trim();
    return load();
  }

  /// filterCategory: Đổi danh mục đang lọc và quay về trang kết quả đầu.
  Future<void> filterCategory(int? value) {
    categoryId = value;
    return load();
  }

  /// filterPrescription: Đổi bộ lọc thuốc kê đơn và tải lại kết quả.
  Future<void> filterPrescription(bool? value) {
    prescription = value;
    return load();
  }

  /// clearFilters: Đưa bộ lọc thuốc về mặc định.
  Future<void> clearFilters() {
    categoryId = null;
    prescription = null;
    return load();
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _version++;
    super.dispose();
  }
}
