// employee_returns_screen.dart — Danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/brand_logo_button.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../../models/employee_order.dart';
import '../../models/employee_return.dart';
import '../auth/auth_controller.dart';
import 'employee_orders_controller.dart';
import 'employee_returns_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử; giữ nguyên các slot và chú thích màu hiện có.
class EmployeeReturnsColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  EmployeeReturnsColors._();
  // Nền trang làm việc.
  static const background = AppColors.background;
  // Bề mặt thông tin đơn và món hàng.
  static const orderSurface = AppColors.surface;
  // Tiêu đề đơn và tên sản phẩm.
  static const title = AppColors.textPrimary;
  // Chú thích và thông tin liên hệ.
  static const caption = AppColors.textSecondary;
  // Nền hướng dẫn chọn món.
  static const guideBackground = AppColors.primaryLight;
  // Chữ và biểu tượng hướng dẫn.
  static const guideForeground = AppColors.primaryDark;
  // Số tiền hoàn theo dữ liệu đơn.
  static const amount = AppColors.primaryDark;
  // Viền phân chia các khu vực.
  static const divider = AppColors.border;
  // Nội dung lỗi hoặc cần đối soát.
  static const error = AppColors.error;
  // Nội dung cảnh báo dữ liệu lịch sử.
  static const warning = AppColors.warning;
  // Nền cảnh báo dữ liệu lịch sử.
  static const warningBackground = AppColors.warningBackground;
  // Thanh tiến trình đọc/ghi.
  static const progress = AppColors.primary;
  // Màu thanh tiêu đề kế thừa nhận diện hiện hành.
  static const header = AppColors.appBarBackground;
  // Chữ thanh tiêu đề và nút quay về.
  static const headerText = AppColors.appBarForeground;
  // Vòng làm mới kế thừa màu và trạng thái của Theme.
  static const Color? refreshProgress = null;
  // Biểu tượng tìm kiếm kế thừa Theme của ô nhập.
  static const Color? searchIcon = null;
  // Nền biểu tượng mã đơn.
  static const orderIconBackground = AppColors.primaryLight;
  // Biểu tượng mã đơn.
  static const orderIcon = AppColors.primaryDark;
  // Nền nhãn đơn đã giao.
  static const deliveredBadgeBackground = AppColors.primaryLight;
  // Chữ và biểu tượng đơn đã giao.
  static const deliveredBadgeText = AppColors.primaryDark;
  // Nền nhãn đơn đã đổi trả.
  static const returnedBadgeBackground = AppColors.warningBackground;
  // Chữ và biểu tượng đơn đã đổi trả.
  static const returnedBadgeText = AppColors.warning;
  // Biểu tượng thông tin khách hàng và thời gian.
  static const metadataIcon = AppColors.textSecondary;
  // Nền vùng tổng thanh toán.
  static const totalBackground = AppColors.background;
  // Nền khung ảnh sản phẩm, giữ nguyên màu ảnh gốc ở cả hai Theme.
  static const productImageBackground = AppColors.surface;
  // Viền khung ảnh sản phẩm.
  static const productImageBorder = AppColors.border;
  // Biểu tượng khi ảnh sản phẩm không khả dụng.
  static const productImagePlaceholder = AppColors.textSecondary;
  // Tiến trình tải ảnh sản phẩm.
  static const productImageProgress = AppColors.primary;
  // Nền thống kê số lượng đã mua.
  static const purchasedBackground = AppColors.background;
  // Số lượng đã mua.
  static const purchasedValue = AppColors.textPrimary;
  // Nền thống kê số lượng đã trả.
  static const returnedQuantityBackground = AppColors.background;
  // Số lượng đã trả.
  static const returnedQuantityValue = AppColors.textSecondary;
  // Nền thống kê số lượng còn có thể trả.
  static const remainingBackground = AppColors.primaryLight;
  // Số lượng còn có thể trả.
  static const remainingValue = AppColors.primaryDark;
  // Nhãn nhỏ trong từng khối số lượng.
  static const quantityLabel = AppColors.textSecondary;
  // Nền biểu tượng giao dịch trong lịch sử.
  static const historyIconBackground = AppColors.primaryLight;
  // Biểu tượng giao dịch đã ghi nhận.
  static const historyIcon = AppColors.primaryDark;
  // Nền dải bộ lọc hai trạng thái.
  static const filterBackground = AppColors.surface;
  // Nền nửa bộ lọc đang chọn.
  static const filterSelectedBackground = AppColors.primaryLight;
  // Nhãn bộ lọc đang chọn.
  static const filterSelectedText = AppColors.primaryDark;
  // Nhãn bộ lọc chưa chọn.
  static const filterText = AppColors.textSecondary;
  // Vạch dưới bộ lọc đang chọn.
  static const filterIndicator = AppColors.primary;
  // Hiệu ứng chạm thẻ đơn dùng trạng thái Material của Theme.
  static const Color? orderTapOverlay = null;
}

/// _color: Ánh xạ slot màu màn hình theo Theme hiện tại.
Color _color(BuildContext context, Color value) =>
    // Màu này thể hiện thành phần giao diện này.
    AppColors.resolve(context, value);

// Giữ vùng đọc gọn trên tablet, vẫn đủ khoảng thở trên điện thoại.
/// _pagePadding: Tính khoảng đệm trang theo chiều rộng màn hình.
EdgeInsets _pagePadding(BuildContext context) {
  final horizontal = ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(
    24.0,
    double.infinity,
  );
  return EdgeInsets.symmetric(horizontal: horizontal, vertical: 24);
}

// Danh sách đổi trả có controller riêng để không làm đổi bộ lọc Xử lý đơn.
/// Thành phần EmployeeReturnsScreen dùng cho danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử.
class EmployeeReturnsScreen extends StatefulWidget {
  /// Khởi tạo EmployeeReturnsScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeReturnsScreen({
    super.key,
    required this.auth,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeReturnsScreen> createState() => _EmployeeReturnsScreenState();
}

/// Trạng thái và vòng đời của widget EmployeeReturnsScreen.
class _EmployeeReturnsScreenState extends State<EmployeeReturnsScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final EmployeeOrdersController controller;
  final query = TextEditingController();
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller = EmployeeOrdersController(widget.auth)..status = 'delivered';
    controller.load(reset: true);
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    query.dispose();
    controller.dispose();
    super.dispose();
  }

  /// open: Mở trang, sheet hoặc liên kết của đối tượng được chọn.
  Future<void> open(EmployeeOrderPreview order) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            EmployeeReturnDetailScreen(auth: widget.auth, id: order.id!),
      ),
    );
    if (mounted) controller.load(reset: true);
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      // Nền trang làm việc.
      backgroundColor: _color(context, EmployeeReturnsColors.background),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const BrandLogoButton(),
        titleSpacing: 8,
        toolbarHeight:
            64 +
            (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, 32) * 2,
        // Màu thanh tiêu đề kế thừa nhận diện hiện hành.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Màu thanh tiêu đề kế thừa nhận diện hiện hành.
          EmployeeReturnsColors.header,
        ),
        // Chữ thanh tiêu đề và nút quay về.
        foregroundColor: AppColors.resolveHeader(
          context,
          // Chữ thanh tiêu đề và nút quay về.
          EmployeeReturnsColors.headerText,
        ),
        title: TextField(
          controller: query,
          onSubmitted: controller.searchFor,
          maxLength: 100,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            enabledBorder:
                (Theme.of(context).inputDecorationTheme.enabledBorder
                            as OutlineInputBorder? ??
                        const OutlineInputBorder())
                    .copyWith(borderRadius: BorderRadius.circular(28)),
            focusedBorder:
                (Theme.of(context).inputDecorationTheme.focusedBorder
                            as OutlineInputBorder? ??
                        const OutlineInputBorder())
                    .copyWith(borderRadius: BorderRadius.circular(28)),
            labelText: 'Tìm đơn hàng',
            hintText: 'Mã đơn, tên hoặc số điện thoại',
            prefixIcon: const Icon(Icons.search),
            // Màu này thể hiện biểu tượng.
            prefixIconColor: EmployeeReturnsColors.searchIcon,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            suffixIcon: IconButton(
              tooltip: 'Tìm kiếm đơn hàng',
              onPressed: () => controller.searchFor(query.text),
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _ReturnFilters(
            status: controller.status,
            onFilter: controller.filter,
          ),
          Expanded(
            child: RefreshIndicator(
              // Màu này thể hiện thanh tiến trình.
              color: EmployeeReturnsColors.refreshProgress,
              onRefresh: () => controller.load(reset: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: _pagePadding(context),
                children: [
                  if (controller.total != null)
                    _Caption(
                      '${controller.total} đơn hàng · Đã tải ${controller.orders?.length ?? 0}',
                    ),
                  if (controller.loading) ...[
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      // Thanh tiến trình đọc/ghi.
                      color: _color(context, EmployeeReturnsColors.progress),
                    ),
                    const _Caption('Đang tải đơn hàng…'),
                  ],
                  if (controller.error != null)
                    _Feedback(controller.error!, error: true),
                  if (controller.error != null)
                    TextButton.icon(
                      onPressed: controller.loading ? null : controller.retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Thử tải lại'),
                    ),
                  if (controller.orders?.isEmpty == true &&
                      !controller.loading &&
                      controller.error == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: _Guide(
                        'Chưa có đơn hàng phù hợp. Bạn có thể đổi bộ lọc hoặc tìm bằng mã đơn khác.',
                      ),
                    ),
                  for (final order
                      in controller.orders ?? <EmployeeOrderPreview>[]) ...[
                    const SizedBox(height: 16),
                    _OrderTile(order: order, onOpen: () => open(order)),
                  ],
                  if (controller.hasMore && controller.error == null) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: controller.loading
                          ? null
                          : () => controller.load(),
                      child: const Text('Tải thêm đơn hàng'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// Hai trạng thái luôn chiếm hai nửa bằng nhau và giữ trên vùng cuộn.
/// Hai bộ lọc đơn đã giao và đã đổi trả.
class _ReturnFilters extends StatelessWidget {
  /// Khởi tạo _ReturnFilters với các dữ liệu và phụ thuộc được truyền vào.
  const _ReturnFilters({required this.status, required this.onFilter});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String status;
  final ValueChanged<String> onFilter;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hai bộ lọc đơn đã giao và đã đổi trả.
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in const {
          'delivered': 'Đã giao',
          'returns': 'Đã đổi trả',
        }.entries)
          Expanded(
            child: Semantics(
              selected: status == entry.key,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _color(
                    context,
                    status == entry.key
                        // Nền nửa bộ lọc đang chọn.
                        ? EmployeeReturnsColors.filterSelectedBackground
                        // Nền dải bộ lọc hai trạng thái.
                        : EmployeeReturnsColors.filterBackground,
                  ),
                  border: Border(
                    bottom: BorderSide(
                      width: 2,
                      color: _color(
                        context,
                        status == entry.key
                            // Vạch dưới bộ lọc đang chọn.
                            ? EmployeeReturnsColors.filterIndicator
                            // Viền phân chia các khu vực.
                            : EmployeeReturnsColors.divider,
                      ),
                    ),
                  ),
                ),
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _color(
                      context,
                      status == entry.key
                          // Nhãn bộ lọc đang chọn.
                          ? EmployeeReturnsColors.filterSelectedText
                          // Nhãn bộ lọc chưa chọn.
                          : EmployeeReturnsColors.filterText,
                    ),
                    minimumSize: const Size(0, 56),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    shape: const RoundedRectangleBorder(),
                  ),
                  onPressed: () => onFilter(entry.key),
                  child: Text(entry.value, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Thẻ đơn trong danh sách tiếp nhận đổi trả.
class _OrderTile extends StatelessWidget {
  /// Khởi tạo _OrderTile với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderTile({required this.order, required this.onOpen});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  final VoidCallback onOpen;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thẻ đơn trong danh sách tiếp nhận đổi trả.
  @override
  Widget build(BuildContext context) => _Surface(
    onTap: onOpen,
    semanticLabel: 'Mở đơn ${order.reference}',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                'Đơn hàng ${order.reference}',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  // Tiêu đề đơn và tên sản phẩm.
                  color: _color(context, EmployeeReturnsColors.title),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(child: _OrderStatus(order: order)),
          ],
        ),
        const SizedBox(height: 20),
        _Metadata(
          icon: Icons.person_outline,
          text: order.customerName.isEmpty
              ? 'Khách hàng chưa có tên'
              : order.customerName,
          prominent: true,
        ),
        if (order.customerPhone?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _Metadata(
              icon: Icons.phone_outlined,
              text: order.customerPhone!,
            ),
          ),
        const SizedBox(height: 8),
        _Metadata(icon: Icons.schedule_outlined, text: order.placedAtLabel),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            // Nền vùng tổng thanh toán.
            color: _color(context, EmployeeReturnsColors.totalBackground),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Caption('Tổng thanh toán'),
              const SizedBox(height: 4),
              Text(
                formatVnd(order.total!),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  // Số tiền hoàn theo dữ liệu đơn.
                  color: _color(context, EmployeeReturnsColors.amount),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Thành phần EmployeeReturnDetailScreen dùng cho danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử.
class EmployeeReturnDetailScreen extends StatefulWidget {
  /// Khởi tạo EmployeeReturnDetailScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeReturnDetailScreen({
    super.key,
    required this.auth,
    required this.id,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final String id;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeReturnDetailScreen> createState() =>
      _EmployeeReturnDetailScreenState();
}

/// Trạng thái và vòng đời của widget EmployeeReturnDetailScreen.
class _EmployeeReturnDetailScreenState
    extends State<EmployeeReturnDetailScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final EmployeeReturnController controller;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller = EmployeeReturnController(widget.auth, widget.id)..load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// choose: Mở lựa chọn ảnh hoặc dữ liệu tương ứng với chức năng hiện tại.
  Future<void> choose(EmployeeReturnLine line) async {
    final quantity = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReturnQuantitySheet(line: line),
    );
    if (quantity != null && mounted) await controller.submit(line, quantity);
  }

  /// returnAll: Mở bước xác nhận và xử lý trả toàn bộ số lượng còn được trả.
  Future<void> returnAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: const Text('Đổi trả toàn bộ sản phẩm?'),
        content: const Text(
          'Tiếp nhận toàn bộ số lượng còn lại của từng món. Hệ thống xử lý lần lượt và sẽ dừng nếu có lỗi; các món đã thành công vẫn được ghi nhận.',
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Quay lại', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                    'Xác nhận trả toàn bộ',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ids = controller.data!.lines
        .where((line) => line.remaining > 0)
        .map((line) => line.product.id)
        .toList();
    for (final id in ids) {
      if (!mounted || !controller.active || controller.blocked) break;
      final line = controller.data!.lines.firstWhere(
        (line) => line.product.id == id,
      );
      await controller.submit(line, line.remaining);
      if (controller.error != null) break;
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.active) return const SizedBox.shrink();
      final data = controller.data;
      final busy = controller.loading || controller.saving;
      return PopScope(
        canPop: !controller.saving,
        child: Scaffold(
          // Nền trang làm việc.
          backgroundColor: _color(context, EmployeeReturnsColors.background),
          appBar: AppBar(
            title: Text('Đơn #${widget.id}'),
            // Màu thanh tiêu đề kế thừa nhận diện hiện hành.
            backgroundColor: AppColors.resolveHeader(
              context,
              // Màu thanh tiêu đề kế thừa nhận diện hiện hành.
              EmployeeReturnsColors.header,
            ),
            // Chữ thanh tiêu đề và nút quay về.
            foregroundColor: AppColors.resolveHeader(
              context,
              // Chữ thanh tiêu đề và nút quay về.
              EmployeeReturnsColors.headerText,
            ),
            actions: [
              IconButton(
                tooltip: 'Tải lại dữ liệu đổi trả',
                onPressed: busy ? null : controller.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: _pagePadding(context),
              children: [
                if (busy) ...[
                  LinearProgressIndicator(
                    // Thanh tiến trình đọc/ghi.
                    color: _color(context, EmployeeReturnsColors.progress),
                  ),
                  _Caption(
                    controller.saving
                        ? 'Đang ghi nhận đổi trả…'
                        : 'Đang tải chi tiết…',
                  ),
                  const SizedBox(height: 16),
                ],
                if (controller.error != null) ...[
                  _Feedback(controller.error!, error: true),
                  TextButton.icon(
                    onPressed: busy ? null : controller.load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tải lại để kiểm tra'),
                  ),
                ],
                if (controller.message != null) _Feedback(controller.message!),
                if (data != null) ...[
                  _ReturnSummary(data: data),
                  const SizedBox(height: 24),
                  if (!data.canReturn)
                    const _Guide(
                      'Dữ liệu đơn cũ cần được kiểm tra trước khi tiếp nhận. Chưa thể xác định số lượng còn lại và số tiền hoàn chính xác.',
                      warning: true,
                    )
                  else
                    const _Guide(
                      'Chọn từng món để trả một phần, hoặc trả toàn bộ số lượng còn lại bằng nút bên dưới.',
                    ),
                  const SizedBox(height: 24),
                  const _Heading('Sản phẩm trong đơn', small: true),
                  if (data.canReturn &&
                      data.lines.any((line) => line.remaining > 0)) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: busy || controller.blocked ? null : returnAll,
                      icon: const Icon(Icons.assignment_return_outlined),
                      label: const Text('Đổi trả toàn bộ sản phẩm'),
                    ),
                  ],
                  for (final line in data.lines) ...[
                    const SizedBox(height: 16),
                    _ReturnLineTile(
                      line: line,
                      verified: data.canReturn,
                      enabled:
                          data.canReturn &&
                          !busy &&
                          !controller.blocked &&
                          line.remaining > 0,
                      onChoose: () => choose(line),
                    ),
                  ],
                  const SizedBox(height: 32),
                  const _Heading('Lịch sử đổi trả', small: true),
                  const SizedBox(height: 8),
                  const _Caption('Các lần tiếp nhận đã được máy chủ ghi nhận.'),
                  if (data.history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: _Caption('Chưa có giao dịch đổi trả.'),
                    ),
                  for (final receipt in data.history.reversed)
                    _HistoryEntry(receipt: receipt, data: data),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

// Tóm tắt đơn trong một khối: trạng thái, người mua và giá trị gốc.
/// Tóm tắt đơn và thông tin liên quan đến đổi trả.
class _ReturnSummary extends StatelessWidget {
  /// Khởi tạo _ReturnSummary với các dữ liệu và phụ thuộc được truyền vào.
  const _ReturnSummary({required this.data});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeReturnDetail data;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tóm tắt đơn và thông tin liên quan đến đổi trả.
  @override
  Widget build(BuildContext context) => _Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _OrderStatus(order: data.order),
        const SizedBox(height: 16),
        _Metadata(
          icon: Icons.person_outline,
          text: data.order.customerName.isEmpty
              ? 'Khách hàng chưa có tên'
              : data.order.customerName,
          prominent: true,
        ),
        if (data.order.customerPhone?.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          _Metadata(
            icon: Icons.phone_outlined,
            text: data.order.customerPhone!,
          ),
        ],
        const SizedBox(height: 8),
        _Metadata(
          icon: Icons.schedule_outlined,
          text: data.order.placedAtLabel,
        ),
        const SizedBox(height: 20),
        Divider(
          height: 1,
          // Viền phân chia các khu vực.
          color: _color(context, EmployeeReturnsColors.divider),
        ),
        const SizedBox(height: 16),
        const _Caption('Tổng thanh toán của đơn gốc'),
        const SizedBox(height: 4),
        Text(
          formatVnd(data.order.total!),
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            // Số tiền hoàn theo dữ liệu đơn.
            color: _color(context, EmployeeReturnsColors.amount),
          ),
        ),
        const SizedBox(height: 8),
        _Caption(
          '${data.lines.length} món trong đơn · ${data.history.length} lần đổi trả',
        ),
      ],
    ),
  );
}

/// Dòng thuốc với số lượng mua, đã trả và còn được trả.
class _ReturnLineTile extends StatelessWidget {
  /// Khởi tạo _ReturnLineTile với các dữ liệu và phụ thuộc được truyền vào.
  const _ReturnLineTile({
    required this.line,
    required this.verified,
    required this.enabled,
    required this.onChoose,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeReturnLine line;
  final bool verified, enabled;
  final VoidCallback onChoose;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dòng thuốc với số lượng mua, đã trả và còn được trả.
  @override
  Widget build(BuildContext context) => _Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProductIdentity(item: line.product),
        const SizedBox(height: 20),
        Divider(
          height: 1,
          // Viền phân chia các khu vực.
          color: _color(context, EmployeeReturnsColors.divider),
        ),
        const SizedBox(height: 16),
        // Các ô chia đều chiều ngang và cùng chiều cao khi nhãn xuống dòng.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuantityStat(
                  label: 'Đã mua',
                  value: line.product.quantity,
                  // Nền thống kê số lượng đã mua.
                  background: EmployeeReturnsColors.purchasedBackground,
                  // Số lượng đã mua.
                  foreground: EmployeeReturnsColors.purchasedValue,
                ),
              ),
              if (verified) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _QuantityStat(
                    label: 'Đã trả',
                    value: line.returned,
                    background:
                        // Nền thống kê số lượng đã trả.
                        EmployeeReturnsColors.returnedQuantityBackground,
                    // Số lượng đã trả.
                    foreground: EmployeeReturnsColors.returnedQuantityValue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuantityStat(
                    label: 'Còn lại',
                    value: line.remaining,
                    // Nền thống kê số lượng còn có thể trả.
                    background: EmployeeReturnsColors.remainingBackground,
                    // Số lượng còn có thể trả.
                    foreground: EmployeeReturnsColors.remainingValue,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (verified) ...[
          const SizedBox(height: 12),
          _Caption(
            'Số lượng tính theo ${line.product.unit.isEmpty ? 'đơn vị đã mua' : line.product.unit.toLowerCase()} trong đơn gốc.',
          ),
          const SizedBox(height: 16),
          if (line.remaining > 0)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: enabled ? onChoose : null,
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Chọn số lượng trả'),
              ),
            )
          else
            const _Caption('Đã trả hết số lượng của món này.'),
        ] else
          const _Caption('Số lượng có thể trả: cần kiểm tra dữ liệu.'),
      ],
    ),
  );
}

// Bottom sheet cuộn được, giữ nhãn và thông tin tiền khi bàn phím/chữ lớn xuất hiện.
/// Sheet chọn số lượng và xác nhận trả thuốc.
class _ReturnQuantitySheet extends StatefulWidget {
  /// Khởi tạo _ReturnQuantitySheet với các dữ liệu và phụ thuộc được truyền vào.
  const _ReturnQuantitySheet({required this.line});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeReturnLine line;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_ReturnQuantitySheet> createState() => _ReturnQuantitySheetState();
}

/// Trạng thái và vòng đời của widget ReturnQuantitySheet.
class _ReturnQuantitySheetState extends State<_ReturnQuantitySheet> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final input = TextEditingController(text: '1');
  int? quantity = 1;
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách đơn, chi tiết trả từng món hoặc trả toàn bộ và lịch sử.
  @override
  Widget build(BuildContext context) {
    final valid =
        quantity != null && quantity! > 0 && quantity! <= widget.line.remaining;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Heading('Xác nhận món trả', small: true),
          const SizedBox(height: 16),
          _ProductIdentity(item: widget.line.product),
          const SizedBox(height: 24),
          TextField(
            controller: input,
            keyboardType: TextInputType.number,
            onChanged: (value) =>
                setState(() => quantity = int.tryParse(value)),
            decoration: InputDecoration(
              labelText: 'Số lượng trả (${widget.line.product.unit})',
              helperText: 'Có thể trả từ 1 đến ${widget.line.remaining}.',
              helperMaxLines: 3,
              errorMaxLines: 3,
              errorText: valid
                  ? null
                  : 'Nhập số nguyên từ 1 đến ${widget.line.remaining}.',
            ),
          ),
          const SizedBox(height: 24),
          const _Caption('Giá trị tiếp nhận lần này'),
          Text(
            valid ? formatVnd(widget.line.refund(quantity!)) : '—',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              // Số tiền hoàn theo dữ liệu đơn.
              color: _color(context, EmployeeReturnsColors.amount),
            ),
          ),
          const SizedBox(height: 8),
          const _Caption(
            'Tính theo giá sau giảm của đơn gốc. Xác nhận sẽ ghi nhận món trả và cập nhật số lượng trên hệ thống.',
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: valid ? () => Navigator.pop(context, quantity) : null,
              child: const Text('Xác nhận tiếp nhận món trả'),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Quay lại'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Một biên nhận trong lịch sử đổi trả.
class _HistoryEntry extends StatelessWidget {
  /// Khởi tạo _HistoryEntry với các dữ liệu và phụ thuộc được truyền vào.
  const _HistoryEntry({required this.receipt, required this.data});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeReturnReceipt receipt;
  final EmployeeReturnDetail data;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Một biên nhận trong lịch sử đổi trả.
  @override
  Widget build(BuildContext context) {
    final matches = data.lines.where(
      (line) => line.product.id == receipt.lineId,
    );
    final name = matches.isEmpty
        ? 'Món #${receipt.lineId}'
        : matches.first.product.title;
    final time = receipt.at!.isUtc
        ? receipt.at!.add(const Duration(hours: 7))
        : receipt.at!;

    /// two: Định dạng số với hai chữ số, thêm 0 ở đầu khi cần.
    String two(int value) => value.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: _Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TileIcon(
                  icon: Icons.assignment_turned_in_outlined,
                  // Nền biểu tượng giao dịch trong lịch sử.
                  background: EmployeeReturnsColors.historyIconBackground,
                  // Biểu tượng giao dịch đã ghi nhận.
                  foreground: EmployeeReturnsColors.historyIcon,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Caption('Đã ghi nhận'),
                      Text(
                        name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                          // Tiêu đề đơn và tên sản phẩm.
                          color: _color(context, EmployeeReturnsColors.title),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Metadata(
              icon: Icons.schedule_outlined,
              text:
                  '${two(time.day)}/${two(time.month)}/${time.year} · ${two(time.hour)}:${two(time.minute)}',
            ),
            const SizedBox(height: 8),
            _Caption('Số lượng trả: ${receipt.quantity}'),
            const SizedBox(height: 16),
            Divider(
              height: 1,
              // Viền phân chia các khu vực.
              color: _color(context, EmployeeReturnsColors.divider),
            ),
            const SizedBox(height: 16),
            const _Caption('Giá trị ghi nhận'),
            Text(
              formatVnd(receipt.amount),
              style: TextStyle(
                fontSize: 20,
                // Số tiền hoàn theo dữ liệu đơn.
                color: _color(context, EmployeeReturnsColors.amount),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Ảnh có nguồn từ API; ảnh lỗi hoặc thiếu có trạng thái thay thế rõ ràng.
/// Khung ảnh thuốc với trạng thái tải và ảnh lỗi.
class _ProductImage extends StatelessWidget {
  /// Khởi tạo _ProductImage với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductImage({required this.item, this.size = 88});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final OrderLine item;
  final double size;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung ảnh thuốc với trạng thái tải và ảnh lỗi.
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(item.image);
    final fallback = Semantics(
      label: 'Chưa có ảnh ${item.name}',
      child: Icon(
        Icons.medication_outlined,
        size: 32,
        // Biểu tượng khi ảnh sản phẩm không khả dụng.
        color: _color(context, EmployeeReturnsColors.productImagePlaceholder),
      ),
    );
    return Container(
      key: ValueKey('return-product-image-${item.id}'),
      width: size,
      height: size,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        // Nền khung ảnh sản phẩm, giữ nguyên màu ảnh gốc ở cả hai Theme.
        color: EmployeeReturnsColors.productImageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          // Viền khung ảnh sản phẩm.
          color: _color(context, EmployeeReturnsColors.productImageBorder),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: uri?.scheme == 'https' && uri!.host.isNotEmpty
            ? Image.network(
                item.image,
                fit: BoxFit.contain,
                semanticLabel: 'Ảnh ${item.name}',
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _color(
                              context,
                              // Tiến trình tải ảnh sản phẩm.
                              EmployeeReturnsColors.productImageProgress,
                            ),
                            semanticsLabel: 'Đang tải ảnh sản phẩm',
                          ),
                        ),
                      ),
              )
            : fallback,
      ),
    );
  }
}

/// Tên thuốc và đơn vị bán của món đang xem.
class _ProductIdentity extends StatelessWidget {
  /// Khởi tạo _ProductIdentity với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductIdentity({required this.item});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final OrderLine item;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tên thuốc và đơn vị bán của món đang xem.
  @override
  Widget build(BuildContext context) {
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w600,
            // Tiêu đề đơn và tên sản phẩm.
            color: _color(context, EmployeeReturnsColors.title),
          ),
        ),
        const SizedBox(height: 8),
        _Caption(
          item.unit.isEmpty ? 'Đơn vị theo đơn gốc' : 'Đơn vị: ${item.unit}',
        ),
        if (item.recordedPrice != null) ...[
          const SizedBox(height: 4),
          _Caption('Đơn giá: ${formatVnd(item.recordedPrice!)}'),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Giữ ảnh và thông tin cùng hàng; dành thêm chỗ cho chữ khi màn hình hẹp.
        final compact =
            constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProductImage(item: item, size: compact ? 64 : 88),
            SizedBox(width: compact ? 12 : 16),
            Expanded(child: description),
          ],
        );
      },
    );
  }
}

/// Ô thống kê số lượng mua, trả hoặc còn lại.
class _QuantityStat extends StatelessWidget {
  /// Khởi tạo _QuantityStat với các dữ liệu và phụ thuộc được truyền vào.
  const _QuantityStat({
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final int value;
  final Color background, foreground;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ô thống kê số lượng mua, trả hoặc còn lại.
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 72),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    decoration: BoxDecoration(
      color: _color(context, background),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            // Nhãn nhỏ trong từng khối số lượng.
            color: _color(context, EmployeeReturnsColors.quantityLabel),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: _color(context, foreground),
          ),
        ),
      ],
    ),
  );
}

/// Nhãn màu phân biệt trạng thái đơn hàng.
class _OrderStatus extends StatelessWidget {
  /// Khởi tạo _OrderStatus với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderStatus({required this.order});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Nhãn màu phân biệt trạng thái đơn hàng.
  @override
  Widget build(BuildContext context) {
    final returned = order.status == 5;
    final foreground = _color(
      context,
      returned
          // Chữ và biểu tượng đơn đã đổi trả.
          ? EmployeeReturnsColors.returnedBadgeText
          // Chữ và biểu tượng đơn đã giao.
          : EmployeeReturnsColors.deliveredBadgeText,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: _color(
          context,
          returned
              // Nền nhãn đơn đã đổi trả.
              ? EmployeeReturnsColors.returnedBadgeBackground
              // Nền nhãn đơn đã giao.
              : EmployeeReturnsColors.deliveredBadgeBackground,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            returned ? Icons.assignment_return_outlined : Icons.task_alt,
            size: 18,
            color: foreground,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              order.statusLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thông tin phụ như khách hàng hoặc thời gian của đơn.
class _Metadata extends StatelessWidget {
  /// Khởi tạo _Metadata với các dữ liệu và phụ thuộc được truyền vào.
  const _Metadata({
    required this.icon,
    required this.text,
    this.prominent = false,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final String text;
  final bool prominent;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông tin phụ như khách hàng hoặc thời gian của đơn.
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(
          icon,
          size: 18,
          // Biểu tượng thông tin khách hàng và thời gian.
          color: _color(context, EmployeeReturnsColors.metadataIcon),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            fontWeight: prominent ? FontWeight.w500 : FontWeight.w400,
            color: _color(
              context,
              prominent
                  // Tiêu đề đơn và tên sản phẩm.
                  ? EmployeeReturnsColors.title
                  // Chú thích và thông tin liên hệ.
                  : EmployeeReturnsColors.caption,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Biểu tượng trong thẻ đơn hoặc nhóm thông tin.
class _TileIcon extends StatelessWidget {
  /// Khởi tạo _TileIcon với các dữ liệu và phụ thuộc được truyền vào.
  const _TileIcon({
    required this.icon,
    required this.background,
    required this.foreground,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final Color background, foreground;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Biểu tượng trong thẻ đơn hoặc nhóm thông tin.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _color(context, background),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, size: 24, color: _color(context, foreground)),
  );
}

/// Bề mặt nhóm thông tin theo màu hiện có.
class _Surface extends StatelessWidget {
  /// Khởi tạo _Surface với các dữ liệu và phụ thuộc được truyền vào.
  const _Surface({required this.child, this.onTap, this.semanticLabel});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Bề mặt nhóm thông tin theo màu hiện có.
  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: const EdgeInsets.all(20), child: child);
    return Material(
      // Bề mặt thông tin đơn và món hàng.
      color: _color(context, EmployeeReturnsColors.orderSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        // Viền phân chia các khu vực.
        side: BorderSide(color: _color(context, EmployeeReturnsColors.divider)),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              label: semanticLabel,
              child: InkWell(
                onTap: onTap,
                // Màu này thể hiện thành phần giao diện này.
                splashColor: EmployeeReturnsColors.orderTapOverlay,
                child: content,
              ),
            ),
    );
  }
}

/// Tiêu đề của một nhóm nội dung.
class _Heading extends StatelessWidget {
  /// Khởi tạo _Heading với các dữ liệu và phụ thuộc được truyền vào.
  const _Heading(this.text, {this.small = false});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  final bool small;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề của một nhóm nội dung.
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: small ? 20 : 24,
        height: 1.4,
        fontWeight: FontWeight.w600,
        // Tiêu đề đơn và tên sản phẩm.
        color: _color(context, EmployeeReturnsColors.title),
      ),
    ),
  );
}

/// Dòng chú thích, mô tả phụ.
class _Caption extends StatelessWidget {
  /// Khởi tạo _Caption với các dữ liệu và phụ thuộc được truyền vào.
  const _Caption(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dòng chú thích, mô tả phụ.
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.5,
      // Chú thích và thông tin liên hệ.
      color: _color(context, EmployeeReturnsColors.caption),
    ),
  );
}

/// Khung hướng dẫn thao tác cho nhân viên.
class _Guide extends StatelessWidget {
  /// Khởi tạo _Guide với các dữ liệu và phụ thuộc được truyền vào.
  const _Guide(this.text, {this.warning = false});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  final bool warning;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung hướng dẫn thao tác cho nhân viên.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      color: _color(
        context,
        warning
            // Nền cảnh báo dữ liệu lịch sử.
            ? EmployeeReturnsColors.warningBackground
            // Nền hướng dẫn chọn món.
            : EmployeeReturnsColors.guideBackground,
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          warning ? Icons.info_outline : Icons.assignment_return_outlined,
          color: _color(
            context,
            warning
                // Nội dung cảnh báo dữ liệu lịch sử.
                ? EmployeeReturnsColors.warning
                // Chữ và biểu tượng hướng dẫn.
                : EmployeeReturnsColors.guideForeground,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              height: 1.6,
              fontSize: 14,
              color: _color(
                context,
                warning
                    // Nội dung cảnh báo dữ liệu lịch sử.
                    ? EmployeeReturnsColors.warning
                    // Chữ và biểu tượng hướng dẫn.
                    : EmployeeReturnsColors.guideForeground,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Thông báo kết quả, lỗi hoặc trạng thái cần đối soát.
class _Feedback extends StatelessWidget {
  /// Khởi tạo _Feedback với các dữ liệu và phụ thuộc được truyền vào.
  const _Feedback(this.text, {this.error = false});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  final bool error;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông báo kết quả, lỗi hoặc trạng thái cần đối soát.
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        style: TextStyle(
          height: 1.5,
          color: _color(
            context,
            error
                // Nội dung lỗi hoặc cần đối soát.
                ? EmployeeReturnsColors.error
                // Chữ và biểu tượng hướng dẫn.
                : EmployeeReturnsColors.guideForeground,
          ),
        ),
      ),
    ),
  );
}
