import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../../models/employee_order.dart';

class EmployeeOrderDetailColors {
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
  // Mã đơn hàng.
  static const reference = AppColors.primaryDark;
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
  // Nội dung ghi chú đặt hàng.
  static const note = AppColors.textPrimary;
  // Thông báo khi chưa có chi tiết sản phẩm.
  static const missingItems = AppColors.textSecondary;
  // Lỗi làm mới chi tiết đơn.
  static const readError = AppColors.error;
}

class EmployeeOrderDetailScreen extends StatelessWidget {
  const EmployeeOrderDetailScreen({
    super.key,
    required this.order,
    this.onRefresh,
    this.error,
  });
  final EmployeeOrderPreview order;
  final Future<void> Function()? onRefresh;
  final String? error;
  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('employee-order-detail'),
    backgroundColor: AppColors.resolve(
      context,
      EmployeeOrderDetailColors.background,
    ),
    appBar: AppBar(
      title: const Text('Chi tiết đơn hàng'),
      backgroundColor: AppColors.resolveHeader(
        context,
        EmployeeOrderDetailColors.headerBackground,
      ),
      foregroundColor: AppColors.resolveHeader(
        context,
        EmployeeOrderDetailColors.headerForeground,
      ),
    ),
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
                          color: AppColors.resolve(
                            context,
                            EmployeeOrderDetailColors.readError,
                          ),
                        ),
                      ),
                    ),
                  _OrderSummary(order: order),
                  const SizedBox(height: 20),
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
                    title: order.items == null
                        ? 'Sản phẩm đã đặt'
                        : 'Sản phẩm đã đặt (${order.items!.length})',
                    child: order.items == null || order.items!.isEmpty
                        ? Text(
                            order.items == null
                                ? 'Chi tiết sản phẩm chưa có dữ liệu.'
                                : 'Đơn hàng không có dòng sản phẩm.',
                            style: TextStyle(
                              color: AppColors.resolve(
                                context,
                                EmployeeOrderDetailColors.missingItems,
                              ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < order.items!.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 32,
                                    color: AppColors.resolve(
                                      context,
                                      EmployeeOrderDetailColors.divider,
                                    ),
                                  ),
                                _OrderedProduct(item: order.items![i]),
                              ],
                            ],
                          ),
                  ),
                  _DetailSection(
                    title: 'Thanh toán',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _InfoField(
                          label: 'Hình thức thanh toán',
                          value: order.paymentLabel,
                        ),
                        _InfoField(
                          label: 'Trạng thái thanh toán',
                          value: order.paymentStatusLabel,
                        ),
                        Divider(
                          height: 24,
                          color: AppColors.resolve(
                            context,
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
                          color: AppColors.resolve(
                            context,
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

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.order});
  final EmployeeOrderPreview order;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        order.reference,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: AppColors.resolve(
            context,
            EmployeeOrderDetailColors.reference,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Đặt lúc ${order.placedAtLabel}',
        style: TextStyle(
          fontSize: 14,
          color: AppColors.resolve(context, EmployeeOrderDetailColors.placedAt),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.resolve(
            context,
            order.waiting
                ? EmployeeOrderDetailColors.waitingBackground
                : EmployeeOrderDetailColors.shippingBackground,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              order.waiting
                  ? Icons.receipt_long_outlined
                  : Icons.local_shipping_outlined,
              color: AppColors.resolve(
                context,
                order.waiting
                    ? EmployeeOrderDetailColors.waitingText
                    : EmployeeOrderDetailColors.shippingText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                order.statusLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.resolve(
                    context,
                    order.waiting
                        ? EmployeeOrderDetailColors.waitingText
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

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.resolve(
        context,
        EmployeeOrderDetailColors.sectionBackground,
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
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
              color: AppColors.resolve(
                context,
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

class _InfoField extends StatelessWidget {
  const _InfoField({required this.label, required this.value});
  final String label;
  final String? value;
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
            color: AppColors.resolve(
              context,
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
            color: AppColors.resolve(
              context,
              EmployeeOrderDetailColors.fieldValue,
            ),
          ),
        ),
      ],
    ),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    this.discount = false,
    this.prominent = false,
  });
  final String label;
  final BigInt? amount;
  final bool discount, prominent;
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
            color: AppColors.resolve(
              context,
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
            color: AppColors.resolve(
              context,
              prominent
                  ? EmployeeOrderDetailColors.paymentTotal
                  : EmployeeOrderDetailColors.fieldValue,
            ),
          ),
        ),
      ],
    ),
  );
}

class _OrderedProduct extends StatelessWidget {
  const _OrderedProduct({required this.item});
  final OrderLine item;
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
            color: AppColors.resolve(
              context,
              EmployeeOrderDetailColors.productName,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Số lượng: ${item.quantity}${item.unit.isEmpty ? '' : ' ${item.unit}'}',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.resolve(
              context,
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
            color: AppColors.resolve(
              context,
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
              color: AppColors.resolve(
                context,
                EmployeeOrderDetailColors.productTotal,
              ),
            ),
          ),
        ],
      ],
    );
    return LayoutBuilder(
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
    );
  }
}

class _OrderedProductImage extends StatelessWidget {
  const _OrderedProductImage({required this.item});
  final OrderLine item;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(item.image);
    final fallback = Icon(
      Icons.medication_outlined,
      size: 32,
      color: AppColors.resolve(
        context,
        EmployeeOrderDetailColors.imagePlaceholder,
      ),
    );
    return Container(
      key: ValueKey('employee-product-image-${item.id}'),
      width: 76,
      height: 88,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: AppColors.resolve(
          context,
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
