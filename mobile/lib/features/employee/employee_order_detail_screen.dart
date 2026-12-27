// employee_order_detail_screen.dart — Chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../../models/employee_order.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn; giữ nguyên các slot và chú thích màu hiện có.
class EmployeeOrderDetailColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  EmployeeOrderDetailColors._();
  // Nền trang chi tiết.
  static const background = AppColors.background;
  // Nền thanh tiêu đề.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ và nút trở lại trên thanh tiêu đề.
  static const headerForeground = AppColors.appBarForeground;
  // Nền từng nhóm thông tin.
  static const sectionBackground = AppColors.surface;
  // Tiêu đề nhóm thông tin.
  static const sectionTitle = AppColors.textPrimary;
  // Viền nhóm và đường phân cách sản phẩm.
  static const divider = AppColors.border;
  // Nhãn trường thông tin.
  static const fieldLabel = AppColors.textSecondary;
  // Giá trị trường thông tin.
  static const fieldValue = AppColors.textPrimary;
  // Nền nhãn đơn chờ xử lý.
  static const waitingBackground = AppColors.warningBackground;
  // Chữ và biểu tượng đơn chờ xử lý.
  static const waitingText = AppColors.warning;
  // Nền nhãn đơn đang giao.
  static const shippingBackground = AppColors.primaryLight;
  // Chữ và biểu tượng đơn đang giao.
  static const shippingText = AppColors.primaryDark;
  // Thời gian đặt đơn.
  static const placedAt = AppColors.textSecondary;
  // Tên sản phẩm trong đơn.
  static const productName = AppColors.textPrimary;
  // Đơn vị, số lượng và đơn giá đã lưu.
  static const productMetadata = AppColors.textSecondary;
  // Thành tiền mỗi dòng sản phẩm.
  static const productTotal = AppColors.primaryDark;
  // Nền ảnh sản phẩm, tách khỏi bề mặt nhóm.
  static const imageBackground = AppColors.background;
  // Biểu tượng thay thế ảnh thiếu hoặc không tải được.
  static const imagePlaceholder = AppColors.textSecondary;
  // Tổng thanh toán cuối đơn.
  static const paymentTotal = AppColors.primaryDark;
  // Chữ và biểu tượng đã thanh toán.
  static const paymentPaid = AppColors.success;
  // Chữ và biểu tượng chưa thanh toán.
  static const paymentUnpaid = AppColors.error;
  // Nền trạng thái đã thanh toán.
  static const paymentPaidBackground = AppColors.primaryLight;
  // Nền trạng thái chưa thanh toán.
  static const paymentUnpaidBackground = AppColors.errorBackground;
  // Biểu tượng phương thức thanh toán.
  static const paymentMethodIcon = AppColors.primaryDark;
  // Nền biểu tượng phương thức thanh toán.
  static const paymentMethodBackground = AppColors.primaryLight;
  // Nội dung ghi chú đặt hàng.
  static const note = AppColors.textPrimary;
  // Thông báo khi chưa có chi tiết sản phẩm.
  static const missingItems = AppColors.textSecondary;
  // Lỗi làm mới chi tiết đơn.
  static const readError = AppColors.error;
}

/// Thành phần EmployeeOrderDetailScreen dùng cho chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
class EmployeeOrderDetailScreen extends StatefulWidget {
  /// Khởi tạo EmployeeOrderDetailScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeOrderDetailScreen({
    super.key,
    required this.order,
    this.onRefresh,
    this.error,
    this.onUpdate,
    this.onCancel,
    this.busy = false,
    this.blocked = false,
    this.actionMessage,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  final Future<void> Function()? onRefresh;
  final String? error, actionMessage;
  final bool busy, blocked;
  final Future<void> Function(EmployeeOrderPreview)? onUpdate, onCancel;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeOrderDetailScreen> createState() =>
      _EmployeeOrderDetailScreenState();
}

/// Trạng thái và vòng đời của widget EmployeeOrderDetailScreen.
class _EmployeeOrderDetailScreenState extends State<EmployeeOrderDetailScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  bool confirming = false;

  /// confirm: Mở xác nhận trước thao tác thay đổi đơn hàng.
  Future<void> confirm(
    EmployeeOrderPreview order, {
    required bool cancel,
  }) async {
    if (confirming || widget.busy || widget.blocked) return;
    confirming = true;
    var decided = false;

    /// finish: Yêu cầu kết thúc hội thoại sau khi nhân viên xác nhận.
    void finish(BuildContext dialogContext, bool value) {
      if (decided) return;
      decided = true;
      Navigator.pop(dialogContext, value);
    }

    final target = order.nextStatus;
    final label = cancel
        ? 'Hủy đơn'
        : target == 3
        ? 'Đã giao'
        : 'Chuyển sang Đang giao';
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text('$label ${order.reference}?'),
        content: SingleChildScrollView(
          child: Text(
            cancel
                ? 'Đơn sẽ chuyển sang Đã hủy. Hệ thống xử lý hoàn xu, số lượng ưu đãi và tồn kho theo dữ liệu đã lưu của đơn.'
                : target == 3
                ? 'Xác nhận khách đã nhận hàng và đã thanh toán. Đơn sẽ được đánh dấu Đã giao và Đã thanh toán.'
                : 'Xác nhận chuyển đơn sang Đang giao. Trạng thái thanh toán hiện tại được giữ nguyên.',
          ),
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
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => finish(context, false),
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
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => finish(context, true),
                  child: Text('Xác nhận', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    confirming = false;
    if (!mounted ||
        approved != true ||
        widget.busy ||
        widget.blocked ||
        widget.order.status != order.status) {
      return;
    }
    if (cancel) {
      await widget.onCancel?.call(order);
    } else {
      await widget.onUpdate?.call(order);
    }
  }

  /// order: Lấy thông tin đơn đang được màn hình sử dụng.
  EmployeeOrderPreview get order => widget.order;

  /// onRefresh: Cung cấp thao tác đọc lại dữ liệu chi tiết hiện tại.
  Future<void> Function()? get onRefresh => widget.onRefresh;

  /// error: Lấy lỗi hiện tại để hiển thị trong vùng nội dung.
  String? get error => widget.error;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('employee-order-detail'),
    // Nền trang chi tiết.
    backgroundColor: AppColors.resolve(
      context,
      // Nền trang chi tiết.
      EmployeeOrderDetailColors.background,
    ),
    appBar: AppBar(
      title: Text(
        'Đơn hàng số ${order.reference.startsWith('#') ? '' : '#'}${order.reference}',
      ),
      // Nền thanh tiêu đề.
      backgroundColor: AppColors.resolveHeader(
        context,
        // Nền thanh tiêu đề.
        EmployeeOrderDetailColors.headerBackground,
      ),
      // Chữ và nút trở lại trên thanh tiêu đề.
      foregroundColor: AppColors.resolveHeader(
        context,
        // Chữ và nút trở lại trên thanh tiêu đề.
        EmployeeOrderDetailColors.headerForeground,
      ),
    ),
    bottomNavigationBar:
        (order.canCancel && widget.onCancel != null) ||
            (order.nextStatus != null && widget.onUpdate != null) ||
            widget.actionMessage != null
        ? _OrderActions(
            order: order,
            busy: widget.busy,
            blocked: widget.blocked,
            message: widget.actionMessage,
            onReload: onRefresh,
            onCancel: widget.onCancel == null
                ? null
                : () => confirm(order, cancel: true),
            onUpdate: widget.onUpdate == null
                ? null
                : () => confirm(order, cancel: false),
          )
        : null,
    body: RefreshIndicator(
      onRefresh: onRefresh ?? () async {},
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Chưa thể cập nhật: $error\nĐang hiển thị dữ liệu lần tải trước.',
                        style: TextStyle(
                          // Lỗi làm mới chi tiết đơn.
                          color: AppColors.resolve(
                            context,
                            // Lỗi làm mới chi tiết đơn.
                            EmployeeOrderDetailColors.readError,
                          ),
                        ),
                      ),
                    ),
                  _OrderSummary(order: order),
                  const SizedBox(height: 20),
                  _DetailSection(
                    title: order.items == null
                        ? 'Sản phẩm đã đặt'
                        : 'Sản phẩm đã đặt (${order.items!.length})',
                    child: order.items == null || order.items!.isEmpty
                        ? Text(
                            order.items == null
                                ? 'Chi tiết sản phẩm chưa có dữ liệu.'
                                : 'Đơn hàng không có dòng sản phẩm.',
                            style: TextStyle(
                              // Thông báo khi chưa có chi tiết sản phẩm.
                              color: AppColors.resolve(
                                context,
                                // Thông báo khi chưa có chi tiết sản phẩm.
                                EmployeeOrderDetailColors.missingItems,
                              ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < order.items!.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _OrderedProduct(item: order.items![i]),
                              ],
                            ],
                          ),
                  ),
                  _DetailSection(
                    title: 'Khách hàng',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _InfoField(label: 'Họ tên', value: order.customerName),
                        _InfoField(
                          label: 'Số điện thoại',
                          value: order.customerPhone,
                        ),
                      ],
                    ),
                  ),
                  _DetailSection(
                    title: 'Thông tin nhận hàng',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _InfoField(
                          label: 'Hình thức nhận hàng',
                          value: order.receiptLabel,
                        ),
                        _InfoField(label: 'Người nhận', value: order.recipient),
                        _InfoField(
                          label: 'Số điện thoại người nhận',
                          value: order.recipientPhone,
                        ),
                        _InfoField(
                          label: 'Địa chỉ nhận hàng',
                          value: order.address,
                        ),
                      ],
                    ),
                  ),
                  _DetailSection(
                    title: 'Thanh toán',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PaymentOverview(order: order),
                        Divider(
                          height: 24,
                          // Viền nhóm và đường phân cách sản phẩm.
                          color: AppColors.resolve(
                            context,
                            // Viền nhóm và đường phân cách sản phẩm.
                            EmployeeOrderDetailColors.divider,
                          ),
                        ),
                        _AmountRow(
                          label: 'Tổng tiền sản phẩm',
                          amount: order.original,
                        ),
                        _AmountRow(
                          label: 'Giảm giá',
                          amount: order.discount,
                          discount: true,
                        ),
                        const SizedBox(height: 8),
                        _AmountRow(
                          label: 'Tổng thanh toán',
                          amount: order.total,
                          prominent: true,
                        ),
                      ],
                    ),
                  ),
                  if (order.note?.trim().isNotEmpty == true)
                    _DetailSection(
                      title: 'Ghi chú',
                      child: Text(
                        order.note!,
                        style: TextStyle(
                          height: 1.6,
                          // Nội dung ghi chú đặt hàng.
                          color: AppColors.resolve(
                            context,
                            // Nội dung ghi chú đặt hàng.
                            EmployeeOrderDetailColors.note,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Thành phần _PaymentOverview dùng cho chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
class _PaymentOverview extends StatelessWidget {
  /// Khởi tạo _PaymentOverview với các dữ liệu và phụ thuộc được truyền vào.
  const _PaymentOverview({required this.order});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
  @override
  Widget build(BuildContext context) {
    final paid = order.paymentStatus == 1;
    final known = order.paymentStatus != null;
    // Chữ và biểu tượng đã thanh toán.
    final statusColor = AppColors.resolve(
      context,
      known
          ? (paid
                // Chữ và biểu tượng đã thanh toán.
                ? EmployeeOrderDetailColors.paymentPaid
                // Chữ và biểu tượng chưa thanh toán.
                : EmployeeOrderDetailColors.paymentUnpaid)
          // Nhãn trường thông tin.
          : EmployeeOrderDetailColors.fieldLabel,
    );
    final methodIcon = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        // Nền biểu tượng phương thức thanh toán.
        color: AppColors.resolve(
          context,
          // Nền biểu tượng phương thức thanh toán.
          EmployeeOrderDetailColors.paymentMethodBackground,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        order.paymentMethod == 1
            ? Icons.qr_code_2_rounded
            : Icons.payments_outlined,
        size: 28,
        // Biểu tượng phương thức thanh toán.
        color: AppColors.resolve(
          context,
          // Biểu tượng phương thức thanh toán.
          EmployeeOrderDetailColors.paymentMethodIcon,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final label = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hình thức thanh toán',
                  style: TextStyle(
                    fontSize: 12,
                    // Nhãn trường thông tin.
                    color: AppColors.resolve(
                      context,
                      // Nhãn trường thông tin.
                      EmployeeOrderDetailColors.fieldLabel,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  order.paymentLabel,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    // Giá trị trường thông tin.
                    color: AppColors.resolve(
                      context,
                      // Giá trị trường thông tin.
                      EmployeeOrderDetailColors.fieldValue,
                    ),
                  ),
                ),
              ],
            );
            if (MediaQuery.textScalerOf(context).scale(16) > 24 &&
                constraints.maxWidth < 400) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [methodIcon, const SizedBox(height: 12), label],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                methodIcon,
                const SizedBox(width: 12),
                Expanded(child: label),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            // Nền trạng thái đã thanh toán.
            color: AppColors.resolve(
              context,
              known
                  ? (paid
                        // Nền trạng thái đã thanh toán.
                        ? EmployeeOrderDetailColors.paymentPaidBackground
                        // Nền trạng thái chưa thanh toán.
                        : EmployeeOrderDetailColors.paymentUnpaidBackground)
                  // Nền ảnh sản phẩm, tách khỏi bề mặt nhóm.
                  : EmployeeOrderDetailColors.imageBackground,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                known
                    ? (paid ? Icons.check_circle_outline : Icons.error_outline)
                    : Icons.help_outline,
                color: statusColor,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.paymentStatusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Các nút xử lý đơn theo trạng thái và quyền hiện tại.
class _OrderActions extends StatelessWidget {
  /// Khởi tạo _OrderActions với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderActions({
    required this.order,
    required this.busy,
    required this.blocked,
    this.message,
    this.onReload,
    this.onCancel,
    this.onUpdate,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  final bool busy, blocked;
  final String? message;
  final Future<void> Function()? onReload;
  final VoidCallback? onCancel, onUpdate;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Các nút xử lý đơn theo trạng thái và quyền hiện tại.
  @override
  Widget build(BuildContext context) => Material(
    // Nền từng nhóm thông tin.
    color: AppColors.resolve(
      context,
      // Nền từng nhóm thông tin.
      EmployeeOrderDetailColors.sectionBackground,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            // Viền nhóm và đường phân cách sản phẩm.
            color: AppColors.resolve(
              context,
              // Viền nhóm và đường phân cách sản phẩm.
              EmployeeOrderDetailColors.divider,
            ),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Semantics(liveRegion: true, child: Text(message!)),
                    ),
                  if (blocked)
                    TextButton(
                      onPressed: busy ? null : onReload,
                      child: const Text('Tải lại để xác minh trạng thái'),
                    ),
                  if (order.canCancel || order.nextStatus != null)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final buttons = <Widget>[
                          if (order.canCancel && onCancel != null)
                            OutlinedButton.icon(
                              key: ValueKey(
                                'employee-cancel-${order.reference}',
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                                // Lỗi làm mới chi tiết đơn.
                                foregroundColor: AppColors.resolve(
                                  context,
                                  // Lỗi làm mới chi tiết đơn.
                                  EmployeeOrderDetailColors.readError,
                                ),
                              ),
                              onPressed: busy || blocked ? null : onCancel,
                              icon: const Icon(Icons.close_rounded, size: 20),
                              label: const Text('Hủy đơn'),
                            ),
                          if (order.nextStatus != null && onUpdate != null)
                            FilledButton.icon(
                              key: ValueKey(
                                'employee-update-${order.reference}',
                              ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: busy || blocked ? null : onUpdate,
                              icon: Icon(
                                order.nextStatus == 3
                                    ? Icons.check_circle_outline
                                    : Icons.local_shipping_outlined,
                                size: 20,
                              ),
                              label: Text(
                                order.nextStatus == 3 ? 'Đã giao' : 'Đang giao',
                              ),
                            ),
                        ];
                        return Row(
                          children: [
                            for (var i = 0; i < buttons.length; i++) ...[
                              if (i > 0) const SizedBox(width: 12),
                              Expanded(child: buttons[i]),
                            ],
                          ],
                        );
                      },
                    ),
                  if (busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tóm tắt giá trị và trạng thái đơn.
class _OrderSummary extends StatelessWidget {
  /// Khởi tạo _OrderSummary với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderSummary({required this.order});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tóm tắt giá trị và trạng thái đơn.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Đặt lúc ${order.placedAtLabel}',
        style: TextStyle(
          fontSize: 14,
          // Thời gian đặt đơn.
          color: AppColors.resolve(context, EmployeeOrderDetailColors.placedAt),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // Nền nhãn đơn chờ xử lý.
          color: AppColors.resolve(
            context,
            order.waiting
                // Nền nhãn đơn chờ xử lý.
                ? EmployeeOrderDetailColors.waitingBackground
                // Nền nhãn đơn đang giao.
                : EmployeeOrderDetailColors.shippingBackground,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              order.waiting
                  ? Icons.receipt_long_outlined
                  : Icons.local_shipping_outlined,
              // Chữ và biểu tượng đơn chờ xử lý.
              color: AppColors.resolve(
                context,
                order.waiting
                    // Chữ và biểu tượng đơn chờ xử lý.
                    ? EmployeeOrderDetailColors.waitingText
                    // Chữ và biểu tượng đơn đang giao.
                    : EmployeeOrderDetailColors.shippingText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                order.statusLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  // Chữ và biểu tượng đơn chờ xử lý.
                  color: AppColors.resolve(
                    context,
                    order.waiting
                        // Chữ và biểu tượng đơn chờ xử lý.
                        ? EmployeeOrderDetailColors.waitingText
                        // Chữ và biểu tượng đơn đang giao.
                        : EmployeeOrderDetailColors.shippingText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Khung một nhóm thông tin trong trang chi tiết đơn.
class _DetailSection extends StatelessWidget {
  /// Khởi tạo _DetailSection với các dữ liệu và phụ thuộc được truyền vào.
  const _DetailSection({required this.title, required this.child});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title;
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung một nhóm thông tin trong trang chi tiết đơn.
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      // Nền từng nhóm thông tin.
      color: AppColors.resolve(
        context,
        // Nền từng nhóm thông tin.
        EmployeeOrderDetailColors.sectionBackground,
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        // Viền nhóm và đường phân cách sản phẩm.
        color: AppColors.resolve(context, EmployeeOrderDetailColors.divider),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              // Tiêu đề nhóm thông tin.
              color: AppColors.resolve(
                context,
                // Tiêu đề nhóm thông tin.
                EmployeeOrderDetailColors.sectionTitle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

/// Thành phần _InfoField dùng cho chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
class _InfoField extends StatelessWidget {
  /// Khởi tạo _InfoField với các dữ liệu và phụ thuộc được truyền vào.
  const _InfoField({required this.label, required this.value});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final String? value;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            // Nhãn trường thông tin.
            color: AppColors.resolve(
              context,
              // Nhãn trường thông tin.
              EmployeeOrderDetailColors.fieldLabel,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value?.trim().isNotEmpty == true ? value! : 'Chưa có thông tin',
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            // Giá trị trường thông tin.
            color: AppColors.resolve(
              context,
              // Giá trị trường thông tin.
              EmployeeOrderDetailColors.fieldValue,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Thành phần _AmountRow dùng cho chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
class _AmountRow extends StatelessWidget {
  /// Khởi tạo _AmountRow với các dữ liệu và phụ thuộc được truyền vào.
  const _AmountRow({
    required this.label,
    required this.amount,
    this.discount = false,
    this.prominent = false,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final BigInt? amount;
  final bool discount, prominent;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn của nhân viên, xác nhận đổi trạng thái hoặc hủy đơn.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 6,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: prominent ? 16 : 14,
            fontWeight: prominent ? FontWeight.w600 : FontWeight.w400,
            // Giá trị trường thông tin.
            color: AppColors.resolve(
              context,
              // Giá trị trường thông tin.
              EmployeeOrderDetailColors.fieldValue,
            ),
          ),
        ),
        Text(
          amount == null
              ? 'Chưa có thông tin'
              : '${discount && amount! > BigInt.zero ? '−' : ''}${formatVnd(amount!)}',
          style: TextStyle(
            fontSize: prominent ? 20 : 14,
            fontWeight: prominent ? FontWeight.w600 : FontWeight.w400,
            // Tổng thanh toán cuối đơn.
            color: AppColors.resolve(
              context,
              prominent
                  // Tổng thanh toán cuối đơn.
                  ? EmployeeOrderDetailColors.paymentTotal
                  // Giá trị trường thông tin.
                  : EmployeeOrderDetailColors.fieldValue,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Thông tin một thuốc trong đơn của nhân viên.
class _OrderedProduct extends StatelessWidget {
  /// Khởi tạo _OrderedProduct với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderedProduct({required this.item});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final OrderLine item;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông tin một thuốc trong đơn của nhân viên.
  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          item.title,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            fontWeight: FontWeight.w500,
            // Tên sản phẩm trong đơn.
            color: AppColors.resolve(
              context,
              // Tên sản phẩm trong đơn.
              EmployeeOrderDetailColors.productName,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Số lượng: ${item.quantity}${item.unit.isEmpty ? '' : ' ${item.unit}'}',
          style: TextStyle(
            fontSize: 13,
            // Đơn vị, số lượng và đơn giá đã lưu.
            color: AppColors.resolve(
              context,
              // Đơn vị, số lượng và đơn giá đã lưu.
              EmployeeOrderDetailColors.productMetadata,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.recordedPrice == null
              ? 'Chưa có giá đã lưu'
              : 'Đơn giá: ${formatVnd(item.recordedPrice!)}',
          style: TextStyle(
            fontSize: 13,
            // Đơn vị, số lượng và đơn giá đã lưu.
            color: AppColors.resolve(
              context,
              // Đơn vị, số lượng và đơn giá đã lưu.
              EmployeeOrderDetailColors.productMetadata,
            ),
          ),
        ),
        if (item.recordedPrice != null) ...[
          const SizedBox(height: 8),
          Text(
            'Thành tiền: ${formatVnd(item.recordedPrice! * BigInt.from(item.quantity))}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              // Thành tiền mỗi dòng sản phẩm.
              color: AppColors.resolve(
                context,
                // Thành tiền mỗi dòng sản phẩm.
                EmployeeOrderDetailColors.productTotal,
              ),
            ),
          ),
        ],
      ],
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          // Viền nhóm và đường phân cách sản phẩm.
          color: AppColors.resolve(context, EmployeeOrderDetailColors.divider),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final image = _OrderedProductImage(item: item);
          if (MediaQuery.textScalerOf(context).scale(16) > 24 &&
              constraints.maxWidth < 400) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [image, const SizedBox(height: 12), content],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image,
              const SizedBox(width: 12),
              Expanded(child: content),
            ],
          );
        },
      ),
    );
  }
}

/// Ảnh thuốc trong chi tiết đơn của nhân viên.
class _OrderedProductImage extends StatelessWidget {
  /// Khởi tạo _OrderedProductImage với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderedProductImage({required this.item});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final OrderLine item;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ảnh thuốc trong chi tiết đơn của nhân viên.
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(item.image);
    final fallback = Icon(
      Icons.medication_outlined,
      size: 32,
      // Biểu tượng thay thế ảnh thiếu hoặc không tải được.
      color: AppColors.resolve(
        context,
        // Biểu tượng thay thế ảnh thiếu hoặc không tải được.
        EmployeeOrderDetailColors.imagePlaceholder,
      ),
    );
    return Container(
      key: ValueKey('employee-product-image-${item.id}'),
      width: 104,
      height: 112,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        // Nền ảnh sản phẩm, tách khỏi bề mặt nhóm.
        color: AppColors.resolve(
          context,
          // Nền ảnh sản phẩm, tách khỏi bề mặt nhóm.
          EmployeeOrderDetailColors.imageBackground,
        ),
      ),
      child: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? Image.network(
              item.image,
              fit: BoxFit.contain,
              semanticLabel: 'Ảnh ${item.name}',
              errorBuilder: (_, _, _) => fallback,
            )
          : Semantics(label: 'Chưa có ảnh ${item.name}', child: fallback),
    );
  }
}
