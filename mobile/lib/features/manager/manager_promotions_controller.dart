// manager_promotions_controller.dart — Đọc và lưu chương trình, tìm thuốc và cấu hình ưu đãi.
import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/manager_promotion.dart';
import '../auth/auth_controller.dart';

/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho đọc và lưu chương trình, tìm thuốc và cấu hình ưu đãi.
class ManagerPromotionsController extends ChangeNotifier {
  /// Khởi tạo ManagerPromotionsController với các dữ liệu và phụ thuộc được truyền vào.
  ManagerPromotionsController(this.auth, {this.id})
    : api = ManagerApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(sessionChanged);
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final ManagerApi api;
  final int owner;
  final int? id;
  ManagerPromotion? program;
  final List<ManagerPromotion> programs = [];
  final List<PromotionProduct> products = [], chosen = [];
  final Map<int, String> barcodes = {};
  int programPage = 0,
      programPages = 0,
      productPage = 0,
      productPages = 0,
      chosenPage = 0,
      chosenPages = 0,
      chosenTotal = 0,
      productTotal = 0;
  int epoch = 0;
  String search = '';
  final Set<String> loading = {};
  final Map<String, String> errors = {};
  bool disposed = false;

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      !disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.manager;

  /// writing: Kiểm tra đang có thao tác ghi cấu hình khuyến mãi.
  bool get writing => loading.contains('save');

  /// emit: Thông báo các thay đổi state cho thành phần đang lắng nghe.
  void emit() {
    if (!disposed) notifyListeners();
  }

  /// sessionChanged: Đồng bộ state và dữ liệu riêng tư khi phiên người dùng thay đổi.
  void sessionChanged() {
    if (active) return;
    epoch++;
    program = null;
    programs.clear();
    products.clear();
    chosen.clear();
    barcodes.clear();
    errors.clear();
    loading.clear();
    emit();
  }

  /// run: Bao thao tác bằng trạng thái chờ và xử lý lỗi của chức năng.
  Future<void> run(
    String key,
    Future<void> Function(bool Function()) action,
  ) async {
    if (!active || loading.contains(key)) return;
    final stamp = epoch;

    /// valid: Kiểm tra dữ liệu hoặc lượt xử lý còn phù hợp trước khi dùng.
    bool valid() => active && stamp == epoch;
    loading.add(key);
    errors.remove(key);
    emit();
    try {
      await action(valid);
    } on ApiException catch (e) {
      if (valid()) {
        errors[key] = switch (e.code) {
          'PROMOTION_ITEM_EXISTS' =>
            'Thuốc đã có trong chương trình. Hãy tải lại cấu hình.',
          'PROMOTION_ITEM_NOT_FOUND' => 'Thuốc không còn trong chương trình.',
          'PROMOTION_NOT_FOUND' => 'Chương trình không còn tồn tại.',
          'INVALID_REQUEST' => 'Thông tin chưa hợp lệ. Hãy kiểm tra lại tên, ngày, mức giảm và số lượng.',
          _ => e.message,
        };
        if ([401, 403].contains(e.status)) {
          program = null;
          programs.clear();
          products.clear();
          chosen.clear();
        }
      }
    } finally {
      if (valid()) {
        loading.remove(key);
        emit();
      }
    }
  }

  /// list: Tải danh sách chương trình theo thứ tự và trang hiện tại.
  Future<void> list({bool reset = false}) => run('list', (valid) async {
    final value = await api.promotions(reset ? 1 : programPage + 1);
    if (!valid()) return;
    if (reset) programs.clear();
    programs.addAll(value.items);
    programPage = value.page;
    programPages = value.pages;
  });

  /// detail: Tải hoặc mở chi tiết đối tượng đang được chọn.
  Future<void> detail() => run('detail', (valid) async {
    final value = await api.promotion(id!);
    if (valid()) program = value;
  });

  /// catalog: Tải thuốc để chọn vào đơn hoặc chương trình.
  Future<void> catalog({bool reset = false, String? query}) =>
      run('catalog', (valid) async {
        final wanted = query ?? search;
        final value = await api.promotionProducts(
          page: reset ? 1 : productPage + 1,
          search: wanted,
        );
        if (!valid()) return;
        if (reset) products.clear();
        for (final item in value.items) {
          if (item.barcode.isNotEmpty) barcodes[item.id] = item.barcode;
        }
        products.addAll(value.items);
        // Ưu tiên hiển thị các thuốc còn hạn trong khoảng 5 tháng lên đầu theo số ngày còn lại tăng dần.
        products.sort((a, b) {
          if (a.isNearExpiry != b.isNearExpiry) {
            return a.isNearExpiry ? -1 : 1;
          }
          if (a.isNearExpiry && b.isNearExpiry) {
            return (a.daysUntilExpiry ?? 0).compareTo(b.daysUntilExpiry ?? 0);
          }
          return 0;
        });
        productPage = value.page;
        productPages = value.pages;
        productTotal = value.total;
        search = wanted;
      });

  /// selected: Tải danh sách thuốc đã chọn trong chương trình.
  Future<void> selected({bool reset = false}) => run('chosen', (valid) async {
    final value = await api.promotionProducts(
      promotionId: id,
      page: reset ? 1 : chosenPage + 1,
    );
    if (!valid()) return;
    if (reset) chosen.clear();
    chosen.addAll(value.items);
    chosenPage = value.page;
    chosenPages = value.pages;
    chosenTotal = value.total;
  });

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() =>
      Future.wait([detail(), catalog(reset: true), selected(reset: true)]);

  /// saveProgram: Kiểm tra và lưu cấu hình thời gian, tên chương trình.
  Future<ManagerPromotion?> saveProgram(
    Map<String, dynamic> body, {
    ManagerPromotion? existing,
  }) async {
    ManagerPromotion? result;
    await run('save', (valid) async {
      final value = await api.savePromotion(body, id: existing?.id);
      if (valid()) {
        result = value;
        program = value;
      }
    });
    return result;
  }

  /// configuration: Lấy cấu hình ưu đãi hiện tại của thuốc trong chương trình.
  Future<(PromotionProduct, bool)?> configuration(PromotionProduct item) async {
    (PromotionProduct, bool)? result;
    await run('configuration', (valid) async {
      try {
        final value = await api.promotionProduct(id!, item.id);
        if (valid()) result = (value, true);
      } on ApiException catch (e) {
        if (e.status == 404 && e.code == 'PROMOTION_ITEM_NOT_FOUND') {
          if (valid()) result = (item, false);
        } else {
          rethrow;
        }
      }
    });
    return result;
  }

  /// saveItem: Lưu loại giảm, mức giảm và số lượng khuyến mãi của thuốc.
  Future<bool> saveItem(
    PromotionProduct product,
    Map<String, dynamic> body, {
    required bool updating,
  }) async {
    var success = false;
    await run('save', (valid) async {
      await api.savePromotionProduct(id!, product, body, updating: updating);
      if (valid()) success = true;
    });
    if (success) await selected(reset: true);
    return success;
  }

  /// deleteItem: Xóa thuốc khỏi chương trình khuyến mãi và tải lại danh sách đã chọn.
  Future<bool> deleteItem(PromotionProduct product) async {
    var success = false;
    await run('save', (valid) async {
      await api.deletePromotionProduct(id!, product.id);
      if (valid()) success = true;
    });
    if (success) await selected(reset: true);
    return success;
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    disposed = true;
    epoch++;
    auth.removeListener(sessionChanged);
    super.dispose();
  }
}
