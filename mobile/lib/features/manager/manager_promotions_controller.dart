import 'package:flutter/foundation.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../models/manager_promotion.dart';
import '../auth/auth_controller.dart';

class ManagerPromotionsController extends ChangeNotifier {
  ManagerPromotionsController(this.auth, {this.id})
    : api = ManagerApi(auth.api),
      owner = auth.user!.id {
    auth.addListener(sessionChanged);
  }
  final AuthController auth;
  final ManagerApi api;
  final int owner;
  final int? id;
  ManagerPromotion? program;
  final List<ManagerPromotion> programs = [];
  final List<PromotionProduct> products = [], chosen = [];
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
  bool get active =>
      !disposed &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.manager;
  bool get writing => loading.contains('save');
  void emit() {
    if (!disposed) notifyListeners();
  }

  void sessionChanged() {
    if (active) return;
    epoch++;
    program = null;
    programs.clear();
    products.clear();
    chosen.clear();
    errors.clear();
    loading.clear();
    emit();
  }

  Future<void> run(
    String key,
    Future<void> Function(bool Function()) action,
  ) async {
    if (!active || loading.contains(key)) return;
    final stamp = epoch;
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

  Future<void> list({bool reset = false}) => run('list', (valid) async {
    final value = await api.promotions(reset ? 1 : programPage + 1);
    if (!valid()) return;
    if (reset) programs.clear();
    programs.addAll(value.items);
    programPage = value.page;
    programPages = value.pages;
  });
  Future<void> detail() => run('detail', (valid) async {
    final value = await api.promotion(id!);
    if (valid()) program = value;
  });
  Future<void> catalog({bool reset = false, String? query}) =>
      run('catalog', (valid) async {
        final wanted = query ?? search;
        final value = await api.promotionProducts(
          page: reset ? 1 : productPage + 1,
          search: wanted,
        );
        if (!valid()) return;
        if (reset) products.clear();
        products.addAll(value.items);
        productPage = value.page;
        productPages = value.pages;
        productTotal = value.total;
        search = wanted;
      });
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
  Future<void> load() =>
      Future.wait([detail(), catalog(reset: true), selected(reset: true)]);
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

  @override
  void dispose() {
    disposed = true;
    epoch++;
    auth.removeListener(sessionChanged);
    super.dispose();
  }
}
