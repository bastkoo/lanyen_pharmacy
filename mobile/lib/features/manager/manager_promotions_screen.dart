// manager_promotions_screen.dart — Danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/brand_logo_button.dart';
import '../../models/manager_promotion.dart';
import '../../models/manager_dashboard.dart';
import '../auth/auth_controller.dart';
import 'manager_promotions_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet; giữ nguyên các slot và chú thích màu hiện có.
class PromotionColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  PromotionColors._();
  // Nền các trang chương trình khuyến mãi.
  static const background = AppColors.background;
  // Bề mặt thẻ và bảng cấu hình.
  static const surface = AppColors.surface;
  // Tiêu đề và tên thuốc.
  static const title = AppColors.textPrimary;
  // Chú thích, khoảng ngày và đơn vị tồn.
  static const caption = AppColors.textSecondary;
  // Đường viền các vùng nội dung.
  static const border = AppColors.border;
  // Nhãn chương trình đang diễn ra và thao tác chính.
  static const active = AppColors.primaryDark;
  // Nền nhãn chương trình đang diễn ra.
  static const activeBackground = AppColors.primaryLight;
  // Nhãn chương trình sắp diễn ra hoặc lô cần theo dõi.
  static const upcoming = AppColors.warning;
  // Nền nhãn chương trình sắp diễn ra.
  static const upcomingBackground = AppColors.warningBackground;
  // Nhãn chương trình đã kết thúc.
  static const ended = AppColors.textSecondary;
  // Nền nhãn chương trình đã kết thúc.
  static const endedBackground = AppColors.background;
  // Nền khung ảnh thuốc.
  static const imageBackground = AppColors.background;
  // Biểu tượng ảnh chưa khả dụng.
  static const imagePlaceholder = AppColors.textSecondary;
  // Thông báo lỗi và input không hợp lệ.
  static const error = AppColors.error;
  // Tiến trình đọc và ghi dữ liệu.
  static const progress = AppColors.primary;
  // Nền thanh tiêu đề.
  static const headerBackground = AppColors.appBarBackground;
  // Nội dung thanh tiêu đề.
  static const headerText = AppColors.appBarForeground;
  // Nền khung tóm tắt đầu trang khuyến mãi.
  static const heroBackground = AppColors.primaryLight;
  // Biểu tượng trong khung tóm tắt đầu trang.
  static const heroIcon = AppColors.primaryDark;
  // Viền nhấn thẻ thuốc sắp hết hạn trong khoảng 5 tháng.
  static const nearExpiryAccent = AppColors.primary;
  // Nền hộp thông báo sản phẩm sắp hết hạn.
  static const nearExpiryBackground = AppColors.warningBackground;
  // Chữ và biểu tượng thông báo sản phẩm sắp hết hạn.
  static const nearExpiryForeground = AppColors.warning;
  // Nền nhãn tổng sản phẩm còn hạn sử dụng.
  static const usableStockBackground = AppColors.primaryLight;
  // Chữ nhãn tổng sản phẩm còn hạn sử dụng.
  static const usableStockText = AppColors.primaryDark;
  // Nền nhãn khi thuốc không còn tồn còn hạn.
  static const emptyStockBackground = AppColors.warningBackground;
  // Chữ nhãn khi thuốc không còn tồn còn hạn.
  static const emptyStockText = AppColors.warning;
  // Nền thanh chuyển chế độ Chọn thuốc và Đã chọn.
  static const tabTrack = AppColors.surface;
  // Nền mục đang chọn trên thanh chuyển chế độ.
  static const tabActiveBackground = AppColors.primaryLight;
  // Chữ mục đang chọn trên thanh chuyển chế độ.
  static const tabActiveText = AppColors.primaryDark;
  // Chữ mục chưa chọn trên thanh chuyển chế độ.
  static const tabInactiveText = AppColors.textSecondary;
  // Nền nhãn mức giảm giá của thuốc đã áp dụng.
  static const discountBackground = AppColors.primaryLight;
  // Chữ nhãn mức giảm giá của thuốc đã áp dụng.
  static const discountText = AppColors.primaryDark;
  // Nền dải hiển thị khoảng ngày chương trình.
  static const dateBackground = AppColors.background;
  // Biểu tượng điều hướng sang chi tiết chương trình.
  static const chevron = AppColors.textSecondary;
  // Nền nút xóa khi vuốt ngang thẻ thuốc đã chọn.
  static const deleteActionBackground = AppColors.errorBackground;
  // Chữ và biểu tượng nút xóa khi vuốt ngang thẻ thuốc đã chọn.
  static const deleteActionForeground = AppColors.error;
}

/// _c: Ánh xạ slot màu màn hình theo Theme hiện tại.
Color _c(BuildContext context, Color value) =>
    // Màu này thể hiện thành phần giao diện này.
    AppColors.resolve(context, value);
const _round = ButtonStyle(
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
  ),
);

/// _padding: Tính khoảng đệm theo chiều rộng khả dụng của màn hình.
EdgeInsets _padding(BuildContext context) => EdgeInsets.symmetric(
  horizontal: ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(
    20.0,
    double.infinity,
  ),
  vertical: 24,
);

/// Thành phần ManagerPromotionsScreen dùng cho danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
class ManagerPromotionsScreen extends StatefulWidget {
  /// Khởi tạo ManagerPromotionsScreen với các dữ liệu và phụ thuộc được truyền vào.
  const ManagerPromotionsScreen({super.key, required this.auth});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<ManagerPromotionsScreen> createState() =>
      _ManagerPromotionsScreenState();
}

/// Trạng thái và vòng đời của widget ManagerPromotionsScreen.
class _ManagerPromotionsScreenState extends State<ManagerPromotionsScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final controller = ManagerPromotionsController(widget.auth);
  final listSearch = TextEditingController();
  String statusFilter = '';
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller.list(reset: true);
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    listSearch.dispose();
    controller.dispose();
    super.dispose();
  }

  /// open: Mở trang, sheet hoặc liên kết của đối tượng được chọn.
  Future<void> open(ManagerPromotion program) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ManagerPromotionDetailScreen(auth: widget.auth, id: program.id),
      ),
    );
    if (mounted) controller.list(reset: true);
  }

  /// create: Tạo đơn hoặc chương trình theo dữ liệu đã được xác nhận.
  Future<void> create() async {
    final program = await _programForm(context, controller);
    if (!mounted) return;
    await controller.list(reset: true);
    if (program != null && mounted) await open(program);
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.active) return const SizedBox.shrink();
      return Scaffold(
        // Nền các trang chương trình khuyến mãi.
        backgroundColor: _c(context, PromotionColors.background),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: const BrandLogoButton(),
          title: const Text('Khuyến mãi'),
          // Nền thanh tiêu đề.
          backgroundColor: AppColors.resolveHeader(
            context,
            // Nền thanh tiêu đề.
            PromotionColors.headerBackground,
          ),
          // Nội dung thanh tiêu đề.
          foregroundColor: AppColors.resolveHeader(
            context,
            // Nội dung thanh tiêu đề.
            PromotionColors.headerText,
          ),
          actions: [
            IconButton(
              tooltip: 'Tạo chương trình khuyến mãi',
              onPressed: controller.writing ? null : create,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => controller.list(reset: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: _padding(context),
            children: [
              _PromotionsHeader(programs: controller.programs),
              const SizedBox(height: 16),
              if (controller.programs.isNotEmpty) ...[
                TextField(
                  controller: listSearch,
                  maxLength: 255,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Tìm tên chương trình',
                    counterText: '',
                    filled: true,
                    // Bề mặt thẻ và bảng cấu hình.
                    fillColor: _c(context, PromotionColors.surface),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: listSearch.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Xóa từ khóa',
                            onPressed: () => setState(() => listSearch.clear()),
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in const {
                        '': 'Tất cả',
                        'active': 'Đang diễn ra',
                        'upcoming': 'Sắp diễn ra',
                        'ended': 'Đã kết thúc',
                      }.entries) ...[
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: statusFilter == entry.key,
                          onSelected: (_) =>
                              setState(() => statusFilter = entry.key),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _RequestState(
                controller: controller,
                name: 'list',
                onRetry: () =>
                    controller.list(reset: controller.programs.isEmpty),
              ),
              if (controller.programs.isEmpty &&
                  !controller.loading.contains('list') &&
                  controller.errors['list'] == null)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Note('Chưa có chương trình khuyến mãi.'),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: _round,
                        onPressed: create,
                        icon: const Icon(Icons.add),
                        label: const Text('Tạo chương trình đầu tiên'),
                      ),
                    ],
                  ),
                ),
              Builder(
                builder: (context) {
                  final term = listSearch.text.trim().toLowerCase();
                  final filtered = controller.programs.where((program) {
                    final matchName =
                        term.isEmpty ||
                        program.name.toLowerCase().contains(term);
                    final matchStatus =
                        statusFilter.isEmpty || program.status == statusFilter;
                    return matchName && matchStatus;
                  }).toList();
                  if (controller.programs.isNotEmpty && filtered.isEmpty) {
                    return _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _Note(
                            'Không có chương trình phù hợp với bộ lọc.',
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            style: _round,
                            onPressed: () => setState(() {
                              listSearch.clear();
                              statusFilter = '';
                            }),
                            child: const Text('Xóa bộ lọc'),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final program in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _Card(
                            onTap: () => open(program),
                            accentColor: program.status == 'active'
                                // Viền nhấn thẻ thuốc sắp hết hạn trong khoảng 5 tháng.
                                ? PromotionColors.nearExpiryAccent
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: _Status(program: program),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: _c(
                                        context,
                                        // Biểu tượng điều hướng sang chi tiết chương trình.
                                        PromotionColors.chevron,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _Title(program.name, small: true),
                                const SizedBox(height: 12),
                                _Dates(program: program),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (controller.programPage < controller.programPages)
                OutlinedButton(
                  style: _round,
                  onPressed: controller.loading.contains('list')
                      ? null
                      : () => controller.list(),
                  child: const Text('Tải thêm chương trình'),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Thành phần ManagerPromotionDetailScreen dùng cho danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
class ManagerPromotionDetailScreen extends StatefulWidget {
  /// Khởi tạo ManagerPromotionDetailScreen với các dữ liệu và phụ thuộc được truyền vào.
  const ManagerPromotionDetailScreen({
    super.key,
    required this.auth,
    required this.id,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final int id;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<ManagerPromotionDetailScreen> createState() =>
      _ManagerPromotionDetailScreenState();
}

/// Trạng thái và vòng đời của widget ManagerPromotionDetailScreen.
class _ManagerPromotionDetailScreenState
    extends State<ManagerPromotionDetailScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final controller = ManagerPromotionsController(
    widget.auth,
    id: widget.id,
  );
  final search = TextEditingController();
  final activeSwipe = ValueNotifier<int?>(null);
  bool selected = false;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller.load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    search.dispose();
    activeSwipe.dispose();
    controller.dispose();
    super.dispose();
  }

  /// configure: Mở sheet nhập cấu hình ưu đãi cho thuốc được chọn.
  Future<void> configure(PromotionProduct item) async {
    if (!selected && item.usable <= 0) return;
    final target = await controller.configuration(item);
    if (!mounted || target == null) return;
    if (!target.$2 && target.$1.usable <= 0) return;
    controller.errors.remove('save');
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => _ProductForm(
        controller: controller,
        product: target.$1,
        updating: target.$2,
        barcodeOverride: controller.barcodes[target.$1.id],
      ),
    );
  }

  /// remove: Xác nhận và xóa thuốc khỏi chương trình khuyến mãi.
  Future<void> remove(PromotionProduct item) async {
    final confirmed = await _confirmRemoveProduct(context, item.name);
    if (!confirmed || !mounted) return;
    final ok = await controller.deleteItem(item);
    if (!mounted || !ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã xóa ${item.name} khỏi chương trình.')),
    );
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.active) return const SizedBox.shrink();
      final program = controller.program;
      final busy =
          controller.writing || controller.loading.contains('configuration');
      return PopScope(
        canPop: !controller.writing,
        child: Scaffold(
          // Nền các trang chương trình khuyến mãi.
          backgroundColor: _c(context, PromotionColors.background),
          appBar: AppBar(
            title: const Text('Cấu hình khuyến mãi'),
            // Nền thanh tiêu đề.
            backgroundColor: AppColors.resolveHeader(
              context,
              // Nền thanh tiêu đề.
              PromotionColors.headerBackground,
            ),
            // Nội dung thanh tiêu đề.
            foregroundColor: AppColors.resolveHeader(
              context,
              // Nội dung thanh tiêu đề.
              PromotionColors.headerText,
            ),
            actions: [
              IconButton(
                tooltip: 'Tải lại chương trình',
                onPressed: busy ? null : controller.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: controller.load,
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification &&
                      activeSwipe.value != null) {
                    activeSwipe.value = null;
                  }
                  return false;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: _padding(context),
                  children: [
                    _RequestState(
                      controller: controller,
                      name: 'detail',
                      onRetry: controller.detail,
                    ),
                    if (program != null) ...[
                      _Card(
                        accentColor: program.status == 'active'
                            // Viền nhấn thẻ thuốc sắp hết hạn trong khoảng 5 tháng.
                            ? PromotionColors.nearExpiryAccent
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _Status(program: program),
                            ),
                            const SizedBox(height: 12),
                            _Title(program.name, small: true),
                            const SizedBox(height: 12),
                            _Dates(program: program),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              style: _round,
                              onPressed: busy
                                  ? null
                                  : () => _programForm(
                                      context,
                                      controller,
                                      existing: program,
                                    ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Sửa thông tin chương trình'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _TabSwitch(
                        selected: selected,
                        chosenTotal: controller.chosenTotal,
                        busy: busy,
                        onSelect: (value) => setState(() => selected = value),
                      ),
                      const SizedBox(height: 16),
                      _Title(
                        selected
                            ? 'Thuốc trong chương trình'
                            : 'Chọn thuốc khuyến mãi',
                        small: true,
                      ),
                      const SizedBox(height: 6),
                      _Note(
                        selected
                            ? 'Mức giảm, số lượng áp dụng của từng thuốc. Vuốt sang trái để hiện nút xóa.'
                            : 'Ưu tiên thuốc còn hạn trong khoảng 5 tháng. Nhấn dấu cộng để cấu hình.',
                      ),
                      const SizedBox(height: 14),
                      if (!selected) ...[
                        TextField(
                          controller: search,
                          maxLength: 255,
                          textInputAction: TextInputAction.search,
                          enabled: !busy,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (value) => controller.catalog(
                            reset: true,
                            query: value.trim(),
                          ),
                          decoration: InputDecoration(
                            labelText: 'Tên thuốc / mã thuốc',
                            counterText: '',
                            filled: true,
                            // Bề mặt thẻ và bảng cấu hình.
                            fillColor: _c(context, PromotionColors.surface),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (search.text.isNotEmpty)
                                  IconButton(
                                    tooltip: 'Xóa từ khóa',
                                    onPressed: busy
                                        ? null
                                        : () {
                                            setState(() => search.clear());
                                            controller.catalog(
                                              reset: true,
                                              query: '',
                                            );
                                          },
                                    icon: const Icon(Icons.clear),
                                  ),
                                IconButton(
                                  tooltip: 'Tìm thuốc',
                                  onPressed:
                                      busy ||
                                          controller.loading.contains('catalog')
                                      ? null
                                      : () => controller.catalog(
                                          reset: true,
                                          query: search.text.trim(),
                                        ),
                                  icon: const Icon(Icons.arrow_forward),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      _RequestState(
                        controller: controller,
                        name: selected ? 'chosen' : 'catalog',
                        onRetry: () => selected
                            ? controller.selected(reset: true)
                            : controller.catalog(reset: true),
                      ),
                      _RequestState(
                        controller: controller,
                        name: 'configuration',
                      ),
                      if (selected)
                        _RequestState(controller: controller, name: 'save'),
                      if ((selected ? controller.chosen : controller.products)
                              .isEmpty &&
                          !controller.loading.contains(
                            selected ? 'chosen' : 'catalog',
                          ))
                        _Card(
                          child: _Note(
                            selected
                                ? 'Chưa có thuốc trong chương trình. Chuyển sang Chọn thuốc để thêm.'
                                : 'Không có thuốc phù hợp. Hãy thử tìm tên hoặc mã khác.',
                          ),
                        ),
                      for (final item
                          in selected ? controller.chosen : controller.products)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: selected
                              ? _SwipeRevealDelete(
                                  key: ValueKey('promotion-swipe-${item.id}'),
                                  itemId: item.id,
                                  activeSwipe: activeSwipe,
                                  deleteButtonKey: ValueKey(
                                    'promotion-delete-${item.id}',
                                  ),
                                  productName: item.name,
                                  busy: busy,
                                  onDelete: () => remove(item),
                                  child: _PromotionProductCard(
                                    item: item,
                                    selected: true,
                                    busy: busy,
                                    barcodeOverride:
                                        controller.barcodes[item.id],
                                    onConfigure: () => configure(item),
                                  ),
                                )
                              : _PromotionProductCard(
                                  item: item,
                                  selected: false,
                                  busy: busy,
                                  barcodeOverride: controller.barcodes[item.id],
                                  onConfigure: () => configure(item),
                                ),
                        ),
                      if (selected
                          ? controller.chosenPage < controller.chosenPages
                          : controller.productPage < controller.productPages)
                        OutlinedButton(
                          style: _round,
                          onPressed:
                              controller.loading.contains(
                                selected ? 'chosen' : 'catalog',
                              )
                              ? null
                              : () => selected
                                    ? controller.selected()
                                    : controller.catalog(),
                          child: const Text('Tải thêm thuốc'),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// _programForm: Mở biểu mẫu tạo hoặc chỉnh sửa chương trình khuyến mãi.
Future<ManagerPromotion?> _programForm(
  BuildContext context,
  ManagerPromotionsController controller, {
  ManagerPromotion? existing,
}) {
  controller.errors.remove('save');
  return showModalBottomSheet<ManagerPromotion>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _ProgramForm(controller: controller, existing: existing),
  );
}

/// Biểu mẫu nhập tên và thời gian chương trình khuyến mãi.
class _ProgramForm extends StatefulWidget {
  /// Khởi tạo _ProgramForm với các dữ liệu và phụ thuộc được truyền vào.
  const _ProgramForm({required this.controller, this.existing});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerPromotionsController controller;
  final ManagerPromotion? existing;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_ProgramForm> createState() => _ProgramFormState();
}

/// Trạng thái và vòng đời của widget ProgramForm.
class _ProgramFormState extends State<_ProgramForm> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final name = TextEditingController(text: widget.existing?.name ?? '');
  late DateTime start =
      widget.existing?.start ??
      DateTime.now().toUtc().add(const Duration(hours: 7));
  late DateTime end = widget.existing?.end ?? start;
  final form = GlobalKey<FormState>();
  String? error;
  bool uncertain = false;
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  /// pick: Chọn giá trị ngày hoặc mục cấu hình của biểu mẫu hiện tại.
  Future<void> pick(bool first) async {
    final value = await showDatePicker(
      context: context,
      initialDate: first ? start : end,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) {
      setState(() {
        if (first) {
          start = value;
        } else {
          end = value;
        }
      });
    }
  }

  /// save: Kiểm tra dữ liệu và lưu thay đổi, đồng thời quản lý trạng thái chờ và lỗi.
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (promotionIso(end).compareTo(promotionIso(start)) < 0) {
      setState(() => error = 'Ngày kết thúc phải từ ngày bắt đầu trở đi.');
      return;
    }
    final result = await widget.controller.saveProgram({
      'TenChuongTrinh': name.text.trim(),
      'NgayBatDau': promotionIso(start),
      'NgayKetThuc': promotionIso(end),
    }, existing: widget.existing);
    if (!mounted) return;
    if (result != null) {
      Navigator.pop(context, result);
    } else {
      setState(() => uncertain = true);
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (!widget.controller.active) return const SizedBox.shrink();
      final busy = widget.controller.writing;
      return PopScope(
        canPop: !busy,
        child: _Sheet(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetTitle(
                  title: widget.existing == null
                      ? 'Tạo chương trình khuyến mãi'
                      : 'Sửa chương trình khuyến mãi',
                  busy: busy,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  enabled: !busy && !uncertain,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Tên chương trình',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nhập tên chương trình.'
                      : null,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: _round,
                  onPressed: busy || uncertain ? null : () => pick(true),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Bắt đầu: ${managerDateLabel(start)}'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: _round,
                  onPressed: busy || uncertain ? null : () => pick(false),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text('Kết thúc: ${managerDateLabel(end)}'),
                ),
                const SizedBox(height: 16),
                if (error != null) _Error(error!),
                if (widget.controller.errors['save'] != null)
                  _Error(widget.controller.errors['save']!),
                if (uncertain)
                  const _Note(
                    'Chưa xác nhận được kết quả lưu. Đóng bảng và kiểm tra lại chương trình trước khi gửi tiếp.',
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  style: _round,
                  onPressed: busy || uncertain ? null : save,
                  child: Text(busy ? 'Đang lưu…' : 'Lưu chương trình'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Biểu mẫu nhập loại giảm, mức giảm và số lượng khuyến mãi của thuốc.
class _ProductForm extends StatefulWidget {
  /// Khởi tạo _ProductForm với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductForm({
    required this.controller,
    required this.product,
    required this.updating,
    this.barcodeOverride,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerPromotionsController controller;
  final PromotionProduct product;
  final bool updating;
  final String? barcodeOverride;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_ProductForm> createState() => _ProductFormState();
}

/// Trạng thái và vòng đời của widget ProductForm.
class _ProductFormState extends State<_ProductForm> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late bool percent = widget.product.percent ?? false;
  late final discount = TextEditingController(
    text: widget.product.discount?.replaceFirst(RegExp(r'\.00$'), '') ?? '',
  );
  late final quota = TextEditingController(
    text: widget.product.quota == null ? '' : '${widget.product.quota}',
  );
  final form = GlobalKey<FormState>();
  bool uncertain = false;
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    discount.dispose();
    quota.dispose();
    super.dispose();
  }

  /// save: Kiểm tra dữ liệu và lưu thay đổi, đồng thời quản lý trạng thái chờ và lỗi.
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final ok = await widget.controller.saveItem(widget.product, {
      'LoaiGiamGia': percent,
      'GiaTriGiam': num.parse(discount.text.trim().replaceAll(',', '.')),
      'SoLuong': int.parse(quota.text.trim()),
    }, updating: widget.updating);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => uncertain = true);
    }
  }

  /// removeFromPromotion: Xác nhận và xóa thuốc đang chỉnh sửa khỏi chương trình.
  Future<void> removeFromPromotion() async {
    final confirmed = await _confirmRemoveProduct(context, widget.product.name);
    if (!confirmed || !mounted) return;
    final ok = await widget.controller.deleteItem(widget.product);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => uncertain = true);
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách chương trình, cấu hình thuốc giảm giá và các biểu mẫu dạng sheet.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (!widget.controller.active) return const SizedBox.shrink();
      final busy = widget.controller.writing;
      return PopScope(
        canPop: !busy,
        child: _Sheet(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetTitle(
                  title: widget.updating
                      ? 'Chỉnh cấu hình thuốc'
                      : 'Thêm thuốc khuyến mãi',
                  busy: busy,
                ),
                const SizedBox(height: 20),
                _DrugInfo(
                  product: widget.product,
                  barcodeOverride: widget.barcodeOverride,
                ),
                const SizedBox(height: 24),
                const _Title('Hình thức giảm giá', small: true),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Giảm trực tiếp'),
                      selected: !percent,
                      onSelected: busy || uncertain
                          ? null
                          : (_) => setState(() => percent = false),
                    ),
                    ChoiceChip(
                      label: const Text('Giảm phần trăm'),
                      selected: percent,
                      onSelected: busy || uncertain
                          ? null
                          : (_) => setState(() => percent = true),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: discount,
                  enabled: !busy && !uncertain,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: percent
                        ? 'Phần trăm giảm (%)'
                        : 'Số tiền giảm (VND)',
                    helperText: percent
                        ? 'Số nguyên từ 1 đến 100.'
                        : 'Tối đa 2 chữ số sau dấu thập phân.',
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim().replaceAll(',', '.');
                    if (percent) {
                      final amount = int.tryParse(text);
                      return amount == null || amount < 1 || amount > 100
                          ? 'Nhập số nguyên từ 1 đến 100.'
                          : null;
                    }
                    return !RegExp(r'^(0|[1-9]\d{0,9})(\.\d{1,2})?$')
                            .hasMatch(text)
                        ? 'Nhập số tiền không âm, tối đa 2 số thập phân.'
                        : null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: quota,
                  enabled: !busy && !uncertain,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số lượng khuyến mãi',
                    hintText: 'Ví dụ: 50',
                    helperText:
                        'Số lượng còn áp dụng; nhập 0 khi chưa mở số lượng.',
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                  ),
                  validator: (value) {
                    final quantity = int.tryParse((value ?? '').trim());
                    return quantity == null ||
                            quantity < 0 ||
                            quantity > 2147483647
                        ? 'Nhập số nguyên từ 0 đến 2147483647.'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                const _Note(
                  'Tồn còn hạn được kiểm tra theo ngày hiện hành của hệ thống. Đây là thông tin kho, không phải số lượng khuyến mãi đã lưu.',
                ),
                if (widget.controller.errors['save'] != null)
                  _Error(widget.controller.errors['save']!),
                if (uncertain)
                  const _Note(
                    'Chưa xác nhận kết quả lưu. Đóng bảng, tải lại danh sách và kiểm tra cấu hình trước khi gửi tiếp.',
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  style: _round,
                  onPressed: busy || uncertain ? null : save,
                  child: Text(busy ? 'Đang lưu…' : 'Lưu cấu hình khuyến mãi'),
                ),
                if (widget.updating) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: _round,
                    onPressed: busy || uncertain ? null : removeFromPromotion,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: _c(
                        context,
                        // Chữ và biểu tượng nút xóa khi vuốt ngang thẻ thuốc đã chọn.
                        PromotionColors.deleteActionForeground,
                      ),
                    ),
                    label: Text(
                      'Xóa khỏi chương trình',
                      style: TextStyle(
                        color: _c(
                          context,
                          // Chữ và biểu tượng nút xóa khi vuốt ngang thẻ thuốc đã chọn.
                          PromotionColors.deleteActionForeground,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Hình ảnh và thông tin thuốc khi cấu hình ưu đãi.
class _DrugInfo extends StatelessWidget {
  /// Khởi tạo _DrugInfo với các dữ liệu và phụ thuộc được truyền vào.
  const _DrugInfo({required this.product, this.barcodeOverride});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final PromotionProduct product;
  final String? barcodeOverride;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hình ảnh và thông tin thuốc khi cấu hình ưu đãi.
  @override
  Widget build(BuildContext context) {
    final nearNotice = product.nearExpiryNotice;
    final rawBarcode = product.barcode.isNotEmpty
        ? product.barcode
        : (barcodeOverride ?? '').trim();
    final barcodeText = rawBarcode.isEmpty ? 'Chưa có' : rawBarcode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              height: 68,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                // Nền khung ảnh thuốc.
                color: _c(context, PromotionColors.imageBackground),
                borderRadius: BorderRadius.circular(12),
                // Đường viền các vùng nội dung.
                border: Border.all(color: _c(context, PromotionColors.border)),
              ),
              child: Uri.tryParse(product.image)?.scheme == 'https'
                  ? Image.network(
                      product.image,
                      fit: BoxFit.contain,
                      semanticLabel: 'Ảnh ${product.name}',
                      errorBuilder: (_, _, _) => Icon(
                        Icons.medication_outlined,
                        // Biểu tượng ảnh chưa khả dụng.
                        color: _c(context, PromotionColors.imagePlaceholder),
                      ),
                    )
                  : Icon(
                      Icons.medication_outlined,
                      // Biểu tượng ảnh chưa khả dụng.
                      color: _c(context, PromotionColors.imagePlaceholder),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      // Tiêu đề và tên thuốc.
                      color: _c(context, PromotionColors.title),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _Note('Mã vạch: $barcodeText'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _c(
              context,
              product.usable > 0
                  // Nền nhãn tổng sản phẩm còn hạn sử dụng.
                  ? PromotionColors.usableStockBackground
                  // Nền nhãn khi thuốc không còn tồn còn hạn.
                  : PromotionColors.emptyStockBackground,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Tổng còn lại (còn hạn): ${promotionCountLabel(product.usable)} sản phẩm',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _c(
                context,
                product.usable > 0
                    // Chữ nhãn tổng sản phẩm còn hạn sử dụng.
                    ? PromotionColors.usableStockText
                    // Chữ nhãn khi thuốc không còn tồn còn hạn.
                    : PromotionColors.emptyStockText,
              ),
            ),
          ),
        ),
        if (nearNotice != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              // Nền hộp thông báo sản phẩm sắp hết hạn.
              color: _c(context, PromotionColors.nearExpiryBackground),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    // Chữ và biểu tượng thông báo sản phẩm sắp hết hạn.
                    color: _c(context, PromotionColors.nearExpiryForeground),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nearNotice,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      // Chữ và biểu tượng thông báo sản phẩm sắp hết hạn.
                      color: _c(context, PromotionColors.nearExpiryForeground),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Khung tóm tắt đầu trang danh sách chương trình khuyến mãi.
class _PromotionsHeader extends StatelessWidget {
  /// Khởi tạo _PromotionsHeader với danh sách chương trình đang tải.
  const _PromotionsHeader({required this.programs});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<ManagerPromotion> programs;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng khung tóm tắt đầu trang khuyến mãi.
  @override
  Widget build(BuildContext context) {
    final activeCount = programs.where((p) => p.status == 'active').length;
    final upcomingCount = programs.where((p) => p.status == 'upcoming').length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // Nền khung tóm tắt đầu trang khuyến mãi.
        color: _c(context, PromotionColors.heroBackground),
        borderRadius: BorderRadius.circular(16),
        // Đường viền các vùng nội dung.
        border: Border.all(color: _c(context, PromotionColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  // Bề mặt thẻ và bảng cấu hình.
                  color: _c(context, PromotionColors.surface),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.local_offer_outlined,
                  // Biểu tượng trong khung tóm tắt đầu trang.
                  color: _c(context, PromotionColors.heroIcon),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Title('Ưu đãi tại nhà thuốc', small: true),
                    SizedBox(height: 4),
                    _Note(
                      'Theo dõi thời gian và cấu hình thuốc trong từng chương trình.',
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (programs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _SummaryChip(
                  label: '$activeCount đang diễn ra',
                  // Nhãn chương trình đang diễn ra và thao tác chính.
                  foreground: PromotionColors.active,
                  // Bề mặt thẻ và bảng cấu hình.
                  background: PromotionColors.surface,
                ),
                if (upcomingCount > 0)
                  _SummaryChip(
                    label: '$upcomingCount sắp diễn ra',
                    // Nhãn chương trình sắp diễn ra hoặc lô cần theo dõi.
                    foreground: PromotionColors.upcoming,
                    // Bề mặt thẻ và bảng cấu hình.
                    background: PromotionColors.surface,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Nhãn đếm trạng thái gọn trong phần đầu trang khuyến mãi.
class _SummaryChip extends StatelessWidget {
  /// Khởi tạo _SummaryChip với nhãn và cặp màu tương ứng.
  const _SummaryChip({
    required this.label,
    required this.foreground,
    required this.background,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final Color foreground, background;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng nhãn đếm trạng thái.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: _c(context, background),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _c(context, foreground),
      ),
    ),
  );
}

/// Thanh chuyển chế độ Chọn thuốc và Đã chọn trong chi tiết chương trình.
class _TabSwitch extends StatelessWidget {
  /// Khởi tạo _TabSwitch với trạng thái hiện hành và callback đổi tab.
  const _TabSwitch({
    required this.selected,
    required this.chosenTotal,
    required this.busy,
    required this.onSelect,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final bool selected, busy;
  final int chosenTotal;
  final ValueChanged<bool> onSelect;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng thanh chuyển chế độ dạng pill gọn gàng.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      // Nền thanh chuyển chế độ Chọn thuốc và Đã chọn.
      color: _c(context, PromotionColors.tabTrack),
      borderRadius: BorderRadius.circular(14),
      // Đường viền các vùng nội dung.
      border: Border.all(color: _c(context, PromotionColors.border)),
    ),
    child: Row(
      children: [
        Expanded(
          child: _TabButton(
            label: 'Chọn thuốc',
            active: !selected,
            onTap: busy ? null : () => onSelect(false),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _TabButton(
            label: 'Đã chọn ($chosenTotal)',
            active: selected,
            onTap: busy ? null : () => onSelect(true),
          ),
        ),
      ],
    ),
  );
}

/// Nút chọn một chế độ trên thanh chuyển chế độ.
class _TabButton extends StatelessWidget {
  /// Khởi tạo _TabButton với nhãn, trạng thái chọn và thao tác nhấn.
  const _TabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final bool active;
  final VoidCallback? onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng nút chế độ với vùng chạm chuẩn tối thiểu 44px.
  @override
  Widget build(BuildContext context) => Material(
    color: active
        // Nền mục đang chọn trên thanh chuyển chế độ.
        ? _c(context, PromotionColors.tabActiveBackground)
        : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: _c(
                  context,
                  active
                      // Chữ mục đang chọn trên thanh chuyển chế độ.
                      ? PromotionColors.tabActiveText
                      // Chữ mục chưa chọn trên thanh chuyển chế độ.
                      : PromotionColors.tabInactiveText,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Nhãn phân biệt trạng thái chương trình.
class _Status extends StatelessWidget {
  /// Khởi tạo _Status với các dữ liệu và phụ thuộc được truyền vào.
  const _Status({required this.program});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerPromotion program;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Nhãn phân biệt trạng thái chương trình.
  @override
  Widget build(BuildContext context) {
    final foreground = switch (program.status) {
      // Nhãn chương trình đang diễn ra và thao tác chính.
      'active' => PromotionColors.active,
      // Nhãn chương trình sắp diễn ra hoặc lô cần theo dõi.
      'upcoming' => PromotionColors.upcoming,
      // Nhãn chương trình đã kết thúc.
      _ => PromotionColors.ended,
    };
    final background = switch (program.status) {
      // Nền nhãn chương trình đang diễn ra.
      'active' => PromotionColors.activeBackground,
      // Nền nhãn chương trình sắp diễn ra.
      'upcoming' => PromotionColors.upcomingBackground,
      // Nền nhãn chương trình đã kết thúc.
      _ => PromotionColors.endedBackground,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _c(context, background),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (program.status) {
              'active' => Icons.play_circle_outline,
              'upcoming' => Icons.schedule,
              _ => Icons.event_busy_outlined,
            },
            size: 18,
            color: _c(context, foreground),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              program.statusLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _c(context, foreground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Khoảng thời gian bắt đầu và kết thúc chương trình.
class _Dates extends StatelessWidget {
  /// Khởi tạo _Dates với các dữ liệu và phụ thuộc được truyền vào.
  const _Dates({required this.program});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerPromotion program;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khoảng thời gian bắt đầu và kết thúc chương trình.
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      // Nền dải hiển thị khoảng ngày chương trình.
      color: _c(context, PromotionColors.dateBackground),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Wrap(
      spacing: 16,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _DateItem(
          icon: Icons.calendar_today_outlined,
          label: 'Bắt đầu: ${managerDateLabel(program.start)}',
        ),
        _DateItem(
          icon: Icons.event_available_outlined,
          label: 'Kết thúc: ${managerDateLabel(program.end)}',
        ),
      ],
    ),
  );
}

/// Một mốc ngày kèm biểu tượng nhỏ.
class _DateItem extends StatelessWidget {
  /// Khởi tạo _DateItem với biểu tượng và nhãn ngày.
  const _DateItem({required this.icon, required this.label});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final String label;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng dòng ngày kèm biểu tượng.
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      // Chú thích, khoảng ngày và đơn vị tồn.
      Icon(icon, size: 15, color: _c(context, PromotionColors.caption)),
      const SizedBox(width: 6),
      Flexible(child: _Note(label)),
    ],
  );
}

/// Bề mặt thẻ thông tin và thao tác liên quan.
class _Card extends StatelessWidget {
  /// Khởi tạo _Card với các dữ liệu và phụ thuộc được truyền vào.
  const _Card({required this.child, this.onTap, this.accentColor});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Widget child;
  final VoidCallback? onTap;
  final Color? accentColor;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Bề mặt thẻ thông tin và thao tác liên quan.
  @override
  Widget build(BuildContext context) => Material(
    // Bề mặt thẻ và bảng cấu hình.
    color: _c(context, PromotionColors.surface),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      // Đường viền các vùng nội dung.
      side: BorderSide(color: _c(context, PromotionColors.border)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: accentColor == null
            ? const BoxDecoration()
            : BoxDecoration(
                border: Border(
                  left: BorderSide(color: _c(context, accentColor!), width: 4),
                ),
              ),
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
}

/// Tiêu đề dùng trong các thẻ và biểu mẫu.
class _Title extends StatelessWidget {
  /// Khởi tạo _Title với các dữ liệu và phụ thuộc được truyền vào.
  const _Title(this.text, {this.small = false});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  final bool small;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề dùng trong các thẻ và biểu mẫu.
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: small ? 20 : 24,
        height: 1.4,
        fontWeight: FontWeight.w600,
        // Tiêu đề và tên thuốc.
        color: _c(context, PromotionColors.title),
      ),
    ),
  );
}

/// Chú thích hỗ trợ người dùng trong luồng thao tác.
class _Note extends StatelessWidget {
  /// Khởi tạo _Note với các dữ liệu và phụ thuộc được truyền vào.
  const _Note(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chú thích hỗ trợ người dùng trong luồng thao tác.
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.5,
      // Chú thích, khoảng ngày và đơn vị tồn.
      color: _c(context, PromotionColors.caption),
    ),
  );
}

/// Thông báo lỗi và thao tác thử lại.
class _Error extends StatelessWidget {
  /// Khởi tạo _Error với các dữ liệu và phụ thuộc được truyền vào.
  const _Error(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông báo lỗi và thao tác thử lại.
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        // Thông báo lỗi và input không hợp lệ.
        style: TextStyle(color: _c(context, PromotionColors.error)),
      ),
    ),
  );
}

/// Trạng thái tải, trống hoặc lỗi của yêu cầu dữ liệu.
class _RequestState extends StatelessWidget {
  /// Khởi tạo _RequestState với các dữ liệu và phụ thuộc được truyền vào.
  const _RequestState({
    required this.controller,
    required this.name,
    this.onRetry,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerPromotionsController controller;
  final String name;
  final VoidCallback? onRetry;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Trạng thái tải, trống hoặc lỗi của yêu cầu dữ liệu.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (controller.loading.contains(name)) ...[
        // Tiến trình đọc và ghi dữ liệu.
        LinearProgressIndicator(color: _c(context, PromotionColors.progress)),
        const SizedBox(height: 12),
      ],
      if (controller.errors[name] != null) ...[
        _Error(controller.errors[name]!),
        if (onRetry != null)
          TextButton(onPressed: () => onRetry!(), child: const Text('Tải lại')),
      ],
    ],
  );
}

/// Khung sheet có giới hạn kích thước và hỗ trợ cuộn.
class _Sheet extends StatelessWidget {
  /// Khởi tạo _Sheet với các dữ liệu và phụ thuộc được truyền vào.
  const _Sheet({required this.child});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung sheet có giới hạn kích thước và hỗ trợ cuộn.
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .9,
    ),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: child,
    ),
  );
}

/// Tiêu đề cùng thao tác đóng của sheet.
class _SheetTitle extends StatelessWidget {
  /// Khởi tạo _SheetTitle với các dữ liệu và phụ thuộc được truyền vào.
  const _SheetTitle({required this.title, required this.busy});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title;
  final bool busy;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề cùng thao tác đóng của sheet.
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _Title(title, small: true)),
      IconButton(
        tooltip: 'Đóng cấu hình',
        onPressed: busy ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.close),
      ),
    ],
  );
}

/// Thẻ hiển thị một thuốc trong màn hình Chọn thuốc hoặc Đã chọn.
class _PromotionProductCard extends StatelessWidget {
  /// Khởi tạo _PromotionProductCard với thông tin thuốc và thao tác cấu hình.
  const _PromotionProductCard({
    required this.item,
    required this.selected,
    required this.busy,
    required this.onConfigure,
    this.barcodeOverride,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final PromotionProduct item;
  final bool selected, busy;
  final String? barcodeOverride;
  final VoidCallback onConfigure;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng thẻ thuốc với thông tin tồn còn hạn, cảnh báo và nút thao tác.
  @override
  Widget build(BuildContext context) => _Card(
    onTap: busy || (!selected && item.usable <= 0) ? null : onConfigure,
    // Viền nhấn thẻ thuốc sắp hết hạn trong khoảng 5 tháng.
    accentColor: item.isNearExpiry ? PromotionColors.nearExpiryAccent : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrugInfo(product: item, barcodeOverride: barcodeOverride),
        const SizedBox(height: 12),
        // Đường viền các vùng nội dung.
        Divider(height: 1, color: _c(context, PromotionColors.border)),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: selected
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _c(
                              context,
                              // Nền nhãn mức giảm giá của thuốc đã áp dụng.
                              PromotionColors.discountBackground,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.discountLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              // Chữ nhãn mức giảm giá của thuốc đã áp dụng.
                              color: _c(context, PromotionColors.discountText),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _Note('Số lượng khuyến mãi: ${item.quota}'),
                      ],
                    )
                  : _Note(
                      item.usable <= 0
                          ? 'Hết tồn còn hạn — không thể thêm'
                          : item.isNearExpiry
                          ? 'Sắp hết hạn · Ưu tiên khuyến mãi'
                          : 'Nhấn dấu cộng để áp dụng',
                    ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              key: ValueKey('promotion-configure-${item.id}'),
              tooltip: selected
                  ? 'Sửa cấu hình thuốc'
                  : item.usable <= 0
                  ? 'Hết tồn còn hạn — không thể thêm'
                  : 'Thêm thuốc khuyến mãi',
              onPressed: busy || (!selected && item.usable <= 0)
                  ? null
                  : onConfigure,
              icon: Icon(selected ? Icons.tune_rounded : Icons.add_rounded),
            ),
          ],
        ),
      ],
    ),
  );
}

/// _confirmRemoveProduct: Hiển thị hộp thoại xác nhận trước khi xóa thuốc khỏi chương trình.
Future<bool> _confirmRemoveProduct(BuildContext context, String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Xóa khỏi chương trình?'),
      content: Text(
        'Xóa "$name" khỏi chương trình khuyến mãi này? Thuốc và giá bán gốc vẫn được giữ nguyên.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Xóa'),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Khung hỗ trợ vuốt ngang từ phải sang trái để hiện nút xóa thuốc khỏi chương trình.
class _SwipeRevealDelete extends StatefulWidget {
  /// Khởi tạo _SwipeRevealDelete với thẻ con và callback xóa.
  const _SwipeRevealDelete({
    super.key,
    required this.itemId,
    required this.activeSwipe,
    required this.deleteButtonKey,
    required this.productName,
    required this.busy,
    required this.onDelete,
    required this.child,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int itemId;
  final ValueNotifier<int?> activeSwipe;
  final Key deleteButtonKey;
  final String productName;
  final bool busy;
  final VoidCallback onDelete;
  final Widget child;

  /// createState: Tạo State theo dõi vị trí trượt ngang của thẻ.
  @override
  State<_SwipeRevealDelete> createState() => _SwipeRevealDeleteState();
}

/// Trạng thái kéo trượt ngang để lộ nút xóa của _SwipeRevealDelete.
class _SwipeRevealDeleteState extends State<_SwipeRevealDelete> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  static const double _actionWidth = 88;
  double _offset = 0;
  bool _dragging = false;

  /// initState: Lắng nghe thẻ đang mở để tự đóng khi thẻ khác được vuốt hoặc danh sách cuộn.
  @override
  void initState() {
    super.initState();
    widget.activeSwipe.addListener(_handleActiveSwipeChanged);
  }

  /// dispose: Hủy listener theo dõi thẻ đang vuốt.
  @override
  void dispose() {
    widget.activeSwipe.removeListener(_handleActiveSwipeChanged);
    super.dispose();
  }

  /// _handleActiveSwipeChanged: Đóng thẻ hiện tại nếu thẻ khác được mở hoặc bị hủy trạng thái.
  void _handleActiveSwipeChanged() {
    if (widget.activeSwipe.value != widget.itemId && _offset != 0 && mounted) {
      setState(() => _offset = 0);
    }
  }

  /// _close: Thu gọn nút xóa về trạng thái đóng.
  void _close() {
    if (widget.activeSwipe.value == widget.itemId) {
      widget.activeSwipe.value = null;
    }
    if (_offset != 0) setState(() => _offset = 0);
  }

  /// _onDragUpdate: Cập nhật vị trí trượt ngang theo thao tác vuốt phải sang trái.
  void _onDragUpdate(DragUpdateDetails details) {
    if (widget.busy) return;
    widget.activeSwipe.value = widget.itemId;
    setState(() {
      _dragging = true;
      _offset = (_offset + details.delta.dx).clamp(-_actionWidth, 0.0);
    });
  }

  /// _onDragEnd: Khóa mở hoặc đóng nút xóa dựa trên khoảng trượt và vận tốc vuốt.
  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final open =
        velocity < -200 ||
        (_offset.abs() >= _actionWidth * 0.4 && velocity <= 200);
    widget.activeSwipe.value = open ? widget.itemId : null;
    setState(() {
      _dragging = false;
      _offset = open ? -_actionWidth : 0;
    });
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng nền nút Xóa phía sau bên phải và thẻ trượt phía trước.
  @override
  Widget build(BuildContext context) {
    final open = _offset < 0;
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: 'Xóa ${widget.productName}'): () {
          if (!widget.busy) widget.onDelete();
        },
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: _actionWidth,
                  height: double.infinity,
                  child: Material(
                    // Nền nút xóa khi vuốt ngang thẻ thuốc đã chọn.
                    color: _c(context, PromotionColors.deleteActionBackground),
                    child: InkWell(
                      key: widget.deleteButtonKey,
                      onTap: widget.busy
                          ? null
                          : () {
                              _close();
                              widget.onDelete();
                            },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: _c(
                                context,
                                // Chữ và biểu tượng nút xóa khi vuốt ngang thẻ thuốc đã chọn.
                                PromotionColors.deleteActionForeground,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Xóa',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _c(
                                  context,
                                  // Chữ và biểu tượng nút xóa khi vuốt ngang thẻ thuốc đã chọn.
                                  PromotionColors.deleteActionForeground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedContainer(
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(_offset, 0, 0),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onTap: open ? _close : null,
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
