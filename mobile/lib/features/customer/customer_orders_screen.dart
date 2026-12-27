// customer_orders_screen.dart — Danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../../shared/payment_qr_card.dart';
import 'customer_orders_controller.dart';
import 'customer_messages.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại; giữ nguyên các slot và chú thích màu hiện có.
class CustomerOrdersColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerOrdersColors._();
  // Nền giữa các đơn hàng.
  static const background = AppColors.background;
  // Bề mặt từng đơn và bảng mua lại.
  static const surface = AppColors.surface;
  // Thanh tiêu đề trang Đơn của tôi.
  static const header = AppColors.appBarBackground;
  // Chữ và nút quay lại của thanh tiêu đề.
  static const headerText = AppColors.appBarForeground;
  // Tiêu đề, tên thuốc và nội dung chính.
  static const text = AppColors.textPrimary;
  // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
  static const secondary = AppColors.textSecondary;
  // Tiền hàng, liên kết và lựa chọn đang chọn.
  static const primary = AppColors.primaryDark;
  // Nền lựa chọn sản phẩm mua lại đang chọn.
  static const selected = AppColors.primaryLight;
  // Đường phân cách nội dung.
  static const border = AppColors.border;
  // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
  static const error = AppColors.error;
  // Chữ trên huy hiệu đỏ và nút chính.
  static const onAccent = AppColors.surface;
  // Trạng thái đang xử lý và lời nhắc tư vấn.
  static const warning = AppColors.warning;
  // Nền lời nhắc tư vấn.
  static const warningBackground = AppColors.warningBackground;
  // Ảnh sản phẩm chưa tải được.
  static const imageBackground = AppColors.background;
}

// Danh sách đơn JWT; các hành động giữ nguyên trang/bộ lọc sau khi quay lại.
/// Thành phần CustomerOrdersScreen dùng cho danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại.
class CustomerOrdersScreen extends StatefulWidget {
  /// Khởi tạo CustomerOrdersScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerOrdersScreen({
    super.key,
    required this.api,
    required this.onOrder,
    required this.onConsult,
    required this.onBuy,
    required this.onCartChanged,
    required this.onCart,
    this.openPayment,
    this.initialStatus = 'all',
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CheckoutApi api;
  final String initialStatus;
  final Future<void> Function(PlacedOrder) onOrder;
  final Future<void> Function(ReorderSelection) onBuy;
  final VoidCallback onConsult, onCartChanged, onCart;
  final Future<bool> Function(Uri)? openPayment;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerOrdersScreen> createState() => _CustomerOrdersScreenState();
}

/// Trạng thái và vòng đời của widget CustomerOrdersScreen.
class _CustomerOrdersScreenState extends State<CustomerOrdersScreen>
    with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final CustomerOrdersController controller;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = CustomerOrdersController(widget.api)
      ..status = widget.initialStatus;
    controller.load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) controller.load(reset: true);
  }

  /// cancel: Hủy đơn hoặc tác vụ được chọn sau khi kiểm tra điều kiện.
  Future<void> cancel(PlacedOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('orders-cancel-dialog'),
        // Bề mặt từng đơn và bảng mua lại.
        backgroundColor: AppColors.resolve(
          context,
          // Bề mặt từng đơn và bảng mua lại.
          CustomerOrdersColors.surface,
        ),
        title: Text(
          'Hủy đơn hàng?',
          style: TextStyle(
            // Tiêu đề, tên thuốc và nội dung chính.
            color: AppColors.resolve(context, CustomerOrdersColors.text),
          ),
        ),
        content: Text(
          'Bạn có muốn hủy đơn #${order.id} không?'
          '${order.paymentStatus == 1 ? '\n\nLưu ý: Vui lòng liên hệ nhà thuốc để được hỗ trợ hoàn tiền.' : ''}',
          style: TextStyle(
            // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
            color: AppColors.resolve(context, CustomerOrdersColors.secondary),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ đơn hàng'),
          ),
          FilledButton(
            key: const ValueKey('orders-confirm-cancel'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await controller.cancel(order);
  }

  /// reorder: Mở lựa chọn mua lại các thuốc trong đơn cũ.
  Future<void> reorder(PlacedOrder order) async {
    final result = await showModalBottomSheet<_ReorderResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Bề mặt từng đơn và bảng mua lại.
      backgroundColor: AppColors.resolve(context, CustomerOrdersColors.surface),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReorderSheet(api: widget.api, order: order),
    );
    if (!mounted || result == null) return;
    if (result.action == 'consult') {
      widget.onConsult();
    } else if (result.action == 'cart') {
      widget.onCart();
    } else if (result.action == 'buy') {
      await widget.onBuy(result.selection!);
    } else if (result.action == 'added') {
      widget.onCartChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã thêm sản phẩm đã chọn vào giỏ hàng.')),
      );
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      key: const ValueKey('customer-orders'),
      // Nền giữa các đơn hàng.
      backgroundColor: AppColors.resolve(
        context,
        // Nền giữa các đơn hàng.
        CustomerOrdersColors.background,
      ),
      appBar: AppBar(
        // Thanh tiêu đề trang Đơn của tôi.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Thanh tiêu đề trang Đơn của tôi.
          CustomerOrdersColors.header,
        ),
        // Chữ và nút quay lại của thanh tiêu đề.
        foregroundColor: AppColors.resolveHeader(
          context,
          // Chữ và nút quay lại của thanh tiêu đề.
          CustomerOrdersColors.headerText,
        ),
        title: const Text('Đơn của tôi'),
      ),
      body: Column(
        children: [
          Material(
            // Bề mặt từng đơn và bảng mua lại.
            color: AppColors.resolve(context, CustomerOrdersColors.surface),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in [
                    ('all', 'Tất cả'),
                    ('processing', 'Đang xử lý'),
                    ('shipping', 'Đang giao'),
                    ('delivered', 'Đã giao'),
                    ('cancelled', 'Đã hủy'),
                    ('returns', 'Đổi trả'),
                  ])
                    Semantics(
                      selected: controller.status == filter.$1,
                      child: InkWell(
                        key: ValueKey('orders-filter-${filter.$1}'),
                        onTap: () => controller.filter(filter.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                width: 3,
                                color: controller.status == filter.$1
                                    // Tiền hàng, liên kết và lựa chọn đang chọn.
                                    ? AppColors.resolve(
                                        context,
                                        // Tiền hàng, liên kết và lựa chọn đang chọn.
                                        CustomerOrdersColors.primary,
                                      )
                                    // Bề mặt từng đơn và bảng mua lại.
                                    : AppColors.resolve(
                                        context,
                                        // Bề mặt từng đơn và bảng mua lại.
                                        CustomerOrdersColors.surface,
                                      ),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                filter.$2,
                                style: TextStyle(
                                  color: controller.status == filter.$1
                                      // Tiền hàng, liên kết và lựa chọn đang chọn.
                                      ? AppColors.resolve(
                                          context,
                                          // Tiền hàng, liên kết và lựa chọn đang chọn.
                                          CustomerOrdersColors.primary,
                                        )
                                      // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                                      : AppColors.resolve(
                                          context,
                                          // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                                          CustomerOrdersColors.secondary,
                                        ),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (filter.$1 == 'processing' &&
                                  controller.processing > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  key: const ValueKey(
                                    'orders-processing-badge',
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
                                    color: AppColors.resolve(
                                      context,
                                      // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
                                      CustomerOrdersColors.error,
                                    ),
                                  ),
                                  child: Text(
                                    '${controller.processing}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      // Chữ trên huy hiệu đỏ và nút chính.
                                      color: AppColors.resolve(
                                        context,
                                        // Chữ trên huy hiệu đỏ và nút chính.
                                        CustomerOrdersColors.onAccent,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => controller.load(reset: true),
              // Tiền hàng, liên kết và lựa chọn đang chọn.
              color: AppColors.resolve(context, CustomerOrdersColors.primary),
              child: ListView(
                key: const ValueKey('orders-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  if (controller.error != null)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            controller.error!,
                            style: TextStyle(
                              // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
                              color: AppColors.resolve(
                                context,
                                // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
                                CustomerOrdersColors.error,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: controller.loading
                                ? null
                                : () => controller.load(reset: true),
                            child: const Text('Tải lại đơn hàng'),
                          ),
                        ],
                      ),
                    ),
                  for (final order in controller.items)
                    _OrderCard(
                      key: ValueKey('order-${order.id}'),
                      order: order,
                      api: widget.api,
                      openPayment: widget.openPayment,
                      cancelling: controller.cancelling.contains(order.id),
                      blocked: controller.uncertain.contains(order.id),
                      onDetail: () async {
                        await widget.onOrder(order);
                        if (mounted) await controller.load(reset: true);
                      },
                      onCancel: () => cancel(order),
                      onReorder: () => reorder(order),
                    ),
                  if (controller.loading)
                    Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(
                          // Tiền hàng, liên kết và lựa chọn đang chọn.
                          color: AppColors.resolve(
                            context,
                            // Tiền hàng, liên kết và lựa chọn đang chọn.
                            CustomerOrdersColors.primary,
                          ),
                        ),
                      ),
                    ),
                  if (!controller.loading &&
                      controller.items.isEmpty &&
                      controller.error == null)
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Chưa có đơn hàng trong mục này.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                          color: AppColors.resolve(
                            context,
                            // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                            CustomerOrdersColors.secondary,
                          ),
                        ),
                      ),
                    ),
                  if (!controller.loading &&
                      controller.more &&
                      controller.error == null)
                    TextButton(
                      onPressed: controller.load,
                      child: const Text('Xem thêm'),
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

/// Thẻ tóm tắt đơn hàng, trạng thái và thao tác liên quan.
class _OrderCard extends StatelessWidget {
  /// Khởi tạo _OrderCard với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderCard({
    super.key,
    required this.order,
    required this.api,
    required this.cancelling,
    required this.blocked,
    required this.onDetail,
    required this.onCancel,
    required this.onReorder,
    this.openPayment,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final PlacedOrder order;
  final CheckoutApi api;
  final bool cancelling, blocked;
  final VoidCallback onDetail, onCancel, onReorder;
  final Future<bool> Function(Uri)? openPayment;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thẻ tóm tắt đơn hàng, trạng thái và thao tác liên quan.
  @override
  Widget build(BuildContext context) {
    final date = order.placedAt;
    final dateLabel = date == null
        ? '#${order.id}'
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final statusColor = order.status <= 1
        // Trạng thái đang xử lý và lời nhắc tư vấn.
        ? AppColors.resolve(context, CustomerOrdersColors.warning)
        : order.status == 4
        // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
        ? AppColors.resolve(context, CustomerOrdersColors.error)
        // Tiền hàng, liên kết và lựa chọn đang chọn.
        : AppColors.resolve(context, CustomerOrdersColors.primary);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      // Bề mặt từng đơn và bảng mua lại.
      color: AppColors.resolve(context, CustomerOrdersColors.surface),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Đơn hàng $dateLabel',
                style: TextStyle(
                  // Tiêu đề, tên thuốc và nội dung chính.
                  color: AppColors.resolve(context, CustomerOrdersColors.text),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 9, color: statusColor),
                  const SizedBox(width: 6),
                  Text(
                    order.status <= 1 ? 'Đang xử lý' : order.statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${order.receipt == 'delivery'
                ? 'Giao hàng tận nơi · '
                : order.receipt == 'pickup'
                ? 'Nhận tại nhà thuốc · '
                : ''}#${order.id}',
            style: TextStyle(
              // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
              color: AppColors.resolve(context, CustomerOrdersColors.secondary),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          for (final item in order.items.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _OrderImage(item: item),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            // Tiêu đề, tên thuốc và nội dung chính.
                            color: AppColors.resolve(
                              context,
                              // Tiêu đề, tên thuốc và nội dung chính.
                              CustomerOrdersColors.text,
                            ),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.quantity} ${item.unit}',
                          style: TextStyle(
                            // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                            color: AppColors.resolve(
                              context,
                              // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                              CustomerOrdersColors.secondary,
                            ),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: onDetail,
                child: const Text('Xem chi tiết ›'),
              ),
              Text.rich(
                TextSpan(
                  text: 'Thành tiền: ',
                  style: TextStyle(
                    // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                    color: AppColors.resolve(
                      context,
                      // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                      CustomerOrdersColors.secondary,
                    ),
                    fontSize: 13,
                  ),
                  children: [
                    TextSpan(
                      text: formatVnd(order.total),
                      style: TextStyle(
                        // Tiền hàng, liên kết và lựa chọn đang chọn.
                        color: AppColors.resolve(
                          context,
                          // Tiền hàng, liên kết và lựa chọn đang chọn.
                          CustomerOrdersColors.primary,
                        ),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (order.pendingPayment || order.canCancel || order.canReorder) ...[
            Divider(
              // Đường phân cách nội dung.
              color: AppColors.resolve(context, CustomerOrdersColors.border),
              height: 24,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: order.pendingPayment
                  ? _OrderPayButton(
                      key: ValueKey('pay-${order.id}'),
                      api: api,
                      orderId: order.id,
                      openPayment: openPayment,
                    )
                  : order.canCancel
                  ? OutlinedButton(
                      key: ValueKey('cancel-${order.id}'),
                      onPressed: cancelling || blocked ? null : onCancel,
                      child: Text(cancelling ? 'Đang hủy…' : 'Hủy đơn'),
                    )
                  : FilledButton(
                      key: ValueKey('reorder-${order.id}'),
                      onPressed: onReorder,
                      child: const Text('Mua lại'),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

// Chuẩn bị vé trước cú nhấn để trình duyệt mở SePay trực tiếp, không bị chặn popup.
/// Nút mở liên kết thanh toán theo trạng thái đơn.
class _OrderPayButton extends StatefulWidget {
  /// Khởi tạo _OrderPayButton với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderPayButton({
    super.key,
    required this.api,
    required this.orderId,
    this.openPayment,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CheckoutApi api;
  final String orderId;
  final Future<bool> Function(Uri)? openPayment;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_OrderPayButton> createState() => _OrderPayButtonState();
}

/// Trạng thái và vòng đời của widget OrderPayButton.
class _OrderPayButtonState extends State<_OrderPayButton> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late Future<MobilePaymentInfo> request;
  DateTime prepared = DateTime.now();
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    request = widget.api.paymentInfo(widget.orderId);
  }

  /// showQrSheet: Hiển thị mã QR thanh toán ngay trong ứng dụng khi có dữ liệu VietQR.
  Future<void> showQrSheet(MobilePaymentInfo info) async {
    var checking = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SingleChildScrollView(
          padding: const EdgeInsets.only(top: 16, bottom: 24),
          child: PaymentQrCard(
            orderId: widget.orderId,
            payment: info,
            preparing: false,
            checking: checking,
            onConfirmTransfer: () async {
              setSheetState(() => checking = true);
              try {
                final detail = await widget.api.orderDetail(widget.orderId);
                if (!sheetContext.mounted) return;
                final messenger = ScaffoldMessenger.of(sheetContext);
                if (detail.paymentStatus == 1) {
                  Navigator.pop(sheetContext);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã xác nhận thanh toán thành công!'),
                      ),
                    );
                  }
                } else {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Chưa ghi nhận tiền về từ ngân hàng/SePay. Vui lòng thử lại sau.',
                      ),
                    ),
                  );
                }
              } finally {
                if (sheetContext.mounted) {
                  setSheetState(() => checking = false);
                }
              }
            },
          ),
        ),
      ),
    );
  }

  /// open: Mở trang, sheet hoặc liên kết của đối tượng được chọn.
  Future<void> open(Uri uri) async {
    try {
      final ok =
          await (widget.openPayment?.call(uri) ??
              launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
                webOnlyWindowName: '_blank',
              ));
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa mở được trang thanh toán. Vui lòng thử lại.'),
          ),
        );
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa mở được trang thanh toán. Vui lòng thử lại.'),
          ),
        );
      }
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại.
  @override
  Widget build(BuildContext context) => FutureBuilder<MobilePaymentInfo>(
    future: request,
    builder: (context, snapshot) {
      if (snapshot.hasError ||
          DateTime.now().difference(prepared) > const Duration(minutes: 4)) {
        return TextButton(
          onPressed: () => setState(() {
            prepared = DateTime.now();
            request = widget.api.paymentInfo(widget.orderId);
          }),
          child: const Text('Tải lại liên kết thanh toán'),
        );
      }

      /// button: Dựng nút thao tác theo điều kiện hiện tại.
      Widget button(VoidCallback? action) => FilledButton.icon(
        key: ValueKey('orders-pay-${widget.orderId}'),
        onPressed: snapshot.hasData ? action : null,
        icon: const Icon(Icons.qr_code_scanner_outlined),
        label: Text(snapshot.hasData ? 'Thanh toán' : 'Đang chuẩn bị…'),
      );
      final info = snapshot.data;
      if (info?.qr != null) {
        return button(() => showQrSheet(info!));
      }
      if (kIsWeb && widget.openPayment == null) {
        return Link(
          uri: info?.uri,
          target: LinkTarget.blank,
          builder: (_, follow) => button(follow),
        );
      }
      return button(info == null ? null : () => open(info.uri));
    },
  );
}

/// Ảnh thuốc trong thẻ đơn với xử lý lỗi tải ảnh.
class _OrderImage extends StatelessWidget {
  /// Khởi tạo _OrderImage với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderImage({required this.item});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final OrderLine item;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ảnh thuốc trong thẻ đơn với xử lý lỗi tải ảnh.
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.medication_outlined,
      // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
      color: AppColors.resolve(context, CustomerOrdersColors.secondary),
    );
    final uri = Uri.tryParse(item.image);
    return Container(
      key: ValueKey('order-image-${item.id}'),
      width: 56,
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        // Ảnh sản phẩm chưa tải được.
        color: AppColors.resolve(context, CustomerOrdersColors.imageBackground),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          // Đường phân cách nội dung.
          color: AppColors.resolve(context, CustomerOrdersColors.border),
        ),
      ),
      child: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? Image.network(
              item.image,
              fit: BoxFit.contain,
              semanticLabel: item.name,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );
  }
}

/// Lớp _ReorderResult phục vụ danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại.
class _ReorderResult {
  /// Khởi tạo _ReorderResult với các dữ liệu và phụ thuộc được truyền vào.
  const _ReorderResult(this.action, [this.selection]);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String action;
  final ReorderSelection? selection;
}

/// Sheet chọn các thuốc mua lại từ đơn cũ.
class _ReorderSheet extends StatefulWidget {
  /// Khởi tạo _ReorderSheet với các dữ liệu và phụ thuộc được truyền vào.
  const _ReorderSheet({required this.api, required this.order});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CheckoutApi api;
  final PlacedOrder order;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

/// Trạng thái và vòng đời của widget ReorderSheet.
class _ReorderSheetState extends State<_ReorderSheet> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final CustomerReorderController controller;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller = CustomerReorderController(widget.api, widget.order.id)..load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// submit: Kiểm tra điều kiện rồi gửi thao tác người dùng xác nhận.
  Future<void> submit(bool immediate) async {
    final result = await controller.submit(immediate: immediate);
    if (mounted && result != null) {
      Navigator.pop(
        context,
        _ReorderResult(immediate ? 'buy' : 'added', result),
      );
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách đơn hàng, lọc trạng thái, thanh toán và mua lại.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopScope(
      canPop: !controller.busy,
      child: SizedBox(
        height:
            MediaQuery.sizeOf(context).height *
            (MediaQuery.textScalerOf(context).scale(14) > 21 ? .95 : .76),
        child: SafeArea(
          top: false,
          child: Column(
            key: const ValueKey('orders-reorder-sheet'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mua lại đơn #${widget.order.id}',
                        style: TextStyle(
                          // Tiêu đề, tên thuốc và nội dung chính.
                          color: AppColors.resolve(
                            context,
                            // Tiêu đề, tên thuốc và nội dung chính.
                            CustomerOrdersColors.text,
                          ),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: controller.busy
                          ? null
                          : () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close,
                        // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                        color: AppColors.resolve(
                          context,
                          // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                          CustomerOrdersColors.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                // Đường phân cách nội dung.
                color: AppColors.resolve(context, CustomerOrdersColors.border),
              ),
              Expanded(
                child: controller.loading
                    ? Center(
                        child: CircularProgressIndicator(
                          // Tiền hàng, liên kết và lựa chọn đang chọn.
                          color: AppColors.resolve(
                            context,
                            // Tiền hàng, liên kết và lựa chọn đang chọn.
                            CustomerOrdersColors.primary,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        children: [
                          if (controller.items.isEmpty)
                            Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'Chưa có sản phẩm có thể mua lại.',
                                style: TextStyle(
                                  // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                                  color: AppColors.resolve(
                                    context,
                                    // Ngày đặt, số lượng, hình thức nhận và mô tả phụ.
                                    CustomerOrdersColors.secondary,
                                  ),
                                ),
                              ),
                            ),
                          for (final item in controller.items)
                            Semantics(
                              checked: controller.selected.contains(item.id),
                              child: Material(
                                color: controller.selected.contains(item.id)
                                    // Nền lựa chọn sản phẩm mua lại đang chọn.
                                    ? AppColors.resolve(
                                        context,
                                        // Nền lựa chọn sản phẩm mua lại đang chọn.
                                        CustomerOrdersColors.selected,
                                      )
                                    // Bề mặt từng đơn và bảng mua lại.
                                    : AppColors.resolve(
                                        context,
                                        // Bề mặt từng đơn và bảng mua lại.
                                        CustomerOrdersColors.surface,
                                      ),
                                child: InkWell(
                                  key: ValueKey('reorder-line-${item.id}'),
                                  onTap:
                                      controller.busy ||
                                          controller.uncertain ||
                                          !item.canSelectForReorder
                                      ? null
                                      : () => controller.toggle(item.id),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 2,
                                          ),
                                          child: Icon(
                                            controller.selected.contains(
                                                  item.id,
                                                )
                                                ? Icons.check_circle
                                                : Icons.radio_button_unchecked,
                                            color:
                                                controller.selected.contains(
                                                  item.id,
                                                )
                                                // Màu này thể hiện thành phần giao diện này.
                                                ? AppColors.resolve(
                                                    context,
                                                    CustomerOrdersColors
                                                        .primary,
                                                  )
                                                : CustomerOrdersColors
                                                      .secondary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        _OrderImage(item: item),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title,
                                                style: TextStyle(
                                                  // Tiêu đề, tên thuốc và nội dung chính.
                                                  color: AppColors.resolve(
                                                    context,
                                                    // Tiêu đề, tên thuốc và nội dung chính.
                                                    CustomerOrdersColors.text,
                                                  ),
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  height: 1.5,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              if (!item.consultation)
                                                Text(
                                                  '${item.price == null ? 'Chưa có giá' : formatVnd(item.price!)} × ${item.quantity} ${item.unit}',
                                                  style: const TextStyle(
                                                    color: CustomerOrdersColors
                                                        .primary,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              if (item.consultation ||
                                                  !item.available)
                                                Text(
                                                  !item.available
                                                      ? outOfStockMessage
                                                      : 'Cần dược sĩ tư vấn',
                                                  style: const TextStyle(
                                                    color: CustomerOrdersColors
                                                        .warning,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (controller.error != null)
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                controller.error!,
                                style: TextStyle(
                                  // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
                                  color: AppColors.resolve(
                                    context,
                                    // Huy hiệu đếm đơn đang xử lý và nội dung lỗi.
                                    CustomerOrdersColors.error,
                                  ),
                                ),
                              ),
                            ),
                          if (controller.items.isEmpty &&
                              controller.error != null &&
                              !controller.uncertain)
                            TextButton(
                              onPressed: controller.load,
                              child: const Text('Thử lại'),
                            ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (controller.needsAdvice) ...[
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * .2,
                        ),
                        child: SingleChildScrollView(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              // Nền lời nhắc tư vấn.
                              color: AppColors.resolve(
                                context,
                                // Nền lời nhắc tư vấn.
                                CustomerOrdersColors.warningBackground,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Sản phẩm này cần dược sĩ tư vấn trước khi mua.',
                              style: TextStyle(
                                // Trạng thái đang xử lý và lời nhắc tư vấn.
                                color: AppColors.resolve(
                                  context,
                                  // Trạng thái đang xử lý và lời nhắc tư vấn.
                                  CustomerOrdersColors.warning,
                                ),
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const ValueKey('reorder-consult'),
                        onPressed: controller.busy
                            ? null
                            : () => Navigator.pop(
                                context,
                                const _ReorderResult('consult'),
                              ),
                        child: const Text('Yêu cầu tư vấn'),
                      ),
                    ] else if (controller.uncertain)
                      OutlinedButton(
                        onPressed: () => Navigator.pop(
                          context,
                          const _ReorderResult('cart'),
                        ),
                        child: const Text('Kiểm tra giỏ hàng'),
                      )
                    else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: FilledButton(
                              key: const ValueKey('reorder-buy'),
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 12,
                                ),
                                textStyle: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              onPressed: controller.canSubmit
                                  ? () => submit(true)
                                  : null,
                              child: Text(
                                controller.busy ? 'Đang kiểm tra…' : 'Mua ngay',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              key: const ValueKey('reorder-add'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 12,
                                ),
                                textStyle: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              onPressed: controller.canSubmit
                                  ? () => submit(false)
                                  : null,
                              child: const Text('Thêm vào giỏ hàng'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
