// manager_dashboard_screen.dart — Dashboard, biểu đồ doanh thu và danh sách cảnh báo kho, hạn dùng.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/constants/app_roles.dart';
import '../../models/catalog.dart';
import '../../models/manager_dashboard.dart';
import '../auth/auth_controller.dart';
import 'manager_dashboard_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Dashboard, biểu đồ doanh thu và danh sách cảnh báo kho, hạn dùng; giữ nguyên các slot và chú thích màu hiện có.
class ManagerDashboardColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  ManagerDashboardColors._();
  // Nền chung các màn quản lý.
  static const background = AppColors.background;
  // Bề mặt biểu đồ và nhóm cảnh báo.
  static const surface = AppColors.surface;
  // Tiêu đề và tên thuốc.
  static const title = AppColors.textPrimary;
  // Khoảng ngày, đơn vị và chú thích.
  static const caption = AppColors.textSecondary;
  // Tổng doanh thu và đường biểu đồ.
  static const revenue = AppColors.primaryDark;
  // Phần tô dưới biểu đồ doanh thu.
  static const chartFill = AppColors.primaryLight;
  // Đường lưới và viền nội dung.
  static const border = AppColors.border;
  // Nền bộ lọc đang chọn.
  static const filterBackground = AppColors.primaryLight;
  // Nhãn bộ lọc đang chọn.
  static const filterText = AppColors.primaryDark;
  // Biểu tượng và số cảnh báo kho.
  static const warning = AppColors.warning;
  // Nền biểu tượng cảnh báo kho.
  static const warningBackground = AppColors.warningBackground;
  // Thông báo lỗi.
  static const error = AppColors.error;
  // Chỉ báo tải dữ liệu.
  static const progress = AppColors.primary;
  // Tiêu đề thanh ứng dụng.
  static const headerText = AppColors.appBarForeground;
  // Nền thanh ứng dụng.
  static const headerBackground = AppColors.appBarBackground;
  // Nền các dòng thuốc/lô để phân biệt từng mục.
  static const rowBackground = AppColors.background;
  // Nền khung ảnh thuốc.
  static const imageBackground = AppColors.surface;
  // Biểu tượng ảnh chưa khả dụng.
  static const imagePlaceholder = AppColors.textSecondary;
}

/// _c: Ánh xạ slot màu màn hình theo Theme hiện tại.
Color _c(BuildContext context, Color value) =>
    // Màu này thể hiện thành phần giao diện này.
    AppColors.resolve(context, value);

/// _padding: Tính khoảng đệm theo chiều rộng khả dụng của màn hình.
EdgeInsets _padding(BuildContext context) => EdgeInsets.symmetric(
  horizontal: ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(
    20.0,
    double.infinity,
  ),
  vertical: 24,
);

/// Thành phần ManagerDashboardScreen dùng cho dashboard, biểu đồ doanh thu và danh sách cảnh báo kho, hạn dùng.
class ManagerDashboardScreen extends StatelessWidget {
  /// Khởi tạo ManagerDashboardScreen với các dữ liệu và phụ thuộc được truyền vào.
  const ManagerDashboardScreen({super.key, required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerDashboardController controller;

  /// open: Mở trang, sheet hoặc liên kết của đối tượng được chọn.
  void open(BuildContext context, bool expiring) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ManagerInventoryScreen(auth: controller.auth, expiring: expiring),
        ),
      );
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dashboard, biểu đồ doanh thu và danh sách cảnh báo kho, hạn dùng.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => RefreshIndicator(
      onRefresh: controller.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _padding(context),
        children: [
          const _Heading('Tổng quan nhà thuốc'),
          const SizedBox(height: 8),
          const _Caption('Doanh thu và những mặt hàng cần theo dõi.'),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const {
                7: 'Tuần',
                30: 'Tháng',
                90: '90 ngày',
              }.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  labelStyle: TextStyle(
                    color: _c(
                      context,
                      controller.days == entry.key
                          // Nhãn bộ lọc đang chọn.
                          ? ManagerDashboardColors.filterText
                          // Khoảng ngày, đơn vị và chú thích.
                          : ManagerDashboardColors.caption,
                    ),
                  ),
                  checkmarkColor: _c(
                    context,
                    // Nhãn bộ lọc đang chọn.
                    ManagerDashboardColors.filterText,
                  ),
                  selected: controller.days == entry.key,
                  selectedColor: _c(
                    context,
                    // Nền bộ lọc đang chọn.
                    ManagerDashboardColors.filterBackground,
                  ),
                  onSelected: (_) => controller.loadRevenue(entry.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _OverviewStats(controller: controller),
          const SizedBox(height: 24),
          _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Heading('Doanh thu', small: true),
                const SizedBox(height: 16),
                if (controller.revenueLoading)
                  const _Loading('Đang tải doanh thu…'),
                if (controller.revenueError != null)
                  _Error(
                    controller.revenueError!,
                    onRetry: () => controller.loadRevenue(controller.days),
                  ),
                if (controller.revenue != null)
                  _RevenueView(
                    data: controller.revenue!,
                    auth: controller.auth,
                  ),
                const SizedBox(height: 12),
                const _Caption(
                  'Tính trên đơn hoàn thành, đã thanh toán; theo ngày đặt và giờ Việt Nam.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          for (final expiring in [false, true]) ...[
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => open(context, expiring),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _c(
                                context,
                                // Nền biểu tượng cảnh báo kho.
                                ManagerDashboardColors.warningBackground,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              expiring
                                  ? Icons.event_busy_outlined
                                  : Icons.inventory_2_outlined,
                              color: _c(
                                context,
                                // Biểu tượng và số cảnh báo kho.
                                ManagerDashboardColors.warning,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _Heading(
                                  expiring
                                      ? 'Lô sắp hết hạn'
                                      : 'Thuốc tồn kho thấp',
                                  small: true,
                                ),
                                const SizedBox(height: 4),
                                _Caption(
                                  expiring
                                      ? 'Còn tồn, hết hạn trong 30 ngày'
                                      : 'Theo ngưỡng tồn kho đã thiết lập',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                  if (controller.stockLoading.contains(expiring))
                    const _Loading('Đang tải dữ liệu kho…'),
                  if (controller.stockError[expiring] != null)
                    _Error(
                      controller.stockError[expiring]!,
                      onRetry: () => controller.loadStock(expiring),
                    ),
                  if (controller.stock[expiring] case final data?) ...[
                    const SizedBox(height: 8),
                    _Caption(
                      '${data.total} ${expiring ? 'lô' : 'thuốc'} cần theo dõi · Hiển thị ${data.items.length}',
                    ),
                    if (data.asOf != null)
                      _Caption('Mốc ngày: ${managerDateLabel(data.asOf!)}'),
                    if (data.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: _Caption('Không có mục cần theo dõi.'),
                      ),
                    for (final item in data.items)
                      InkWell(
                        onTap: () => open(context, expiring),
                        child: _StockRow(item: item, asOf: data.asOf),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    ),
  );
}

/// Các chỉ số tổng quan trên dashboard.
class _OverviewStats extends StatelessWidget {
  /// Khởi tạo _OverviewStats với các dữ liệu và phụ thuộc được truyền vào.
  const _OverviewStats({required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerDashboardController controller;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Các chỉ số tổng quan trên dashboard.
  @override
  Widget build(BuildContext context) {
    if (controller.summaryError != null) {
      return _Error(
        controller.summaryError!,
        onRetry: () => controller.loadRevenue(controller.days),
      );
    }
    final data = controller.summary;
    final metrics = [
      (
        'Đơn hàng',
        Icons.receipt_long_outlined,
        data?.orders,
        '${controller.days} ngày đã chọn',
      ),
      ('Khách hàng', Icons.people_outline, data?.customers, 'Tổng hiện có'),
      (
        'Sản phẩm thuốc',
        Icons.medication_outlined,
        data?.products,
        'Trong danh mục nhà thuốc',
      ),
    ];

    /// metric: Dựng một thẻ chỉ số trên dashboard.
    Widget metric(int index, {bool compact = false}) => _MetricCard(
      label: metrics[index].$1,
      icon: metrics[index].$2,
      value: controller.summaryLoading ? '…' : '${metrics[index].$3 ?? '—'}',
      caption: metrics[index].$4,
      compact: compact,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (MediaQuery.textScalerOf(context).scale(16) > 24) {
          return Column(
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: metric(i),
                ),
            ],
          );
        }
        if (constraints.maxWidth >= 620) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: metric(i)),
                ],
              ],
            ),
          );
        }
        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: metric(0)),
                  const SizedBox(width: 12),
                  Expanded(child: metric(1)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            metric(2, compact: true),
          ],
        );
      },
    );
  }
}

/// Một thẻ chỉ số như doanh thu, đơn hoặc khách hàng.
class _MetricCard extends StatelessWidget {
  /// Khởi tạo _MetricCard với các dữ liệu và phụ thuộc được truyền vào.
  const _MetricCard({
    required this.label,
    required this.icon,
    required this.value,
    required this.caption,
    this.compact = false,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label, value, caption;
  final IconData icon;
  final bool compact;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Một thẻ chỉ số như doanh thu, đơn hoặc khách hàng.
  @override
  Widget build(BuildContext context) {
    final number = Text(
      value,
      textAlign: compact ? TextAlign.end : TextAlign.start,
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        // Tổng doanh thu và đường biểu đồ.
        color: _c(context, ManagerDashboardColors.revenue),
      ),
    );
    final title = Text(
      label,
      style: TextStyle(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w600,
        // Tiêu đề và tên thuốc.
        color: _c(context, ManagerDashboardColors.title),
      ),
    );
    return Material(
      // Bề mặt biểu đồ và nhóm cảnh báo.
      color: _c(context, ManagerDashboardColors.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        // Đường lưới và viền nội dung.
        side: BorderSide(color: _c(context, ManagerDashboardColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: compact
            ? Row(
                children: [
                  Icon(
                    icon,
                    // Tổng doanh thu và đường biểu đồ.
                    color: _c(context, ManagerDashboardColors.revenue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title,
                        const SizedBox(height: 4),
                        _Caption(caption),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(child: number),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    // Tổng doanh thu và đường biểu đồ.
                    color: _c(context, ManagerDashboardColors.revenue),
                  ),
                  const SizedBox(height: 12),
                  title,
                  const SizedBox(height: 8),
                  number,
                  const SizedBox(height: 4),
                  _Caption(caption),
                ],
              ),
      ),
    );
  }
}

/// Biểu đồ và dữ liệu tổng doanh thu theo kỳ.
class _RevenueView extends StatelessWidget {
  /// Khởi tạo _RevenueView với các dữ liệu và phụ thuộc được truyền vào.
  const _RevenueView({required this.data, required this.auth});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerRevenue data;
  final AuthController auth;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Biểu đồ và dữ liệu tổng doanh thu theo kỳ.
  @override
  Widget build(BuildContext context) {
    final max = data.points.fold(
      BigInt.zero,
      (value, point) => point.amount > value ? point.amount : value,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          formatVnd(data.total),
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w600,
            // Tổng doanh thu và đường biểu đồ.
            color: _c(context, ManagerDashboardColors.revenue),
          ),
        ),
        const SizedBox(height: 4),
        _Caption(
          '${managerDateLabel(data.points.first.date)} – ${managerDateLabel(data.points.last.date)}',
        ),
        const SizedBox(height: 20),
        if (max == BigInt.zero)
          const _Caption('Chưa có doanh thu trong khoảng thời gian này.'),
        const SizedBox(height: 8),
        _Caption('Doanh thu theo ngày (đ) · Cao nhất: ${formatVnd(max)}'),
        const SizedBox(height: 12),
        Semantics(
          image: true,
          label:
              'Biểu đồ doanh thu ${data.points.length} ngày, tổng ${formatVnd(data.total)}. Chi tiết trong bảng doanh thu theo ngày.',
          child: SizedBox(
            height: 180,
            child: CustomPaint(
              painter: _RevenuePainter(
                data.points,
                // Tổng doanh thu và đường biểu đồ.
                line: _c(context, ManagerDashboardColors.revenue),
                // Phần tô dưới biểu đồ doanh thu.
                fill: _c(context, ManagerDashboardColors.chartFill),
                // Đường lưới và viền nội dung.
                grid: _c(context, ManagerDashboardColors.border),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 8,
          children: [
            _Caption(managerDateLabel(data.points.first.date).substring(0, 5)),
            _Caption(managerDateLabel(data.points.last.date).substring(0, 5)),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _showDailyRevenue(context, data, auth),
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Doanh thu theo ngày'),
        ),
      ],
    );
  }
}

// Tiền giữ BigInt; chỉ chuyển tỷ lệ đã giới hạn sang double để vẽ tọa độ.
/// Vẽ đường và vùng doanh thu trên canvas.
class _RevenuePainter extends CustomPainter {
  /// Khởi tạo _RevenuePainter với các dữ liệu và phụ thuộc được truyền vào.
  _RevenuePainter(
    this.points, {
    required this.line,
    required this.fill,
    required this.grid,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<RevenuePoint> points;
  final Color line, fill, grid;
  // ==================== GIAO DIỆN ====================
  /// paint: Vẽ dữ liệu biểu đồ lên canvas theo kích thước khả dụng.
  @override
  void paint(Canvas canvas, Size size) {
    const inset = 6.0;
    final bottom = size.height - inset;
    final height = size.height - inset * 2;
    final max = points.fold(
      BigInt.one,
      (value, p) => p.amount > value ? p.amount : value,
    );
    for (var i = 0; i < 4; i++) {
      final y = inset + height * i / 3;
      canvas.drawLine(
        Offset(inset, y),
        Offset(size.width - inset, y),
        Paint()
          ..color = grid
          ..strokeWidth = 1,
      );
    }
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = inset + (size.width - inset * 2) * i / (points.length - 1);
      final ratio =
          (points[i].amount * BigInt.from(10000) ~/ max).toInt() / 10000;
      final y = bottom - height * ratio;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final area = Path.from(path)
      ..lineTo(size.width - inset, bottom)
      ..lineTo(inset, bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// shouldRepaint: Kiểm tra dữ liệu vẽ thay đổi để quyết định vẽ lại.
  @override
  bool shouldRepaint(covariant _RevenuePainter old) =>
      old.points != points ||
      old.line != line ||
      old.fill != fill ||
      old.grid != grid;
}

/// Thành phần ManagerInventoryScreen dùng cho dashboard, biểu đồ doanh thu và danh sách cảnh báo kho, hạn dùng.
class ManagerInventoryScreen extends StatefulWidget {
  /// Khởi tạo ManagerInventoryScreen với các dữ liệu và phụ thuộc được truyền vào.
  const ManagerInventoryScreen({
    super.key,
    required this.auth,
    required this.expiring,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final bool expiring;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<ManagerInventoryScreen> createState() => _ManagerInventoryScreenState();
}

/// Trạng thái và vòng đời của widget ManagerInventoryScreen.
class _ManagerInventoryScreenState extends State<ManagerInventoryScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final api = ManagerApi(widget.auth.api);
  late final owner = widget.auth.user!.id;
  final List<ManagerStockItem> items = [];
  bool loading = false;
  int page = 0, pages = 0, total = 0;
  String? error;
  DateTime? asOf;

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      mounted &&
      widget.auth.stage == AuthStage.authenticated &&
      widget.auth.user?.id == owner &&
      widget.auth.user?.role == AppRole.manager;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(sessionChanged);
    load(reset: true);
  }

  /// sessionChanged: Đồng bộ state và dữ liệu riêng tư khi phiên người dùng thay đổi.
  void sessionChanged() {
    if (!active) {
      items.clear();
      if (mounted) setState(() {});
    }
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    widget.auth.removeListener(sessionChanged);
    super.dispose();
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load({bool reset = false}) async {
    if (!active || loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    final next = reset ? 1 : page + 1;
    try {
      final data = await api.stock(
        expiring: widget.expiring,
        page: next,
        perPage: 20,
      );
      if (!active) return;
      setState(() {
        if (reset) items.clear();
        items.addAll(data.items);
        page = data.page;
        pages = data.pages;
        total = data.total;
        asOf = data.asOf;
      });
    } on ApiException catch (e) {
      if (active) {
        setState(() {
          error = e.message;
          if ([401, 403].contains(e.status)) items.clear();
        });
      }
    } finally {
      if (active) setState(() => loading = false);
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dashboard, biểu đồ doanh thu và danh sách cảnh báo kho, hạn dùng.
  @override
  Widget build(BuildContext context) {
    if (!active) return const SizedBox.shrink();
    return Scaffold(
      // Nền chung các màn quản lý.
      backgroundColor: _c(context, ManagerDashboardColors.background),
      appBar: AppBar(
        title: Text(widget.expiring ? 'Lô sắp hết hạn' : 'Thuốc tồn kho thấp'),
        // Nền thanh ứng dụng.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Nền thanh ứng dụng.
          ManagerDashboardColors.headerBackground,
        ),
        // Tiêu đề thanh ứng dụng.
        foregroundColor: AppColors.resolveHeader(
          context,
          // Tiêu đề thanh ứng dụng.
          ManagerDashboardColors.headerText,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => load(reset: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: _padding(context),
          children: [
            if (!loading || items.isNotEmpty) ...[
              _Heading(
                '$total ${widget.expiring ? 'lô' : 'thuốc'} cần theo dõi',
                small: true,
              ),
              const SizedBox(height: 8),
            ],
            _Caption(
              widget.expiring
                  ? 'Các lô còn tồn, hết hạn trong 30 ngày, gồm hôm nay.'
                  : 'Các thuốc dưới ngưỡng tồn theo quy tắc trên Web.',
            ),
            if (asOf != null) _Caption('Mốc ngày: ${managerDateLabel(asOf!)}'),
            const SizedBox(height: 16),
            if (loading) const _Loading('Đang tải danh sách…'),
            if (error != null)
              _Error(error!, onRetry: () => load(reset: page == 0)),
            if (items.isEmpty && !loading && error == null)
              const _Caption('Không có mục cần theo dõi.'),
            for (final item in items) _StockRow(item: item, asOf: asOf),
            if (page < pages)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton(
                  onPressed: loading ? null : () => load(),
                  child: const Text('Tải thêm'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Thông tin thuốc hoặc lô trong danh sách cảnh báo kho.
class _StockRow extends StatelessWidget {
  /// Khởi tạo _StockRow với các dữ liệu và phụ thuộc được truyền vào.
  const _StockRow({required this.item, this.asOf});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ManagerStockItem item;
  final DateTime? asOf;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông tin thuốc hoặc lô trong danh sách cảnh báo kho.
  @override
  Widget build(BuildContext context) {
    final remaining = item.expiry != null && asOf != null
        ? item.expiry!.difference(asOf!).inDays
        : null;
    final uri = Uri.tryParse(item.image);
    final image = Container(
      width: 60,
      height: 68,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        // Nền khung ảnh thuốc.
        color: _c(context, ManagerDashboardColors.imageBackground),
        borderRadius: BorderRadius.circular(10),
        // Đường lưới và viền nội dung.
        border: Border.all(color: _c(context, ManagerDashboardColors.border)),
      ),
      child: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? Image.network(
              item.image,
              fit: BoxFit.contain,
              semanticLabel: 'Ảnh ${item.name}',
              errorBuilder: (_, _, _) => Icon(
                Icons.medication_outlined,
                // Biểu tượng ảnh chưa khả dụng.
                color: _c(context, ManagerDashboardColors.imagePlaceholder),
              ),
            )
          : Semantics(
              label: 'Chưa có ảnh ${item.name}',
              child: Icon(
                Icons.medication_outlined,
                // Biểu tượng ảnh chưa khả dụng.
                color: _c(context, ManagerDashboardColors.imagePlaceholder),
              ),
            ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        // Nền các dòng thuốc/lô để phân biệt từng mục.
        color: _c(context, ManagerDashboardColors.rowBackground),
        borderRadius: BorderRadius.circular(12),
        // Đường lưới và viền nội dung.
        border: Border.all(color: _c(context, ManagerDashboardColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        // Tiêu đề và tên thuốc.
                        color: _c(context, ManagerDashboardColors.title),
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (item.batch != null)
                      _Caption('Lô ${item.batch}')
                    else
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Tồn: ${item.quantity}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _c(
                                context,
                                // Biểu tượng và số cảnh báo kho.
                                ManagerDashboardColors.warning,
                              ),
                            ),
                          ),
                          _Caption('Ngưỡng tồn: ${item.threshold}'),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (item.expiry != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _c(
                      context,
                      // Nền biểu tượng cảnh báo kho.
                      ManagerDashboardColors.warningBackground,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Tồn: ${item.quantity}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      // Biểu tượng và số cảnh báo kho.
                      color: _c(context, ManagerDashboardColors.warning),
                    ),
                  ),
                ),
              if (item.expiry != null)
                _Caption('HSD ${managerDateLabel(item.expiry!)}'),
              if (remaining != null)
                _Caption(
                  remaining == 0 ? 'Hết hạn hôm nay' : 'Còn $remaining ngày',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// _showDailyRevenue: Mở sheet giới hạn chiều cao để xem doanh thu từng ngày.
void _showDailyRevenue(
  BuildContext context,
  ManagerRevenue data,
  AuthController auth,
) {
  final owner = auth.user!.id;
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => ListenableBuilder(
      listenable: auth,
      builder: (context, _) =>
          auth.stage == AuthStage.authenticated &&
              auth.user?.id == owner &&
              auth.user?.role == AppRole.manager
          ? DraggableScrollableSheet(
              expand: false,
              initialChildSize: .65,
              minChildSize: .35,
              maxChildSize: .9,
              builder: (context, scroll) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                    child: Row(
                      children: [
                        const Expanded(child: Icon(Icons.drag_handle)),
                        IconButton(
                          tooltip: 'Đóng bảng doanh thu',
                          onPressed: () => Navigator.pop(sheet),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Heading('Doanh thu theo ngày', small: true),
                        const SizedBox(height: 8),
                        Text(
                          formatVnd(data.total),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            // Tổng doanh thu và đường biểu đồ.
                            color: _c(context, ManagerDashboardColors.revenue),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _Caption(
                          '${data.points.length} ngày · Vuốt để xem chi tiết',
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      itemCount: data.points.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        // Đường lưới và viền nội dung.
                        color: _c(context, ManagerDashboardColors.border),
                      ),
                      itemBuilder: (context, index) {
                        final point =
                            data.points[data.points.length - 1 - index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _Caption(managerDateLabel(point.date)),
                              Text(
                                formatVnd(point.amount),
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _c(
                                    context,
                                    // Tiêu đề và tên thuốc.
                                    ManagerDashboardColors.title,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    ),
  );
}

/// Khung nhóm nội dung theo thiết kế của màn hình.
class _Panel extends StatelessWidget {
  /// Khởi tạo _Panel với các dữ liệu và phụ thuộc được truyền vào.
  const _Panel({required this.child});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung nhóm nội dung theo thiết kế của màn hình.
  @override
  Widget build(BuildContext context) => Material(
    // Bề mặt biểu đồ và nhóm cảnh báo.
    color: _c(context, ManagerDashboardColors.surface),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      // Đường lưới và viền nội dung.
      side: BorderSide(color: _c(context, ManagerDashboardColors.border)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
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
        fontSize: small ? 20 : 26,
        height: 1.4,
        fontWeight: FontWeight.w600,
        // Tiêu đề và tên thuốc.
        color: _c(context, ManagerDashboardColors.title),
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
      // Khoảng ngày, đơn vị và chú thích.
      color: _c(context, ManagerDashboardColors.caption),
    ),
  );
}

/// Trạng thái đang tải dữ liệu.
class _Loading extends StatelessWidget {
  /// Khởi tạo _Loading với các dữ liệu và phụ thuộc được truyền vào.
  const _Loading(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Trạng thái đang tải dữ liệu.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          // Chỉ báo tải dữ liệu.
          color: _c(context, ManagerDashboardColors.progress),
        ),
        const SizedBox(height: 8),
        _Caption(text),
      ],
    ),
  );
}

/// Thông báo lỗi và thao tác thử lại.
class _Error extends StatelessWidget {
  /// Khởi tạo _Error với các dữ liệu và phụ thuộc được truyền vào.
  const _Error(this.text, {required this.onRetry});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  final VoidCallback onRetry;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông báo lỗi và thao tác thử lại.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          text,
          // Thông báo lỗi.
          style: TextStyle(color: _c(context, ManagerDashboardColors.error)),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Thử lại')),
    ],
  );
}
