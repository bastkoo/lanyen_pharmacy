import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/constants/app_roles.dart';
import '../../models/catalog.dart';
import '../../models/manager_dashboard.dart';
import '../auth/auth_controller.dart';
import 'manager_dashboard_controller.dart';

class ManagerDashboardColors {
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
  static const warning = Color.fromARGB(255, 195, 19, 19);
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

Color _c(BuildContext context, Color value) =>
    AppColors.resolve(context, value);
EdgeInsets _padding(BuildContext context) => EdgeInsets.symmetric(
  horizontal: ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(
    20.0,
    double.infinity,
  ),
  vertical: 24,
);

class ManagerDashboardScreen extends StatelessWidget {
  const ManagerDashboardScreen({super.key, required this.controller});
  final ManagerDashboardController controller;
  void open(BuildContext context, bool expiring) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ManagerInventoryScreen(auth: controller.auth, expiring: expiring),
        ),
      );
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
                          ? ManagerDashboardColors.filterText
                          : ManagerDashboardColors.caption,
                    ),
                  ),
                  checkmarkColor: _c(
                    context,
                    ManagerDashboardColors.filterText,
                  ),
                  selected: controller.days == entry.key,
                  selectedColor: _c(
                    context,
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
                const SizedBox(height: 20),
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

class _OverviewStats extends StatelessWidget {
  const _OverviewStats({required this.controller});
  final ManagerDashboardController controller;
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.icon,
    required this.value,
    required this.caption,
    this.compact = false,
  });
  final String label, value, caption;
  final IconData icon;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final number = Text(
      value,
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: _c(context, ManagerDashboardColors.revenue),
      ),
    );
    final title = Text(
      label,
      style: TextStyle(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: _c(context, ManagerDashboardColors.title),
      ),
    );
    return Material(
      color: _c(context, ManagerDashboardColors.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: _c(context, ManagerDashboardColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: compact
            ? Row(
                children: [
                  Icon(
                    icon,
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

class _RevenueView extends StatelessWidget {
  const _RevenueView({required this.data, required this.auth});
  final ManagerRevenue data;
  final AuthController auth;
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
                line: _c(context, ManagerDashboardColors.revenue),
                fill: _c(context, ManagerDashboardColors.chartFill),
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
class _RevenuePainter extends CustomPainter {
  _RevenuePainter(
    this.points, {
    required this.line,
    required this.fill,
    required this.grid,
  });
  final List<RevenuePoint> points;
  final Color line, fill, grid;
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

  @override
  bool shouldRepaint(covariant _RevenuePainter old) =>
      old.points != points ||
      old.line != line ||
      old.fill != fill ||
      old.grid != grid;
}

class ManagerInventoryScreen extends StatefulWidget {
  const ManagerInventoryScreen({
    super.key,
    required this.auth,
    required this.expiring,
  });
  final AuthController auth;
  final bool expiring;
  @override
  State<ManagerInventoryScreen> createState() => _ManagerInventoryScreenState();
}

class _ManagerInventoryScreenState extends State<ManagerInventoryScreen> {
  late final api = ManagerApi(widget.auth.api);
  late final owner = widget.auth.user!.id;
  final List<ManagerStockItem> items = [];
  bool loading = false;
  int page = 0, pages = 0, total = 0;
  String? error;
  DateTime? asOf;
  bool get active =>
      mounted &&
      widget.auth.stage == AuthStage.authenticated &&
      widget.auth.user?.id == owner &&
      widget.auth.user?.role == AppRole.manager;
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(sessionChanged);
    load(reset: true);
  }

  void sessionChanged() {
    if (!active) {
      items.clear();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    widget.auth.removeListener(sessionChanged);
    super.dispose();
  }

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

  @override
  Widget build(BuildContext context) {
    if (!active) return const SizedBox.shrink();
    return Scaffold(
      backgroundColor: _c(context, ManagerDashboardColors.background),
      appBar: AppBar(
        title: Text(widget.expiring ? 'Lô sắp hết hạn' : 'Thuốc tồn kho thấp'),
        backgroundColor: AppColors.resolveHeader(
          context,
          ManagerDashboardColors.headerBackground,
        ),
        foregroundColor: AppColors.resolveHeader(
          context,
          ManagerDashboardColors.headerText,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => load(reset: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: _padding(context),
          children: [
            _Heading(
              '$total ${widget.expiring ? 'lô' : 'thuốc'} cần theo dõi',
              small: true,
            ),
            const SizedBox(height: 8),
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

class _StockRow extends StatelessWidget {
  const _StockRow({required this.item, this.asOf});
  final ManagerStockItem item;
  final DateTime? asOf;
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
        color: _c(context, ManagerDashboardColors.imageBackground),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _c(context, ManagerDashboardColors.border)),
      ),
      child: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? Image.network(
              item.image,
              fit: BoxFit.contain,
              semanticLabel: 'Ảnh ${item.name}',
              errorBuilder: (_, _, _) => Icon(
                Icons.medication_outlined,
                color: _c(context, ManagerDashboardColors.imagePlaceholder),
              ),
            )
          : Semantics(
              label: 'Chưa có ảnh ${item.name}',
              child: Icon(
                Icons.medication_outlined,
                color: _c(context, ManagerDashboardColors.imagePlaceholder),
              ),
            ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _c(context, ManagerDashboardColors.rowBackground),
        borderRadius: BorderRadius.circular(12),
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
                      ManagerDashboardColors.warningBackground,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Tồn: ${item.quantity}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
    color: _c(context, ManagerDashboardColors.surface),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _c(context, ManagerDashboardColors.border)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.small = false});
  final String text;
  final bool small;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: small ? 20 : 26,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: _c(context, ManagerDashboardColors.title),
      ),
    ),
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.5,
      color: _c(context, ManagerDashboardColors.caption),
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          color: _c(context, ManagerDashboardColors.progress),
        ),
        const SizedBox(height: 8),
        _Caption(text),
      ],
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error(this.text, {required this.onRetry});
  final String text;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: TextStyle(color: _c(context, ManagerDashboardColors.error)),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Thử lại')),
    ],
  );
}
