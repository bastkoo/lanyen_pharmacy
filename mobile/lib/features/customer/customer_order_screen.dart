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
import 'customer_checkout_controller.dart';

class CustomerOrderColors {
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
class CustomerOrderScreen extends StatefulWidget {
  const CustomerOrderScreen({
    super.key,
    required this.api,
    required this.initial,
    this.openPayment,
  });
  final CheckoutApi api;
  final PlacedOrder initial;
  final Future<bool> Function(Uri)? openPayment;
  @override
  State<CustomerOrderScreen> createState() => _CustomerOrderScreenState();
}

// Theo dõi đơn còn chờ thanh toán, làm mới khi quay về ứng dụng và hủy timer khi rời trang.
class _CustomerOrderScreenState extends State<CustomerOrderScreen>
    with WidgetsBindingObserver {
  late PlacedOrder order;
  Timer? timer;
  Uri? payment;
  DateTime? preparedAt;
  bool reading = false, preparing = false, opening = false, foreground = true;
  String? error, linkError;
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

  Future<void> prepare() async {
    if (!order.pendingPayment || preparing || !mounted) return;
    setState(() {
      preparing = true;
      payment = null;
      preparedAt = null;
    });
    try {
      final uri = await widget.api.payment(order.id);
      if (mounted && order.pendingPayment) {
        setState(() {
          payment = uri;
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
          payment = null;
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Web dùng liên kết thật để trình duyệt mở trực tiếp, thay vì window.open có thể bị chặn.
  Widget paymentButton() {
    Widget button(VoidCallback? follow) => FilledButton.icon(
      key: const ValueKey('order-open-payment'),
      onPressed: payment == null || preparing || opening ? null : follow,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.resolve(
          context,
          CustomerOrderColors.paymentButton,
        ),
        foregroundColor: AppColors.resolve(
          context,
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

  @override
  Widget build(BuildContext context) {
    final receipt = _OrderReceipt(order.note);
    final date = order.placedAt;
    final dateText = date == null
        ? 'Đơn hàng #${order.id}'
        : 'Đơn hàng ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Scaffold(
      key: const ValueKey('customer-order'),
      backgroundColor: AppColors.resolve(
        context,
        CustomerOrderColors.background,
      ),
      appBar: AppBar(
        backgroundColor: AppColors.resolveHeader(
          context,
          CustomerOrderColors.headerBackground,
        ),
        foregroundColor: AppColors.resolveHeader(
          context,
          CustomerOrderColors.headerForeground,
        ),
        title: Text(order.statusLabel),
      ),
      bottomNavigationBar: order.pendingPayment
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.resolve(context, CustomerOrderColors.surface),
                child: paymentButton(),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: refresh,
        color: AppColors.resolve(context, CustomerOrderColors.savedIcon),
        child: ListView(
          key: const ValueKey('order-detail-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 20),
          children: [
            if (reading)
              LinearProgressIndicator(
                color: AppColors.resolve(
                  context,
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
                      color: AppColors.resolve(
                        context,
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
                          color: AppColors.resolve(
                            context,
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
                    color: AppColors.resolve(
                      context,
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
            _DetailSection(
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
                    color: AppColors.resolve(
                      context,
                      CustomerOrderColors.divider,
                    ),
                    height: 28,
                  ),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    title: receipt.pickup
                        ? 'Nhận hàng tại'
                        : 'Địa chỉ nhận hàng',
                    value:
                        receipt.address ??
                        'Thông tin nhận hàng chưa được lưu trong đơn.',
                  ),
                  Divider(
                    color: AppColors.resolve(
                      context,
                      CustomerOrderColors.divider,
                    ),
                    height: 28,
                  ),
                  _InfoRow(
                    icon: Icons.local_shipping_outlined,
                    title: 'Trạng thái nhận hàng',
                    value: order.status == 3
                        ? 'Giao hàng thành công'
                        : order.statusLabel,
                  ),
                  if (receipt.note.isNotEmpty) ...[
                    Divider(
                      color: AppColors.resolve(
                        context,
                        CustomerOrderColors.divider,
                      ),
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
            ),
            _DetailSection(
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
            ),
            _DetailSection(
              title: 'Danh sách sản phẩm (${order.items.length})',
              child: Column(
                children: [
                  if (order.items.isEmpty)
                    Text(
                      'Chưa tải được danh sách sản phẩm.',
                      style: TextStyle(
                        color: AppColors.resolve(
                          context,
                          CustomerOrderColors.description,
                        ),
                      ),
                    ),
                  for (var i = 0; i < order.items.length; i++) ...[
                    _DetailProduct(item: order.items[i]),
                    if (i + 1 < order.items.length)
                      Divider(
                        color: AppColors.resolve(
                          context,
                          CustomerOrderColors.divider,
                        ),
                        height: 28,
                      ),
                  ],
                ],
              ),
            ),
            _DetailSection(
              title: 'Thông tin thanh toán',
              child: Column(
                children: [
                  _PaymentRow(
                    label: 'Tổng tiền',
                    value: formatVnd(order.original),
                  ),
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
                  if (order.productDiscount == null ||
                      order.pointsDiscount == null)
                    _PaymentRow(
                      label: 'Tổng giảm giá đã lưu',
                      value: _discount(order.discount),
                    ),
                  _PaymentRow(
                    label: 'Phí vận chuyển',
                    value: receipt.pickup ? 'Không áp dụng' : 'Xác nhận riêng',
                  ),
                  Divider(
                    color: AppColors.resolve(
                      context,
                      CustomerOrderColors.divider,
                    ),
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
                    label: order.status <= 2
                        ? 'Điểm thưởng dự kiến'
                        : 'Điểm thưởng',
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
                          color: AppColors.resolve(
                            context,
                            CustomerOrderColors.description,
                          ),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                ],
              ),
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

String _discount(BigInt amount) =>
    '${amount > BigInt.zero ? '−' : ''}${formatVnd(amount)}';

// Tách đúng snapshot người nhận/địa chỉ đã lưu; không lấy địa chỉ hiện tại để thay đơn cũ.
class _OrderReceipt {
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
  bool known = false, pickup = false;
  String? recipient, address;
  String note = '';
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(20),
    color: AppColors.resolve(context, CustomerOrderColors.surface),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title, value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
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
                color: AppColors.resolve(
                  context,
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

class _DetailProduct extends StatelessWidget {
  const _DetailProduct({required this.item});
  final OrderLine item;
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.medication_outlined,
      size: 30,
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
            color: AppColors.resolve(
              context,
              CustomerOrderColors.imageBackground,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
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

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.coin = false,
  });
  final String label, value;
  final bool strong, coin;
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
              color: AppColors.resolve(
                context,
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
                      ? AppColors.resolve(context, CustomerOrderColors.reward)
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

class _DetailCoin extends StatelessWidget {
  const _DetailCoin();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 22,
      height: 22,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.resolve(context, CustomerOrderColors.coinBackground),
        border: Border.all(
          color: AppColors.resolve(context, CustomerOrderColors.coinEdge),
          width: 1.2,
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.resolve(context, CustomerOrderColors.coinEdge),
            width: .7,
          ),
        ),
        child: Text(
          '₫',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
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
class _OrderProgress extends StatefulWidget {
  const _OrderProgress({required this.status, required this.placedAt});
  final int status;
  final DateTime? placedAt;
  @override
  State<_OrderProgress> createState() => _OrderProgressState();
}

class _OrderProgressState extends State<_OrderProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController flow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool get animate =>
      widget.status > 0 &&
      widget.status < 3 &&
      !MediaQuery.disableAnimationsOf(context);
  void sync() {
    if (animate) {
      if (!flow.isAnimating) flow.repeat();
    } else {
      flow.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  @override
  void didUpdateWidget(covariant _OrderProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    sync();
  }

  @override
  void dispose() {
    flow.dispose();
    super.dispose();
  }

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
                                  ? AppColors.resolve(
                                      context,
                                      CustomerOrderColors.progressComplete,
                                    )
                                  : AppColors.resolve(
                                      context,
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
                                        color: AppColors.resolve(
                                          context,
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
                                  ? AppColors.resolve(
                                      context,
                                      CustomerOrderColors.progressComplete,
                                    )
                                  : AppColors.resolve(
                                      context,
                                      CustomerOrderColors.surface,
                                    ),
                              border: Border.all(
                                color:
                                    widget.status == 3 ||
                                        i <= widget.status && widget.status > 0
                                    ? AppColors.resolve(
                                        context,
                                        CustomerOrderColors.progressComplete,
                                      )
                                    : AppColors.resolve(
                                        context,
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
                                    color: AppColors.resolve(
                                      context,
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
                                color: AppColors.resolve(
                                  context,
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
                                  color: AppColors.resolve(
                                    context,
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
