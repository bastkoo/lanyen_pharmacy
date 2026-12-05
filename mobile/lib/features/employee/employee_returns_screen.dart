import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/employee_order.dart';
import '../../models/employee_return.dart';
import '../auth/auth_controller.dart';
import 'employee_orders_controller.dart';
import 'employee_returns_controller.dart';

class EmployeeReturnsColors {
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
  // Nền bộ lọc được chọn kế thừa Theme và trạng thái Material.
  static const Color? selectedFilterBackground = null;
  // Dấu tích bộ lọc được chọn kế thừa Theme.
  static const Color? selectedFilterCheck = null;
}

Color _color(BuildContext context, Color value) =>
    AppColors.resolve(context, value);

// Giữ vùng đọc gọn trên tablet, vẫn đủ khoảng thở trên điện thoại.
EdgeInsets _pagePadding(BuildContext context) {
  final horizontal = ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(
    24.0,
    double.infinity,
  );
  return EdgeInsets.symmetric(horizontal: horizontal, vertical: 24);
}

// Danh sách đổi trả có controller riêng để không làm đổi bộ lọc Xử lý đơn.
class EmployeeReturnsScreen extends StatefulWidget {
  const EmployeeReturnsScreen({super.key, required this.auth});
  final AuthController auth;
  @override
  State<EmployeeReturnsScreen> createState() => _EmployeeReturnsScreenState();
}

class _EmployeeReturnsScreenState extends State<EmployeeReturnsScreen> {
  late final EmployeeOrdersController controller;
  @override
  void initState() {
    super.initState();
    controller = EmployeeOrdersController(widget.auth)..status = 'delivered';
    controller.load(reset: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> open(EmployeeOrderPreview order) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            EmployeeReturnDetailScreen(auth: widget.auth, id: order.id!),
      ),
    );
    if (mounted) controller.load(reset: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => RefreshIndicator(
      color: EmployeeReturnsColors.refreshProgress,
      onRefresh: () => controller.load(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _pagePadding(context),
        children: [
          const _Heading('Tiếp nhận đổi trả'),
          const SizedBox(height: 8),
          const _Caption(
            'Tìm đơn hàng, chọn đúng món và số lượng khách muốn trả.',
          ),
          const SizedBox(height: 24),
          TextField(
            onSubmitted: controller.searchFor,
            maxLength: 100,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Tìm đơn hàng',
              helperText: 'Nhập mã đơn, tên hoặc số điện thoại rồi nhấn tìm.',
              helperMaxLines: 3,
              prefixIcon: Icon(Icons.search),
              prefixIconColor: EmployeeReturnsColors.searchIcon,
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const {
                'delivered': 'Đã giao',
                'returns': 'Đã đổi trả',
              }.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: controller.status == entry.key,
                  onSelected: (_) => controller.filter(entry.key),
                  selectedColor: EmployeeReturnsColors.selectedFilterBackground,
                  checkmarkColor: EmployeeReturnsColors.selectedFilterCheck,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _Guide(
            controller.status == 'delivered'
                ? 'Các đơn đã giao có thể tiếp nhận đổi trả. Khách có thể trả riêng từng món hoặc một phần số lượng đã mua.'
                : 'Các đơn đã có giao dịch đổi trả. Mở đơn để xem lịch sử hoặc tiếp nhận phần còn lại.',
          ),
          const SizedBox(height: 24),
          if (controller.total != null)
            _Caption(
              '${controller.total} đơn hàng · Đã tải ${controller.orders?.length ?? 0}',
            ),
          if (controller.loading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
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
              onPressed: controller.loading ? null : () => controller.load(),
              child: const Text('Tải thêm đơn hàng'),
            ),
          ],
        ],
      ),
    ),
  );
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onOpen});
  final EmployeeOrderPreview order;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => _Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              'Đơn ${order.reference}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: _color(context, EmployeeReturnsColors.title),
              ),
            ),
            Text(
              order.statusLabel,
              style: TextStyle(
                color: _color(context, EmployeeReturnsColors.guideForeground),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          order.customerName.isEmpty
              ? 'Khách hàng chưa có tên'
              : order.customerName,
        ),
        if (order.customerPhone?.isNotEmpty == true)
          _Caption(order.customerPhone!),
        const SizedBox(height: 8),
        _Caption('Đặt lúc ${order.placedAtLabel}'),
        const SizedBox(height: 12),
        Text(
          'Tổng thanh toán: ${formatVnd(order.total!)}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: _color(context, EmployeeReturnsColors.amount),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onOpen,
          icon: const Icon(Icons.assignment_return_outlined),
          label: const Text('Xem đơn & tiếp nhận'),
        ),
      ],
    ),
  );
}

class EmployeeReturnDetailScreen extends StatefulWidget {
  const EmployeeReturnDetailScreen({
    super.key,
    required this.auth,
    required this.id,
  });
  final AuthController auth;
  final String id;
  @override
  State<EmployeeReturnDetailScreen> createState() =>
      _EmployeeReturnDetailScreenState();
}

class _EmployeeReturnDetailScreenState
    extends State<EmployeeReturnDetailScreen> {
  late final EmployeeReturnController controller;
  @override
  void initState() {
    super.initState();
    controller = EmployeeReturnController(widget.auth, widget.id)..load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> choose(EmployeeReturnLine line) async {
    final quantity = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReturnQuantitySheet(line: line),
    );
    if (quantity != null && mounted) await controller.submit(line, quantity);
  }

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
          backgroundColor: _color(context, EmployeeReturnsColors.background),
          appBar: AppBar(
            title: const Text('Chi tiết đổi trả'),
            backgroundColor: AppColors.resolveHeader(
              context,
              EmployeeReturnsColors.header,
            ),
            foregroundColor: AppColors.resolveHeader(
              context,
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
                  _Heading('Đơn ${data.order.reference}'),
                  const SizedBox(height: 8),
                  Text(
                    data.order.customerName.isEmpty
                        ? 'Khách hàng chưa có tên'
                        : data.order.customerName,
                  ),
                  if (data.order.customerPhone != null)
                    _Caption(data.order.customerPhone!),
                  _Caption(
                    '${data.order.statusLabel} · ${data.order.placedAtLabel}',
                  ),
                  const SizedBox(height: 16),
                  _Surface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Caption('Tổng thanh toán của đơn gốc'),
                        Text(
                          formatVnd(data.order.total!),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: _color(
                              context,
                              EmployeeReturnsColors.amount,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const _Caption(
                          'Giá trị tiếp nhận từng món được tính từ số tiền sau giảm của đơn gốc.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (!data.canReturn)
                    const _Guide(
                      'Dữ liệu đơn cũ cần được kiểm tra trước khi tiếp nhận. Chưa thể xác định số lượng còn lại và số tiền hoàn chính xác.',
                      warning: true,
                    )
                  else
                    const _Guide(
                      '1. Chọn món cần trả.\n2. Nhập số lượng khách trả.\n3. Kiểm tra số tiền và xác nhận. Mỗi lần chỉ ghi nhận một món.',
                    ),
                  const SizedBox(height: 24),
                  const _Heading('Sản phẩm trong đơn', small: true),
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

class _ReturnLineTile extends StatelessWidget {
  const _ReturnLineTile({
    required this.line,
    required this.verified,
    required this.enabled,
    required this.onChoose,
  });
  final EmployeeReturnLine line;
  final bool verified, enabled;
  final VoidCallback onChoose;
  @override
  Widget build(BuildContext context) => _Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          line.product.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: _color(context, EmployeeReturnsColors.title),
          ),
        ),
        const SizedBox(height: 8),
        _Caption('Đã mua: ${line.product.quantity} ${line.product.unit}'),
        if (verified) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text('Đã trả: ${line.returned}'),
              Text(
                'Còn lại: ${line.remaining}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _color(context, EmployeeReturnsColors.guideForeground),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (line.remaining > 0)
            FilledButton.icon(
              onPressed: enabled ? onChoose : null,
              icon: const Icon(Icons.assignment_return_outlined),
              label: const Text('Chọn số lượng trả'),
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
class _ReturnQuantitySheet extends StatefulWidget {
  const _ReturnQuantitySheet({required this.line});
  final EmployeeReturnLine line;
  @override
  State<_ReturnQuantitySheet> createState() => _ReturnQuantitySheetState();
}

class _ReturnQuantitySheetState extends State<_ReturnQuantitySheet> {
  final input = TextEditingController(text: '1');
  int? quantity = 1;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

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
          Text(widget.line.product.title),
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

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({required this.receipt, required this.data});
  final EmployeeReturnReceipt receipt;
  final EmployeeReturnDetail data;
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
    String two(int value) => value.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: _color(context, EmployeeReturnsColors.divider)),
          Text(name),
          _Caption(
            'Số lượng trả: ${receipt.quantity} · ${two(time.day)}/${two(time.month)}/${time.year} ${two(time.hour)}:${two(time.minute)}',
          ),
          Text(
            'Giá trị ghi nhận: ${formatVnd(receipt.amount)}',
            style: TextStyle(
              color: _color(context, EmployeeReturnsColors.amount),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _color(context, EmployeeReturnsColors.orderSurface),
      border: Border.all(color: _color(context, EmployeeReturnsColors.divider)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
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
        fontSize: small ? 20 : 24,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: _color(context, EmployeeReturnsColors.title),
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
      color: _color(context, EmployeeReturnsColors.caption),
    ),
  );
}

class _Guide extends StatelessWidget {
  const _Guide(this.text, {this.warning = false});
  final String text;
  final bool warning;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      color: _color(
        context,
        warning
            ? EmployeeReturnsColors.warningBackground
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
                ? EmployeeReturnsColors.warning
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
                    ? EmployeeReturnsColors.warning
                    : EmployeeReturnsColors.guideForeground,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Feedback extends StatelessWidget {
  const _Feedback(this.text, {this.error = false});
  final String text;
  final bool error;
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
                ? EmployeeReturnsColors.error
                : EmployeeReturnsColors.guideForeground,
          ),
        ),
      ),
    ),
  );
}
