// customer_order_screen.dart — Chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/link.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../../shared/payment_qr_card.dart';
import 'customer_checkout_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán; giữ nguyên các slot và chú thích màu hiện có.
class CustomerOrderColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerOrderColors._();
  // Nền toàn trang kết quả đặt hàng và danh sách đơn đã đặt.
  static const background = AppColors.background;
  // Nền Appbar cố định trên trang đơn hàng.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ và mũi tên quay lại trên Appbar.
  static const headerForeground = AppColors.appBarForeground;
  // Biểu tượng đơn đã được lưu.
  static const savedIcon = AppColors.primaryDark;
  // Mã đơn và nhãn trạng thái.
  static const title = AppColors.textPrimary;
  // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
  static const description = AppColors.textSecondary;
  // Tổng số tiền cần thanh toán của đơn.
  static const total = AppColors.primaryDark;
  // Chữ báo lỗi đọc trạng thái hoặc mở SePay.
  static const error = AppColors.error;
  // Nền nút mở thanh toán QR.
  static const paymentButton = AppColors.primaryDark;
  // Chữ trên nút mở thanh toán QR.
  static const paymentButtonText = AppColors.surface;
  // Chữ nút kiểm tra lại đơn.
  static const refreshButton = AppColors.primaryDark;
  // Đường ngăn cách các đơn đã đặt.
  static const divider = AppColors.border;
  // Nền trắng từng khu vực chi tiết đơn hàng.
  static const surface = AppColors.surface;
  // Bước hoàn tất và thanh nối trạng thái.
  static const progressComplete = AppColors.primaryDark;
  // Nền bước đang chờ và thanh nối chưa hoàn tất.
  static const progressTrack = AppColors.border;
  // Vệt sáng chuyển sang bước tiếp theo.
  static const progressFlow = AppColors.primary;
  // Dấu tích trên nền xanh.
  static const progressCheck = AppColors.surface;
  // Biểu tượng người nhận, vị trí và thanh toán.
  static const detailIcon = AppColors.primaryDark;
  // Nền khung ảnh sản phẩm.
  static const imageBackground = AppColors.background;
  // Nền vàng biểu tượng xu đồng nhất giỏ hàng.
  static const coinBackground = Color(0xFFFFC107);
  // Viền và ký hiệu đồng xu.
  static const coinEdge = Color(0xFF9B6800);
  // Giá trị điểm thưởng.
  static const reward = AppColors.warning;
}

// Kết quả đặt hàng và thanh toán: chỉ trạng thái từ Backend mới xác nhận đã trả tiền.
/// Thành phần CustomerOrderScreen dùng cho chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán.
class CustomerOrderScreen extends StatefulWidget {
  /// Khởi tạo CustomerOrderScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerOrderScreen({
    super.key,
    required this.api,
    required this.initial,
    this.openPayment,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CheckoutApi api;
  final PlacedOrder initial;
  final Future<bool> Function(Uri)? openPayment;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerOrderScreen> createState() => _CustomerOrderScreenState();
}

// Theo dõi đơn còn chờ thanh toán, làm mới khi quay về ứng dụng và hủy timer khi rời trang.
/// Trạng thái và vòng đời của widget CustomerOrderScreen.
class _CustomerOrderScreenState extends State<CustomerOrderScreen>
    with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late PlacedOrder order;
  Timer? timer;
  MobilePaymentInfo? paymentInfo;
  Uri? get payment => paymentInfo?.uri;
  DateTime? preparedAt;
  bool reading = false, preparing = false, opening = false, foreground = true;
  String? error, linkError;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    order = widget.initial;
    WidgetsBinding.instance.addObserver(this);
    prepare();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (foreground && order.status <= 2) refresh();
    });
  }

  /// prepare: Chuẩn bị dữ liệu hoặc liên kết thanh toán của đơn.
  Future<void> prepare() async {
    if (!order.pendingPayment || preparing || !mounted) return;
    setState(() {
      preparing = true;
      paymentInfo = null;
      preparedAt = null;
    });
    try {
      final value = await widget.api.paymentInfo(order.id);
      if (mounted && order.pendingPayment) {
        setState(() {
          paymentInfo = value;
          preparedAt = DateTime.now();
          linkError = null;
        });
      }
    } on ApiException catch (failure) {
      if (mounted) setState(() => linkError = checkoutError(failure));
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  /// confirmTransfer: Kiểm tra lại trạng thái thanh toán từ máy chủ khi khách bấm xác nhận đã chuyển khoản.
  Future<void> confirmTransfer() async {
    await refresh();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (order.paymentStatus == 1) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã xác nhận thanh toán thành công!')),
      );
    } else if (error == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Chưa ghi nhận tiền về từ ngân hàng/SePay. Hệ thống sẽ tự cập nhật khi nhận được chuyển khoản.',
          ),
        ),
      );
    }
  }

  /// refresh: Làm mới dữ liệu hiện tại và đồng bộ giao diện sau khi hoàn tất.
  Future<void> refresh() async {
    if (reading || !mounted) return;
    reading = true;
    try {
      final value = await widget.api.orderDetail(order.id);
      if (!mounted) return;
      setState(() {
        order = order.updated(value);
        error = null;
        if (!order.pendingPayment) {
          paymentInfo = null;
          linkError = null;
        }
      });
      if (order.pendingPayment &&
          preparedAt != null &&
          DateTime.now().difference(preparedAt!) > const Duration(minutes: 4)) {
        await prepare();
      }
    } on ApiException catch (failure) {
      if (mounted) setState(() => error = checkoutError(failure));
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  /// open: Mở trang, sheet hoặc liên kết của đối tượng được chọn.
  Future<void> open() async {
    final uri = payment;
    if (uri == null || opening) return;
    // URI đã chuẩn bị sẵn: gọi launcher ngay trong thao tác người dùng để Web cho mở tab.
    final launch =
        widget.openPayment?.call(uri) ??
        launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
          webOnlyWindowName: '_blank',
        );
    setState(() {
      opening = true;
      error = null;
    });
    try {
      if (!await launch && mounted) {
        setState(
          () => error =
              'Chưa mở được trang thanh toán. Hãy thử lại từ đơn hàng này.',
        );
      }
    } on Exception {
      if (mounted) {
        setState(
          () =>
              error = 'Chưa mở được trình duyệt thanh toán. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) refresh();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Web dùng liên kết thật để trình duyệt mở trực tiếp, thay vì window.open có thể bị chặn.
  /// paymentButton: Dựng nút thanh toán theo trạng thái đơn và liên kết hiện có.
  Widget paymentButton() {
    /// button: Dựng nút thao tác theo điều kiện hiện tại.
    Widget button(VoidCallback? follow) => FilledButton.icon(
      key: const ValueKey('order-open-payment'),
      onPressed: payment == null || preparing || opening ? null : follow,
      style: FilledButton.styleFrom(
        // Nền nút mở thanh toán QR.
        backgroundColor: AppColors.resolve(
          context,
          // Nền nút mở thanh toán QR.
          CustomerOrderColors.paymentButton,
        ),
        // Chữ trên nút mở thanh toán QR.
        foregroundColor: AppColors.resolve(
          context,
          // Chữ trên nút mở thanh toán QR.
          CustomerOrderColors.paymentButtonText,
        ),
      ),
      icon: const Icon(Icons.qr_code_rounded),
      label: Text(preparing ? 'Đang chuẩn bị thanh toán…' : 'Thanh toán QR'),
    );
    if (kIsWeb && widget.openPayment == null) {
      return Link(
        uri: payment,
        target: LinkTarget.blank,
        builder: (context, followLink) => button(followLink),
      );
    }
    return button(open);
  }

  /// Dựng thông tin người nhận, địa chỉ và ghi chú từ dữ liệu đơn.
  Widget _buildReceiptSection(
    BuildContext context,
    _OrderReceipt receipt,
  ) => _DetailSection(
    title: 'Thông tin nhận hàng',
    child: Column(
      children: [
        _InfoRow(
          icon: Icons.person_outline,
          title: 'Thông tin người nhận',
          value:
              receipt.recipient ??
              'Thông tin người nhận chưa được lưu trong đơn.',
        ),
        Divider(
          // Đường ngăn cách các đơn đã đặt.
          color: AppColors.resolve(context, CustomerOrderColors.divider),
          height: 28,
        ),
        _InfoRow(
          icon: Icons.location_on_outlined,
          title: receipt.pickup ? 'Nhận hàng tại' : 'Địa chỉ nhận hàng',
          value:
              receipt.address ?? 'Thông tin nhận hàng chưa được lưu trong đơn.',
        ),
        Divider(
          // Đường ngăn cách các đơn đã đặt.
          color: AppColors.resolve(context, CustomerOrderColors.divider),
          height: 28,
        ),
        _InfoRow(
          icon: Icons.local_shipping_outlined,
          title: 'Trạng thái nhận hàng',
          value: order.status == 3 ? 'Giao hàng thành công' : order.statusLabel,
        ),
        if (receipt.note.isNotEmpty) ...[
          Divider(
            // Đường ngăn cách các đơn đã đặt.
            color: AppColors.resolve(context, CustomerOrderColors.divider),
            height: 28,
          ),
          _InfoRow(
            icon: Icons.notes_outlined,
            title: 'Ghi chú',
            value: receipt.note,
          ),
        ],
      ],
    ),
  );

  /// Dựng phương thức và trạng thái thanh toán đã đọc từ đơn.
  Widget _buildPaymentSection(BuildContext context) => _DetailSection(
    title: 'Phương thức thanh toán',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoRow(
          icon: order.paymentMethod == 0
              ? Icons.payments_outlined
              : Icons.qr_code_scanner_outlined,
          title: order.paymentMethod == 0
              ? 'Thanh toán tiền mặt khi nhận hàng'
              : 'Thanh toán QR',
          value: order.paymentStatus == 1
              ? 'Nhà thuốc đã xác nhận thanh toán.'
              : order.paymentMethod == 0
              ? 'Thanh toán khi nhận hàng.'
              : 'Chưa xác nhận thanh toán.',
        ),
      ],
    ),
  );

  /// Dựng danh sách thuốc đã đặt cùng ảnh và đường phân cách.
  Widget _buildProductSection(BuildContext context) => _DetailSection(
    title: 'Danh sách sản phẩm (${order.items.length})',
    child: Column(
      children: [
        if (order.items.isEmpty)
          Text(
            'Chưa tải được danh sách sản phẩm.',
            style: TextStyle(
              // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
              color: AppColors.resolve(
                context,
                // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                CustomerOrderColors.description,
              ),
            ),
          ),
        for (var i = 0; i < order.items.length; i++) ...[
          _DetailProduct(item: order.items[i]),
          if (i + 1 < order.items.length)
            Divider(
              // Đường ngăn cách các đơn đã đặt.
              color: AppColors.resolve(context, CustomerOrderColors.divider),
              height: 28,
            ),
        ],
      ],
    ),
  );

  /// Dựng tổng tiền, ưu đãi, xu và số tiền thanh toán của đơn.
  Widget _buildTotalsSection(BuildContext context, _OrderReceipt receipt) =>
      _DetailSection(
        title: 'Thông tin thanh toán',
        child: Column(
          children: [
            _PaymentRow(label: 'Tổng tiền', value: formatVnd(order.original)),
            _PaymentRow(
              label: 'Giảm giá trực tiếp',
              value: order.productDiscount == null
                  ? '—'
                  : _discount(order.productDiscount!),
            ),
            _PaymentRow(
              label: 'Giảm giá điểm thưởng',
              value: order.pointsDiscount == null
                  ? '—'
                  : _discount(order.pointsDiscount!),
            ),
            if (order.productDiscount == null || order.pointsDiscount == null)
              _PaymentRow(
                label: 'Tổng giảm giá đã lưu',
                value: _discount(order.discount),
              ),
            _PaymentRow(
              label: 'Phí vận chuyển',
              value: receipt.pickup ? 'Không áp dụng' : 'Xác nhận riêng',
            ),
            Divider(
              // Đường ngăn cách các đơn đã đặt.
              color: AppColors.resolve(context, CustomerOrderColors.divider),
              height: 28,
            ),
            _PaymentRow(
              label: 'Thành tiền',
              value: formatVnd(order.total),
              strong: true,
            ),
            if (order.discount > BigInt.zero)
              _PaymentRow(
                label: 'Tiết kiệm được',
                value: formatVnd(order.discount),
              ),
            _PaymentRow(
              label: order.status <= 2 ? 'Điểm thưởng dự kiến' : 'Điểm thưởng',
              value: (order.earnedPoints ?? order.estimatedPoints) == null
                  ? 'Chưa ghi nhận'
                  : '+${order.earnedPoints ?? order.estimatedPoints}',
              coin: true,
            ),
            if (!receipt.pickup)
              Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Thành tiền là tiền hàng. Phí giao hàng nếu có được nhà thuốc xác nhận riêng.',
                  style: TextStyle(
                    // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                    color: AppColors.resolve(
                      context,
                      // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                      CustomerOrderColors.description,
                    ),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
          ],
        ),
      );

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán.
  @override
  Widget build(BuildContext context) {
    final receipt = _OrderReceipt(order.note);
    final date = order.placedAt;
    final dateText = date == null
        ? 'Đơn hàng #${order.id}'
        : 'Đơn hàng ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Scaffold(
      key: const ValueKey('customer-order'),
      // Nền toàn trang kết quả đặt hàng và danh sách đơn đã đặt.
      backgroundColor: AppColors.resolve(
        context,
        // Nền toàn trang kết quả đặt hàng và danh sách đơn đã đặt.
        CustomerOrderColors.background,
      ),
      appBar: AppBar(
        // Nền Appbar cố định trên trang đơn hàng.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Nền Appbar cố định trên trang đơn hàng.
          CustomerOrderColors.headerBackground,
        ),
        // Chữ và mũi tên quay lại trên Appbar.
        foregroundColor: AppColors.resolveHeader(
          context,
          // Chữ và mũi tên quay lại trên Appbar.
          CustomerOrderColors.headerForeground,
        ),
        title: Text(order.statusLabel),
      ),
      bottomNavigationBar: order.pendingPayment && paymentInfo?.qr == null
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(16),
                // Nền trắng từng khu vực chi tiết đơn hàng.
                color: AppColors.resolve(context, CustomerOrderColors.surface),
                child: paymentButton(),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: refresh,
        // Biểu tượng đơn đã được lưu.
        color: AppColors.resolve(context, CustomerOrderColors.savedIcon),
        child: ListView(
          key: const ValueKey('order-detail-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 20),
          children: [
            if (reading)
              LinearProgressIndicator(
                // Biểu tượng đơn đã được lưu.
                color: AppColors.resolve(
                  context,
                  // Biểu tượng đơn đã được lưu.
                  CustomerOrderColors.savedIcon,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    dateText,
                    style: TextStyle(
                      // Mã đơn và nhãn trạng thái.
                      color: AppColors.resolve(
                        context,
                        // Mã đơn và nhãn trạng thái.
                        CustomerOrderColors.title,
                      ),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        receipt.pickup
                            ? 'Nhận tại nhà thuốc'
                            : receipt.known
                            ? 'Giao hàng tận nơi'
                            : 'Thông tin đơn hàng',
                        style: TextStyle(
                          // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                          color: AppColors.resolve(
                            context,
                            // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                            CustomerOrderColors.description,
                          ),
                          fontSize: 13,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: order.id),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã sao chép mã đơn hàng.'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_outlined, size: 16),
                        label: Text('#${order.id}'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (order.status <= 3)
              _DetailSection(
                title: 'Trạng thái đơn hàng',
                child: _OrderProgress(status: order.status, placedAt: date),
              ),
            if (error != null || linkError != null)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  error ?? linkError!,
                  style: TextStyle(
                    // Chữ báo lỗi đọc trạng thái hoặc mở SePay.
                    color: AppColors.resolve(
                      context,
                      // Chữ báo lỗi đọc trạng thái hoặc mở SePay.
                      CustomerOrderColors.error,
                    ),
                  ),
                ),
              ),
            if (order.pendingPayment && payment == null && !preparing)
              TextButton(
                onPressed: prepare,
                child: const Text('Tải lại liên kết thanh toán'),
              ),
            if (order.pendingPayment && paymentInfo?.qr != null)
              PaymentQrCard(
                orderId: order.id,
                payment: paymentInfo,
                preparing: preparing,
                checking: reading,
                onConfirmTransfer: confirmTransfer,
                onReload: prepare,
              ),
            _buildReceiptSection(context, receipt),
            _buildPaymentSection(context),
            _buildProductSection(context),
            _buildTotalsSection(context, receipt),
            if (order.pendingPayment && paymentInfo?.qr == null)
              PaymentQrCard(
                orderId: order.id,
                payment: paymentInfo,
                preparing: preparing,
                checking: reading,
                onConfirmTransfer: confirmTransfer,
                onReload: prepare,
              ),
            TextButton.icon(
              onPressed: reading ? null : refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Kiểm tra trạng thái'),
            ),
          ],
        ),
      ),
    );
  }
}

/// _discount: Dựng phần thể hiện ưu đãi hoặc xu của đơn.
String _discount(BigInt amount) =>
    '${amount > BigInt.zero ? '−' : ''}${formatVnd(amount)}';

// Tách đúng snapshot người nhận/địa chỉ đã lưu; không lấy địa chỉ hiện tại để thay đơn cũ.
/// Đọc thông tin người nhận, địa chỉ và ghi chú từ dữ liệu đơn.
class _OrderReceipt {
  /// Khởi tạo _OrderReceipt với các dữ liệu và phụ thuộc được truyền vào.
  _OrderReceipt(String raw) {
    final lines = raw.split('\n');
    known =
        lines.length >= 2 &&
        lines.first.startsWith('Người nhận: ') &&
        (lines[1].startsWith('Giao tận nơi: ') ||
            lines[1].startsWith('Nhận tại nhà thuốc: '));
    if (known) {
      recipient = lines.first.substring('Người nhận: '.length);
      pickup = lines[1].startsWith('Nhận tại nhà thuốc: ');
      address = lines[1].substring(
        (pickup ? 'Nhận tại nhà thuốc: ' : 'Giao tận nơi: ').length,
      );
      note = lines.skip(2).join('\n');
    } else {
      note = raw;
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  bool known = false, pickup = false;
  String? recipient, address;
  String note = '';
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
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(20),
    // Nền trắng từng khu vực chi tiết đơn hàng.
    color: AppColors.resolve(context, CustomerOrderColors.surface),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              // Mã đơn và nhãn trạng thái.
              color: AppColors.resolve(context, CustomerOrderColors.title),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 20),
        child,
      ],
    ),
  );
}

/// Hàng nhãn, biểu tượng và giá trị thông tin.
class _InfoRow extends StatelessWidget {
  /// Khởi tạo _InfoRow với các dữ liệu và phụ thuộc được truyền vào.
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final String title, value;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hàng nhãn, biểu tượng và giá trị thông tin.
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        // Biểu tượng người nhận, vị trí và thanh toán.
        color: AppColors.resolve(context, CustomerOrderColors.detailIcon),
        size: 22,
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                color: AppColors.resolve(
                  context,
                  // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                  CustomerOrderColors.description,
                ),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                // Mã đơn và nhãn trạng thái.
                color: AppColors.resolve(context, CustomerOrderColors.title),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Thông tin và hình ảnh một thuốc trong đơn.
class _DetailProduct extends StatelessWidget {
  /// Khởi tạo _DetailProduct với các dữ liệu và phụ thuộc được truyền vào.
  const _DetailProduct({required this.item});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final OrderLine item;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thông tin và hình ảnh một thuốc trong đơn.
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.medication_outlined,
      size: 30,
      // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
      color: AppColors.resolve(context, CustomerOrderColors.description),
    );
    final uri = Uri.tryParse(item.image);
    return Row(
      key: ValueKey('detail-product-${item.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 60,
          height: 72,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            // Nền khung ảnh sản phẩm.
            color: AppColors.resolve(
              context,
              // Nền khung ảnh sản phẩm.
              CustomerOrderColors.imageBackground,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              // Đường ngăn cách các đơn đã đặt.
              color: AppColors.resolve(context, CustomerOrderColors.divider),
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
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item.title,
                style: TextStyle(
                  // Mã đơn và nhãn trạng thái.
                  color: AppColors.resolve(context, CustomerOrderColors.title),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${item.recordedPrice == null ? 'Chưa có giá đã lưu' : formatVnd(item.recordedPrice!)} × ${item.quantity} ${item.unit}',
                style: TextStyle(
                  // Tổng số tiền cần thanh toán của đơn.
                  color: AppColors.resolve(context, CustomerOrderColors.total),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dòng nhãn và số tiền trong tổng hợp thanh toán.
class _PaymentRow extends StatelessWidget {
  /// Khởi tạo _PaymentRow với các dữ liệu và phụ thuộc được truyền vào.
  const _PaymentRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.coin = false,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label, value;
  final bool strong, coin;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dòng nhãn và số tiền trong tổng hợp thanh toán.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: TextStyle(
              // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
              color: AppColors.resolve(
                context,
                // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                CustomerOrderColors.description,
              ),
              fontSize: 13,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (coin) const _DetailCoin(),
              Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: coin
                      // Giá trị điểm thưởng.
                      ? AppColors.resolve(context, CustomerOrderColors.reward)
                      // Tổng số tiền cần thanh toán của đơn.
                      : AppColors.resolve(context, CustomerOrderColors.total),
                  fontSize: strong ? 18 : 14,
                  fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Thành phần _DetailCoin dùng cho chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán.
class _DetailCoin extends StatelessWidget {
  /// Khởi tạo _DetailCoin với các dữ liệu và phụ thuộc được truyền vào.
  const _DetailCoin();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán.
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 22,
      height: 22,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Nền vàng biểu tượng xu đồng nhất giỏ hàng.
        color: AppColors.resolve(context, CustomerOrderColors.coinBackground),
        border: Border.all(
          // Viền và ký hiệu đồng xu.
          color: AppColors.resolve(context, CustomerOrderColors.coinEdge),
          width: 1.2,
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            // Viền và ký hiệu đồng xu.
            color: AppColors.resolve(context, CustomerOrderColors.coinEdge),
            width: .7,
          ),
        ),
        child: Text(
          '₫',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            // Viền và ký hiệu đồng xu.
            color: AppColors.resolve(context, CustomerOrderColors.coinEdge),
            fontSize: 12,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

// Chỉ animate đoạn đang tiến tới bước tiếp theo; tắt hoàn toàn với đơn 0 hoặc reduced motion.
/// Các bước tiến trình theo trạng thái xử lý đơn.
class _OrderProgress extends StatefulWidget {
  /// Khởi tạo _OrderProgress với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderProgress({required this.status, required this.placedAt});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int status;
  final DateTime? placedAt;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_OrderProgress> createState() => _OrderProgressState();
}

/// Trạng thái và vòng đời của widget OrderProgress.
class _OrderProgressState extends State<_OrderProgress>
    with SingleTickerProviderStateMixin {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final AnimationController flow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  /// animate: Chạy hiệu ứng tiến trình theo trạng thái hiện tại.
  bool get animate =>
      widget.status > 0 &&
      widget.status < 3 &&
      !MediaQuery.disableAnimationsOf(context);

  /// sync: Đồng bộ giá trị nội bộ với dữ liệu mới từ widget.
  void sync() {
    if (animate) {
      if (!flow.isAnimating) flow.repeat();
    } else {
      flow.stop();
    }
  }

  // ==================== VÒNG ĐỜI ====================
  /// didChangeDependencies: Đồng bộ dữ liệu phụ thuộc vào ngữ cảnh hoặc cấu hình từ widget cha.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  /// didUpdateWidget: Đồng bộ state khi widget cha cung cấp cấu hình mới.
  @override
  void didUpdateWidget(covariant _OrderProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    sync();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    flow.dispose();
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết đơn, tiến trình, nhận hàng và thông tin thanh toán.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const labels = ['Đặt hàng', 'Xử lý đơn', 'Đang giao', 'Nhận hàng'];
      return Stack(
        children: [
          Positioned(
            left: constraints.maxWidth / 8,
            right: constraints.maxWidth / 8,
            top: 12,
            child: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: SizedBox(
                      height: 3,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(
                              color: i < widget.status - 1 || widget.status == 3
                                  // Bước hoàn tất và thanh nối trạng thái.
                                  ? AppColors.resolve(
                                      context,
                                      // Bước hoàn tất và thanh nối trạng thái.
                                      CustomerOrderColors.progressComplete,
                                    )
                                  // Nền bước đang chờ và thanh nối chưa hoàn tất.
                                  : AppColors.resolve(
                                      context,
                                      // Nền bước đang chờ và thanh nối chưa hoàn tất.
                                      CustomerOrderColors.progressTrack,
                                    ),
                            ),
                          ),
                          if (i == widget.status - 1 && animate)
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: flow,
                                builder: (_, _) => ClipRect(
                                  child: Align(
                                    alignment: Alignment(flow.value * 2 - 1, 0),
                                    child: FractionallySizedBox(
                                      widthFactor: .4,
                                      child: ColoredBox(
                                        key: ValueKey('order-progress-flow-$i'),
                                        // Vệt sáng chuyển sang bước tiếp theo.
                                        color: AppColors.resolve(
                                          context,
                                          // Vệt sáng chuyển sang bước tiếp theo.
                                          CustomerOrderColors.progressFlow,
                                        ),
                                        child: const SizedBox(height: 3),
                                      ),
                                    ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Semantics(
                    label:
                        '${labels[i]}: ${widget.status == 3 || i < widget.status
                            ? 'đã hoàn tất'
                            : i == widget.status && widget.status > 0
                            ? 'đang thực hiện'
                            : 'chưa hoàn tất'}',
                    child: ExcludeSemantics(
                      child: Column(
                        children: [
                          Container(
                            key: ValueKey('order-progress-step-$i'),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.status == 3 || i < widget.status
                                  // Bước hoàn tất và thanh nối trạng thái.
                                  ? AppColors.resolve(
                                      context,
                                      // Bước hoàn tất và thanh nối trạng thái.
                                      CustomerOrderColors.progressComplete,
                                    )
                                  // Nền trắng từng khu vực chi tiết đơn hàng.
                                  : AppColors.resolve(
                                      context,
                                      // Nền trắng từng khu vực chi tiết đơn hàng.
                                      CustomerOrderColors.surface,
                                    ),
                              border: Border.all(
                                color:
                                    widget.status == 3 ||
                                        i <= widget.status && widget.status > 0
                                    // Bước hoàn tất và thanh nối trạng thái.
                                    ? AppColors.resolve(
                                        context,
                                        // Bước hoàn tất và thanh nối trạng thái.
                                        CustomerOrderColors.progressComplete,
                                      )
                                    // Nền bước đang chờ và thanh nối chưa hoàn tất.
                                    : AppColors.resolve(
                                        context,
                                        // Nền bước đang chờ và thanh nối chưa hoàn tất.
                                        CustomerOrderColors.progressTrack,
                                      ),
                                width: 2,
                              ),
                            ),
                            child: widget.status == 3 || i < widget.status
                                ? Icon(
                                    Icons.check,
                                    key: ValueKey('order-progress-check-$i'),
                                    size: 17,
                                    // Dấu tích trên nền xanh.
                                    color: AppColors.resolve(
                                      context,
                                      // Dấu tích trên nền xanh.
                                      CustomerOrderColors.progressCheck,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                // Mã đơn và nhãn trạng thái.
                                color: AppColors.resolve(
                                  context,
                                  // Mã đơn và nhãn trạng thái.
                                  CustomerOrderColors.title,
                                ),
                                fontSize: 12,
                                height: 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (i == 0 && widget.placedAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                '${widget.placedAt!.hour.toString().padLeft(2, '0')}:${widget.placedAt!.minute.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                  // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                                  color: AppColors.resolve(
                                    context,
                                    // Chú thích trạng thái thanh toán, không phải xác nhận từ trình duyệt.
                                    CustomerOrderColors.description,
                                  ),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );
}
