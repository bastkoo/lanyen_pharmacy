// employee_home_screen.dart — Tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/employee_order.dart';

export '../../models/employee_order.dart' show EmployeeOrderPreview;

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên; giữ nguyên các slot và chú thích màu hiện có.
class EmployeeHomeColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  EmployeeHomeColors._();
  // Lời chào và tiêu đề khu vực.
  static const heading = AppColors.textPrimary;
  // Nhãn vai trò và liên kết xem tất cả.
  static const accent = AppColors.primaryDark;
  // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
  static const supporting = AppColors.textSecondary;
  // Nền số liệu đơn chờ xử lý.
  static const ordersBackground = AppColors.primaryLight;
  // Số lượng đơn chờ xử lý.
  static const ordersCount = AppColors.primaryDark;
  // Biểu tượng đơn chờ xử lý.
  static const ordersIcon = AppColors.primaryDark;
  // Nền số liệu tin nhắn đến.
  static const messagesBackground = AppColors.surface;
  // Số lượng tin nhắn đến.
  static const messagesCount = AppColors.textPrimary;
  // Biểu tượng tin nhắn đến.
  static const messagesIcon = AppColors.primaryDark;
  // Nhãn dưới mỗi số liệu.
  static const metricLabel = AppColors.textPrimary;
  // Viền vùng số liệu tin nhắn.
  static const metricBorder = AppColors.border;
  // Nền danh sách đơn hàng.
  static const listBackground = AppColors.surface;
  // Viền và đường phân cách đơn hàng.
  static const listBorder = AppColors.border;
  // Mã đơn trong danh sách.
  static const orderReference = AppColors.primaryDark;
  // Tên khách trên đơn.
  static const orderCustomer = AppColors.textPrimary;
  // Nền nhãn chờ xử lý.
  static const orderStatusBackground = AppColors.warningBackground;
  // Nội dung nhãn chờ xử lý.
  static const orderStatusText = AppColors.warning;
  // Nền biểu tượng danh sách chưa có dữ liệu.
  static const emptyIconBackground = AppColors.primaryLight;
  // Biểu tượng danh sách chưa có dữ liệu.
  static const emptyIcon = AppColors.primaryDark;
  // Biểu tượng lời nhắc mở hộp thư.
  static const inboxIcon = AppColors.primaryDark;
  // Nền lời nhắc mở hộp thư.
  static const inboxBackground = AppColors.surface;
  // Lỗi tải dữ liệu tổng quan nhân viên.
  static const readError = AppColors.error;
  // Chỉ báo tải tổng quan và kéo làm mới.
  static const readProgress = AppColors.primary;
}

// Dữ liệu trình bày của giao diện nhân viên, chưa ánh xạ một API mới.
// null là chưa có dữ liệu; không dùng 0 để giả định số liệu máy chủ.
/// Lớp EmployeeHomeData phục vụ tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
class EmployeeHomeData {
  /// Khởi tạo EmployeeHomeData với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeHomeData({
    this.pendingOrderCount,
    this.incomingMessageCount,
    this.orders,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int? pendingOrderCount, incomingMessageCount;
  final List<EmployeeOrderPreview>? orders;

  /// waitingOrders: Lấy các đơn chờ xử lý để hiển thị trên tổng quan nhân viên.
  List<EmployeeOrderPreview>? get waitingOrders {
    if (orders == null) return null;
    // Chỉ trạng thái 1 do người dùng chỉ định; không suy diễn trạng thái khác.
    final waiting = orders!.where((order) => order.status == 1).toList();
    waiting.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return waiting;
  }
}

/// Thành phần EmployeeHomeScreen dùng cho tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
class EmployeeHomeScreen extends StatelessWidget {
  /// Khởi tạo EmployeeHomeScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeHomeScreen({
    super.key,
    required this.userName,
    required this.data,
    required this.onOrders,
    required this.onMessages,
    this.loading = false,
    this.error,
    this.onRefresh,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String userName;
  final EmployeeHomeData data;
  final VoidCallback onOrders, onMessages;
  final bool loading;
  final String? error;
  final Future<void> Function()? onRefresh;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    // Chỉ báo tải tổng quan và kéo làm mới.
    color: AppColors.resolve(context, EmployeeHomeColors.readProgress),
    onRefresh: onRefresh ?? () async {},
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      key: const ValueKey('employee-home'),
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (loading)
                  LinearProgressIndicator(
                    // Chỉ báo tải tổng quan và kéo làm mới.
                    color: AppColors.resolve(
                      context,
                      // Chỉ báo tải tổng quan và kéo làm mới.
                      EmployeeHomeColors.readProgress,
                    ),
                  ),
                if (error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      data.orders == null
                          ? error!
                          : 'Chưa thể cập nhật. Đang hiển thị dữ liệu lần tải trước. $error',
                      style: TextStyle(
                        // Lỗi tải dữ liệu tổng quan nhân viên.
                        color: AppColors.resolve(
                          context,
                          // Lỗi tải dữ liệu tổng quan nhân viên.
                          EmployeeHomeColors.readError,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: loading ? null : onRefresh,
                    child: const Text('Thử lại'),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Nhân viên',
                  key: const ValueKey('shell-employee'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    // Nhãn vai trò và liên kết xem tất cả.
                    color: AppColors.resolve(
                      context,
                      // Nhãn vai trò và liên kết xem tất cả.
                      EmployeeHomeColors.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: true,
                  child: Text(
                    'Xin chào, $userName',
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      // Lời chào và tiêu đề khu vực.
                      color: AppColors.resolve(
                        context,
                        // Lời chào và tiêu đề khu vực.
                        EmployeeHomeColors.heading,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cùng Lan Yến chăm sóc từng yêu cầu.',
                  style: TextStyle(
                    fontSize: 14,
                    // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
                    color: AppColors.resolve(
                      context,
                      // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
                      EmployeeHomeColors.supporting,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked =
                        constraints.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(16) > 22;
                    final orders = _WorkMetric(
                      label: 'Đơn chờ xử lý',
                      count: data.pendingOrderCount,
                      icon: Icons.receipt_long_outlined,
                      isOrders: true,
                      onTap: onOrders,
                    );
                    final messages = _WorkMetric(
                      label: 'Tin nhắn đến',
                      count: data.incomingMessageCount,
                      icon: Icons.mark_chat_unread_outlined,
                      isOrders: false,
                      onTap: onMessages,
                    );
                    return stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              orders,
                              const SizedBox(height: 12),
                              messages,
                            ],
                          )
                        : IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: orders),
                                const SizedBox(width: 12),
                                Expanded(child: messages),
                              ],
                            ),
                          );
                  },
                ),
                const SizedBox(height: 28),
                EmployeePendingOrders(
                  data: data,
                  preview: true,
                  onViewAll: onOrders,
                ),
                const SizedBox(height: 20),
                Material(
                  // Nền lời nhắc mở hộp thư.
                  color: AppColors.resolve(
                    context,
                    // Nền lời nhắc mở hộp thư.
                    EmployeeHomeColors.inboxBackground,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: Icon(
                      Icons.forum_outlined,
                      // Biểu tượng lời nhắc mở hộp thư.
                      color: AppColors.resolve(
                        context,
                        // Biểu tượng lời nhắc mở hộp thư.
                        EmployeeHomeColors.inboxIcon,
                      ),
                    ),
                    title: Text(
                      'Mở hộp thư',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        // Lời chào và tiêu đề khu vực.
                        color: AppColors.resolve(
                          context,
                          // Lời chào và tiêu đề khu vực.
                          EmployeeHomeColors.heading,
                        ),
                      ),
                    ),
                    subtitle: Text(
                      'Theo dõi trao đổi với khách hàng',
                      style: TextStyle(
                        fontSize: 12,
                        // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
                        color: AppColors.resolve(
                          context,
                          // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
                          EmployeeHomeColors.supporting,
                        ),
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      // Biểu tượng lời nhắc mở hộp thư.
                      color: AppColors.resolve(
                        context,
                        // Biểu tượng lời nhắc mở hộp thư.
                        EmployeeHomeColors.inboxIcon,
                      ),
                    ),
                    onTap: onMessages,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Thành phần _WorkMetric dùng cho tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
class _WorkMetric extends StatelessWidget {
  /// Khởi tạo _WorkMetric với các dữ liệu và phụ thuộc được truyền vào.
  const _WorkMetric({
    required this.label,
    required this.count,
    required this.icon,
    required this.isOrders,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final int? count;
  final IconData icon;
  final bool isOrders;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
  @override
  Widget build(BuildContext context) => Material(
    // Nền số liệu đơn chờ xử lý.
    color: AppColors.resolve(
      context,
      isOrders
          // Nền số liệu đơn chờ xử lý.
          ? EmployeeHomeColors.ordersBackground
          // Nền số liệu tin nhắn đến.
          : EmployeeHomeColors.messagesBackground,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: isOrders
          ? BorderSide.none
          : BorderSide(
              // Viền vùng số liệu tin nhắn.
              color: AppColors.resolve(
                context,
                // Viền vùng số liệu tin nhắn.
                EmployeeHomeColors.metricBorder,
              ),
            ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 24,
              // Biểu tượng đơn chờ xử lý.
              color: AppColors.resolve(
                context,
                isOrders
                    // Biểu tượng đơn chờ xử lý.
                    ? EmployeeHomeColors.ordersIcon
                    // Biểu tượng tin nhắn đến.
                    : EmployeeHomeColors.messagesIcon,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              count?.toString() ?? '—',
              key: ValueKey(
                isOrders ? 'employee-pending-count' : 'employee-message-count',
              ),
              semanticsLabel: count == null ? 'Chưa có dữ liệu' : '$count',
              style: TextStyle(
                fontSize: 32,
                height: 1.2,
                fontWeight: FontWeight.w600,
                // Số lượng đơn chờ xử lý.
                color: AppColors.resolve(
                  context,
                  isOrders
                      // Số lượng đơn chờ xử lý.
                      ? EmployeeHomeColors.ordersCount
                      // Số lượng tin nhắn đến.
                      : EmployeeHomeColors.messagesCount,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                // Nhãn dưới mỗi số liệu.
                color: AppColors.resolve(
                  context,
                  // Nhãn dưới mỗi số liệu.
                  EmployeeHomeColors.metricLabel,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// Trang chủ lấy tối đa 5 đơn mới nhất; mục Xử lý đơn dùng toàn bộ danh sách được cấp.
/// Thành phần EmployeePendingOrders dùng cho tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
class EmployeePendingOrders extends StatelessWidget {
  /// Khởi tạo EmployeePendingOrders với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeePendingOrders({
    super.key,
    required this.data,
    this.preview = false,
    this.onViewAll,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeHomeData data;
  final bool preview;
  final VoidCallback? onViewAll;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
  @override
  Widget build(BuildContext context) {
    final waiting = data.waitingOrders;
    final orders = preview ? waiting?.take(5).toList() : waiting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(
                preview ? 'Đơn hàng mới nhất' : 'Đơn chờ xử lý',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  // Lời chào và tiêu đề khu vực.
                  color: AppColors.resolve(context, EmployeeHomeColors.heading),
                ),
              ),
            ),
            if (onViewAll != null)
              TextButton(
                onPressed: onViewAll,
                key: const ValueKey('employee-view-all-orders'),
                child: Text(
                  'Xem tất cả',
                  style: TextStyle(
                    // Nhãn vai trò và liên kết xem tất cả.
                    color: AppColors.resolve(
                      context,
                      // Nhãn vai trò và liên kết xem tất cả.
                      EmployeeHomeColors.accent,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            // Nền danh sách đơn hàng.
            color: AppColors.resolve(
              context,
              // Nền danh sách đơn hàng.
              EmployeeHomeColors.listBackground,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              // Viền và đường phân cách đơn hàng.
              color: AppColors.resolve(context, EmployeeHomeColors.listBorder),
            ),
          ),
          child: orders == null || orders.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          // Nền biểu tượng danh sách chưa có dữ liệu.
                          color: AppColors.resolve(
                            context,
                            // Nền biểu tượng danh sách chưa có dữ liệu.
                            EmployeeHomeColors.emptyIconBackground,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.receipt_long_outlined,
                          size: 28,
                          // Biểu tượng danh sách chưa có dữ liệu.
                          color: AppColors.resolve(
                            context,
                            // Biểu tượng danh sách chưa có dữ liệu.
                            EmployeeHomeColors.emptyIcon,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        orders == null
                            ? 'Chưa có dữ liệu đơn hàng'
                            : 'Chưa có đơn chờ xử lý',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          // Lời chào và tiêu đề khu vực.
                          color: AppColors.resolve(
                            context,
                            // Lời chào và tiêu đề khu vực.
                            EmployeeHomeColors.heading,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        orders == null
                            ? 'Các đơn chờ xử lý mới nhất sẽ xuất hiện tại đây.'
                            : 'Các đơn chờ xử lý mới sẽ được hiển thị tại đây.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
                          color: AppColors.resolve(
                            context,
                            // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
                            EmployeeHomeColors.supporting,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < orders.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          // Viền và đường phân cách đơn hàng.
                          color: AppColors.resolve(
                            context,
                            // Viền và đường phân cách đơn hàng.
                            EmployeeHomeColors.listBorder,
                          ),
                        ),
                      _WaitingOrderRow(order: orders[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// Thành phần _WaitingOrderRow dùng cho tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
class _WaitingOrderRow extends StatelessWidget {
  /// Khởi tạo _WaitingOrderRow với các dữ liệu và phụ thuộc được truyền vào.
  const _WaitingOrderRow({required this.order});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrderPreview order;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tổng quan công việc, chỉ số và đơn chờ xử lý của nhân viên.
  @override
  Widget build(BuildContext context) {
    return Padding(
      key: ValueKey('employee-order-${order.reference}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                order.reference,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  // Mã đơn trong danh sách.
                  color: AppColors.resolve(
                    context,
                    // Mã đơn trong danh sách.
                    EmployeeHomeColors.orderReference,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  // Nền nhãn chờ xử lý.
                  color: AppColors.resolve(
                    context,
                    // Nền nhãn chờ xử lý.
                    EmployeeHomeColors.orderStatusBackground,
                  ),
                ),
                child: Text(
                  'Chờ xử lý',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    // Nội dung nhãn chờ xử lý.
                    color: AppColors.resolve(
                      context,
                      // Nội dung nhãn chờ xử lý.
                      EmployeeHomeColors.orderStatusText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.customerName.isEmpty
                ? 'Chưa có tên khách hàng'
                : order.customerName,
            style: TextStyle(
              fontSize: 14,
              // Tên khách trên đơn.
              color: AppColors.resolve(
                context,
                // Tên khách trên đơn.
                EmployeeHomeColors.orderCustomer,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            order.placedAtLabel,
            style: TextStyle(
              fontSize: 12,
              // Mô tả, thời điểm đặt đơn và trạng thái chưa có dữ liệu.
              color: AppColors.resolve(context, EmployeeHomeColors.supporting),
            ),
          ),
        ],
      ),
    );
  }
}
