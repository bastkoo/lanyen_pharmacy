// employee_orders_screen.dart — Tìm kiếm, lọc và hiển thị thẻ đơn chờ xử lý hoặc đang giao.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/employee_order.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Tìm kiếm, lọc và hiển thị thẻ đơn chờ xử lý hoặc đang giao; giữ nguyên các slot và chú thích màu hiện có.
class EmployeeOrdersColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  EmployeeOrdersColors._();
  // Tiêu đề và tên khách trên thẻ.
  static const heading = AppColors.textPrimary;
  // Nền danh sách phẳng theo thiết kế xử lý đơn.
  static const listBackground = AppColors.background;
  // Nền và chữ ảnh đại diện viết tắt của khách.
  static const avatarBackground = AppColors.primaryLight;
  static const avatarText = AppColors.primaryDark;
  // Mô tả, thời gian và thông tin thanh toán.
  static const supporting = AppColors.textSecondary;
  // Nền thẻ đơn hàng.
  static const card = AppColors.surface;
  // Đường viền thẻ đơn hàng.
  static const cardBorder = AppColors.border;
  // Mã đơn và mũi tên mở chi tiết.
  static const reference = AppColors.primaryDark;
  // Số tiền thanh toán trên thẻ.
  static const amount = AppColors.primaryDark;
  // Biểu tượng thông tin đơn hàng.
  static const metadataIcon = AppColors.textSecondary;
  // Nền nhóm trạng thái đang chọn.
  static const filterSelected = AppColors.primaryLight;
  // Nền nhóm trạng thái chưa chọn.
  static const filterBackground = AppColors.surface;
  // Nhãn và viền nhóm trạng thái đang chọn.
  static const filterAccent = AppColors.primaryDark;
  // Nhãn nhóm chưa chọn.
  static const filterText = AppColors.textSecondary;
  // Viền nhóm chưa chọn, tách nhẹ khỏi nhóm đang chọn.
  static const filterBorder = AppColors.border;
  // Chữ nhãn trạng thái chờ xử lý.
  static const waitingText = AppColors.warning;
  // Nền nhãn trạng thái chờ xử lý.
  static const waitingBackground = AppColors.warningBackground;
  // Chữ nhãn trạng thái đang giao.
  static const shippingText = AppColors.primaryDark;
  // Nền nhãn trạng thái đang giao.
  static const shippingBackground = AppColors.primaryLight;
  // Nền biểu tượng danh sách chưa có dữ liệu.
  static const emptyBackground = AppColors.primaryLight;
  // Biểu tượng danh sách chưa có dữ liệu.
  static const emptyIcon = AppColors.primaryDark;
  // Lỗi đọc danh sách đơn từ máy chủ.
  static const readError = AppColors.error;
  // Chỉ báo tải danh sách và kéo làm mới.
  static const readProgress = AppColors.primary;
  // Nền ô tìm kiếm đơn hàng.
  static const searchBackground = AppColors.surface;
  // Nội dung và nhãn ô tìm kiếm.
  static const searchText = AppColors.textPrimary;
  // Viền và biểu tượng ô tìm kiếm.
  static const searchBorder = AppColors.textSecondary;
  // Viền khi đang nhập tìm kiếm.
  static const searchFocus = AppColors.primaryDark;
  // Chữ trạng thái đã thanh toán.
  static const paymentPaid = AppColors.success;
  // Chữ trạng thái chưa thanh toán.
  static const paymentUnpaid = AppColors.error;
  // Chữ nút hủy đơn.
  static const cancelText = AppColors.error;
}

/// Các giá trị trạng thái hoặc lựa chọn dùng cho tìm kiếm, lọc và hiển thị thẻ đơn chờ xử lý hoặc đang giao.
enum _OrderGroup { waiting, shipping }

/// Thành phần EmployeeOrdersScreen dùng cho tìm kiếm, lọc và hiển thị thẻ đơn chờ xử lý hoặc đang giao.
class EmployeeOrdersScreen extends StatefulWidget {
  /// Khởi tạo EmployeeOrdersScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeOrdersScreen({
    super.key,
    required this.orders,
    required this.onOrder,
    this.loading = false,
    this.error,
    this.total,
    this.hasMore = false,
    this.onFilter,
    this.onRefresh,
    this.onMore,
    this.onRetry,
    this.search = '',
    this.onSearch,
    this.actionMessage,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<EmployeeOrderPreview>? orders;
  final ValueChanged<EmployeeOrderPreview> onOrder;
  final bool loading, hasMore;
  final String? error;
  final int? total;
  final ValueChanged<String>? onFilter;
  final Future<void> Function()? onRefresh, onMore, onRetry;
  final String search;
  final ValueChanged<String>? onSearch;
  final String? actionMessage;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeOrdersScreen> createState() => _EmployeeOrdersScreenState();
}

/// Trạng thái và vòng đời của widget EmployeeOrdersScreen.
class _EmployeeOrdersScreenState extends State<EmployeeOrdersScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final search = TextEditingController(text: widget.search);
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  _OrderGroup group = _OrderGroup.waiting;
  bool newest = true;
  final Map<_OrderGroup, int> counts = {};

  /// Dựng ô tìm kiếm và hai bộ lọc đơn chờ xử lý, đang giao.
  Widget _buildFilters(BuildContext context) => Material(
    // Nền nhóm trạng thái chưa chọn.
    color: AppColors.resolve(context, EmployeeOrdersColors.filterBackground),
    child: Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            // Đường viền thẻ đơn hàng.
            color: AppColors.resolve(context, EmployeeOrdersColors.cardBorder),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('employee-order-search'),
                controller: search,
                maxLength: 100,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  FocusScope.of(context).unfocus();
                  widget.onSearch?.call(value);
                },
                style: TextStyle(
                  // Nội dung và nhãn ô tìm kiếm.
                  color: AppColors.resolve(
                    context,
                    // Nội dung và nhãn ô tìm kiếm.
                    EmployeeOrdersColors.searchText,
                  ),
                ),
                decoration: InputDecoration(
                  labelText: 'SĐT, tên khách hoặc mã đơn',
                  counterText: '',
                  filled: true,
                  // Nền ô tìm kiếm đơn hàng.
                  fillColor: AppColors.resolve(
                    context,
                    // Nền ô tìm kiếm đơn hàng.
                    EmployeeOrdersColors.searchBackground,
                  ),
                  labelStyle: TextStyle(
                    // Nội dung và nhãn ô tìm kiếm.
                    color: AppColors.resolve(
                      context,
                      // Nội dung và nhãn ô tìm kiếm.
                      EmployeeOrdersColors.searchText,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide(
                      // Viền và biểu tượng ô tìm kiếm.
                      color: AppColors.resolve(
                        context,
                        // Viền và biểu tượng ô tìm kiếm.
                        EmployeeOrdersColors.searchBorder,
                      ),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide(
                      // Viền khi đang nhập tìm kiếm.
                      color: AppColors.resolve(
                        context,
                        // Viền khi đang nhập tìm kiếm.
                        EmployeeOrdersColors.searchFocus,
                      ),
                      width: 2,
                    ),
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Tìm đơn hàng',
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      widget.onSearch?.call(search.text);
                    },
                    icon: Icon(
                      Icons.search,
                      // Viền và biểu tượng ô tìm kiếm.
                      color: AppColors.resolve(
                        context,
                        // Viền và biểu tượng ô tìm kiếm.
                        EmployeeOrdersColors.searchBorder,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final value in _OrderGroup.values)
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                width: 2,
                                // Nhãn và viền nhóm trạng thái đang chọn.
                                color: AppColors.resolve(
                                  context,
                                  group == value
                                      // Nhãn và viền nhóm trạng thái đang chọn.
                                      ? EmployeeOrdersColors.filterAccent
                                      // Viền nhóm chưa chọn, tách nhẹ khỏi nhóm đang chọn.
                                      : EmployeeOrdersColors.filterBorder,
                                ),
                              ),
                            ),
                          ),
                          child: Semantics(
                            selected: group == value,
                            child: TextButton(
                              key: ValueKey('employee-filter-${value.name}'),
                              onPressed: () {
                                setState(() => group = value);
                                widget.onFilter?.call(
                                  value == _OrderGroup.waiting
                                      ? 'processing'
                                      : 'shipping',
                                );
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                  horizontal: 8,
                                ),
                                shape: const RoundedRectangleBorder(),
                                // Nhãn và viền nhóm trạng thái đang chọn.
                                foregroundColor: AppColors.resolve(
                                  context,
                                  group == value
                                      // Nhãn và viền nhóm trạng thái đang chọn.
                                      ? EmployeeOrdersColors.filterAccent
                                      // Nhãn nhóm chưa chọn.
                                      : EmployeeOrdersColors.filterText,
                                ),
                              ),
                              child: Text(
                                '${value == _OrderGroup.waiting ? 'Chờ xử lý' : 'Đang giao'}${counts[value] != null ? '  ${counts[value]}' : ''}',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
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
  );

  /// Dựng danh sách đã lọc, trạng thái tải/lỗi và thao tác tải thêm đơn.
  Widget _buildOrderList(
    BuildContext context,
    List<EmployeeOrderPreview>? orders,
  ) => Expanded(
    child: RefreshIndicator(
      // Chỉ báo tải danh sách và kéo làm mới.
      color: AppColors.resolve(context, EmployeeOrdersColors.readProgress),
      onRefresh: widget.onRefresh ?? () async {},
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        key: const ValueKey('employee-orders'),
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.actionMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          widget.actionMessage!,
                          style: TextStyle(
                            // Tiêu đề và tên khách trên thẻ.
                            color: AppColors.resolve(
                              context,
                              // Tiêu đề và tên khách trên thẻ.
                              EmployeeOrdersColors.heading,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    children: [
                      Text(
                        'ĐƠN HÀNG GẦN ĐÂY',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: .4,
                          // Mô tả, thời gian và thông tin thanh toán.
                          color: AppColors.resolve(
                            context,
                            // Mô tả, thời gian và thông tin thanh toán.
                            EmployeeOrdersColors.supporting,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => newest = !newest),
                        icon: const Icon(Icons.sort, size: 18),
                        label: Text(newest ? 'Mới nhất' : 'Cũ nhất'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (widget.loading)
                    LinearProgressIndicator(
                      // Chỉ báo tải danh sách và kéo làm mới.
                      color: AppColors.resolve(
                        context,
                        // Chỉ báo tải danh sách và kéo làm mới.
                        EmployeeOrdersColors.readProgress,
                      ),
                    ),
                  if (widget.error != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        widget.error!,
                        style: TextStyle(
                          // Lỗi đọc danh sách đơn từ máy chủ.
                          color: AppColors.resolve(
                            context,
                            // Lỗi đọc danh sách đơn từ máy chủ.
                            EmployeeOrdersColors.readError,
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.loading ? null : widget.onRetry,
                      child: const Text('Thử lại'),
                    ),
                  ],
                  if (!widget.loading &&
                      widget.error == null &&
                      (orders == null || orders.isEmpty))
                    _EmptyOrders(
                      unknown: orders == null,
                      shipping: group == _OrderGroup.shipping,
                    )
                  else
                    for (final order in orders ?? <EmployeeOrderPreview>[])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _OrderCard(
                          order: order,
                          onTap: () => widget.onOrder(order),
                        ),
                      ),
                  if (widget.hasMore)
                    OutlinedButton(
                      onPressed: widget.loading ? null : widget.onMore,
                      child: Text(widget.loading ? 'Đang tải…' : 'Xem thêm'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tìm kiếm, lọc và hiển thị thẻ đơn chờ xử lý hoặc đang giao.
  @override
  Widget build(BuildContext context) {
    final orders = widget.orders
        ?.where(
          (order) =>
              group == _OrderGroup.waiting ? order.waiting : order.status == 2,
        )
        .toList();
    if (!widget.loading && widget.total != null) counts[group] = widget.total!;
    if (widget.onFilter == null && widget.orders != null) {
      counts[_OrderGroup.waiting] = widget.orders!
          .where((order) => order.waiting)
          .length;
      counts[_OrderGroup.shipping] = widget.orders!
          .where((order) => order.status == 2)
          .length;
    }
    orders?.sort(
      (a, b) => newest
          ? b.createdAt.compareTo(a.createdAt)
          : a.createdAt.compareTo(b.createdAt),
    );
    return Column(
      children: [_buildFilters(context), _buildOrderList(context, orders)],
    );
  }
}

/// Thẻ tóm tắt đơn hàng, trạng thái và thao tác liên quan.
class _OrderCard extends StatelessWidget {
  /// Khởi tạo _OrderCard với các dữ liệu và phụ thuộc được truyền vào.
  const _OrderCard({required this.order, required this.onTap});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thẻ tóm tắt đơn hàng, trạng thái và thao tác liên quan.
  @override
  Widget build(BuildContext context) {
    /// color: Lấy màu hiển thị tương ứng với Theme hiện hành.
    // Màu này thể hiện thành phần giao diện này.
    Color color(Color value) => AppColors.resolve(context, value);
    final name = order.customerName.isEmpty
        ? 'Chưa có tên khách hàng'
        : order.customerName;
    final words = order.customerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((v) => v.isNotEmpty)
        .toList();
    final initials = words.isEmpty
        ? '?'
        : String.fromCharCode(words.first.runes.first) +
              (words.length > 1
                  ? String.fromCharCode(words.last.runes.first)
                  : '');
    final phone = order.customerPhone;
    // Chuẩn hóa đầu số Việt Nam để nhân viên đọc và liên hệ trực tiếp.
    final displayPhone = phone?.startsWith('+84') == true
        ? '0${phone!.substring(3)}'
        : phone;
    final customer = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            // Nền và chữ ảnh đại diện viết tắt của khách.
            color: color(EmployeeOrdersColors.avatarBackground),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            initials.toUpperCase(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              // Màu này thể hiện nội dung chữ.
              color: color(EmployeeOrdersColors.avatarText),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 17,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  // Tiêu đề và tên khách trên thẻ.
                  color: color(EmployeeOrdersColors.heading),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.phone_outlined,
                    size: 15,
                    // Biểu tượng thông tin đơn hàng.
                    color: color(EmployeeOrdersColors.metadataIcon),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      displayPhone == null || displayPhone.isEmpty
                          ? 'Chưa có số điện thoại'
                          : displayPhone,
                      style: TextStyle(
                        fontSize: 13,
                        // Mô tả, thời gian và thông tin thanh toán.
                        color: color(EmployeeOrdersColors.supporting),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
    final money = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          order.total == null ? 'Chưa có số tiền' : formatVnd(order.total!),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            // Số tiền thanh toán trên thẻ.
            color: color(EmployeeOrdersColors.amount),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          order.paymentLabel,
          style: TextStyle(
            fontSize: 13,
            // Mô tả, thời gian và thông tin thanh toán.
            color: color(EmployeeOrdersColors.supporting),
          ),
        ),
      ],
    );
    return Material(
      // Nền thẻ đơn hàng.
      color: color(EmployeeOrdersColors.card),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        // Đường viền thẻ đơn hàng.
        side: BorderSide(color: color(EmployeeOrdersColors.cardBorder)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('employee-processing-order-${order.reference}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    '#${order.reference.replaceFirst(RegExp(r"^#"), "")}',
                    style: TextStyle(
                      fontSize: 13,
                      // Mã đơn và mũi tên mở chi tiết.
                      color: color(EmployeeOrdersColors.reference),
                    ),
                  ),
                  Text(
                    order.placedAtLabel,
                    style: TextStyle(
                      fontSize: 12,
                      // Mô tả, thời gian và thông tin thanh toán.
                      color: color(EmployeeOrdersColors.supporting),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 300 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 20) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: customer),
                        const SizedBox(width: 20),
                        Flexible(flex: 2, child: money),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      customer,
                      const SizedBox(height: 12),
                      Align(alignment: Alignment.centerRight, child: money),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Icon(
                            Icons.circle,
                            size: 8,
                            color: color(
                              order.paymentStatus == 1
                                  // Chữ trạng thái đã thanh toán.
                                  ? EmployeeOrdersColors.paymentPaid
                                  // Chữ trạng thái chưa thanh toán.
                                  : EmployeeOrdersColors.paymentUnpaid,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            order.paymentStatusLabel,
                            style: TextStyle(
                              fontSize: 13,
                              color: color(
                                order.paymentStatus == 1
                                    // Chữ trạng thái đã thanh toán.
                                    ? EmployeeOrdersColors.paymentPaid
                                    // Chữ trạng thái chưa thanh toán.
                                    : EmployeeOrdersColors.paymentUnpaid,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Chi tiết',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          // Mã đơn và mũi tên mở chi tiết.
                          color: color(EmployeeOrdersColors.reference),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Trạng thái chưa có đơn theo bộ lọc hiện tại.
class _EmptyOrders extends StatelessWidget {
  /// Khởi tạo _EmptyOrders với các dữ liệu và phụ thuộc được truyền vào.
  const _EmptyOrders({required this.unknown, required this.shipping});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final bool unknown, shipping;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Trạng thái chưa có đơn theo bộ lọc hiện tại.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            // Nền biểu tượng danh sách chưa có dữ liệu.
            color: AppColors.resolve(
              context,
              // Nền biểu tượng danh sách chưa có dữ liệu.
              EmployeeOrdersColors.emptyBackground,
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(
            shipping
                ? Icons.local_shipping_outlined
                : Icons.receipt_long_outlined,
            size: 32,
            // Biểu tượng danh sách chưa có dữ liệu.
            color: AppColors.resolve(context, EmployeeOrdersColors.emptyIcon),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          unknown
              ? 'Chưa có dữ liệu đơn hàng'
              : shipping
              ? 'Chưa có đơn đang giao'
              : 'Chưa có đơn chờ xử lý',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            // Tiêu đề và tên khách trên thẻ.
            color: AppColors.resolve(context, EmployeeOrdersColors.heading),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Thông tin khách hàng và đơn hàng sẽ xuất hiện tại đây.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            // Mô tả, thời gian và thông tin thanh toán.
            color: AppColors.resolve(context, EmployeeOrdersColors.supporting),
          ),
        ),
      ],
    ),
  );
}
