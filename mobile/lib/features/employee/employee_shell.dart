import 'package:flutter/material.dart';

import '../../core/constants/app_roles.dart';
import '../../core/theme/app_colors.dart';
import '../account/account_screen.dart';
import '../auth/auth_controller.dart';
import 'employee_home_screen.dart';

class EmployeeShellColors {
  EmployeeShellColors._();
  // Nền các màn làm việc của nhân viên.
  static const background = AppColors.background;
  // Nền thanh tiêu đề nhận diện nhà thuốc.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ và nút Trang chủ trên thanh tiêu đề.
  static const headerForeground = AppColors.appBarForeground;
  // Tiêu đề màn tính năng đang chuẩn bị.
  static const workspaceTitle = AppColors.textPrimary;
  // Nội dung mô tả màn tính năng.
  static const workspaceDescription = AppColors.textSecondary;
  // Biểu tượng chức năng.
  static const workspaceIcon = AppColors.primaryDark;
  // Nền biểu tượng chức năng.
  static const workspaceIconBackground = AppColors.primaryLight;
  // Nền ghi chú trạng thái tính năng.
  static const preparationBackground = AppColors.surface;
  // Biểu tượng thông báo tính năng đang chuẩn bị.
  static const preparationIcon = AppColors.textSecondary;
  // Nội dung thông báo tính năng đang chuẩn bị.
  static const preparationText = AppColors.textSecondary;
  // Nền thanh điều hướng dưới.
  static const navigationBackground = AppColors.surface;
  // Viền trên thanh điều hướng dưới.
  static const navigationBorder = AppColors.border;
  // Nhãn mục điều hướng chưa chọn.
  static const navigationLabel = AppColors.textSecondary;
  // Nhãn mục điều hướng đang chọn.
  static const navigationSelectedLabel = AppColors.primaryDark;
  // Biểu tượng mục điều hướng chưa chọn.
  static const navigationIcon = AppColors.textSecondary;
  // Biểu tượng mục điều hướng đang chọn.
  static const navigationSelectedIcon = AppColors.primaryDark;
  // Nền biểu tượng mục điều hướng đang chọn.
  static const navigationSelectedBackground = AppColors.primaryLight;
  // Nền thao tác Tạo đơn ở chính giữa.
  static const createBackground = AppColors.primaryDark;
  // Biểu tượng tạo đơn trên nền xanh.
  static const createIcon = AppColors.surface;
  // Nền huy hiệu số đơn/tin nhắn mới.
  static const badgeBackground = AppColors.error;
  // Chữ huy hiệu số đơn/tin nhắn mới.
  static const badgeText = AppColors.surface;
}

enum _EmployeeDestination {
  messages('Nhắn tin', Icons.forum_outlined, Icons.forum),
  orders('Xử lý đơn', Icons.receipt_long_outlined, Icons.receipt_long),
  createOrder('Tạo đơn', Icons.add_rounded, Icons.add_rounded),
  returns('Đổi trả', Icons.assignment_return_outlined, Icons.assignment_return),
  account('Tài khoản', Icons.person_outline, Icons.person);

  const _EmployeeDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon, selectedIcon;
}

// Chỉ giao diện. Chưa gọi API nghiệp vụ, tạo đơn hay thay đổi trạng thái đơn.
class EmployeeShell extends StatefulWidget {
  const EmployeeShell({
    super.key,
    required this.controller,
    this.homeData = const EmployeeHomeData(),
  });
  final AuthController controller;
  final EmployeeHomeData homeData;
  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  _EmployeeDestination? destination;
  void home() => setState(() => destination = null);
  void select(_EmployeeDestination value) =>
      setState(() => destination = value);
  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user;
    if (widget.controller.stage != AuthStage.authenticated ||
        user?.role != AppRole.employee) {
      return const SizedBox.shrink();
    }
    final content = switch (destination) {
      null => EmployeeHomeScreen(
        userName: user!.name,
        data: widget.homeData,
        onOrders: () => select(_EmployeeDestination.orders),
        onMessages: () => select(_EmployeeDestination.messages),
      ),
      _EmployeeDestination.orders => ListView(
        key: const ValueKey('employee-orders'),
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: EmployeePendingOrders(data: widget.homeData),
            ),
          ),
        ],
      ),
      _EmployeeDestination.messages => const _EmployeeWorkspace(
        key: ValueKey('employee-messages'),
        icon: Icons.forum_outlined,
        title: 'Hộp thư của bạn',
        description: 'Các cuộc trò chuyện với khách hàng sẽ xuất hiện tại đây.',
      ),
      _EmployeeDestination.createOrder => const _EmployeeWorkspace(
        key: ValueKey('employee-create-order'),
        icon: Icons.add_shopping_cart_outlined,
        title: 'Tạo đơn mới',
        description: 'Không gian tạo đơn bán hàng dành cho nhân viên.',
        preparing: true,
      ),
      _EmployeeDestination.returns => const _EmployeeWorkspace(
        key: ValueKey('employee-returns'),
        icon: Icons.assignment_return_outlined,
        title: 'Tiếp nhận đổi trả',
        description: 'Theo dõi và tiếp nhận các yêu cầu đổi trả tại nhà thuốc.',
        preparing: true,
      ),
      _EmployeeDestination.account => AccountScreen(
        auth: widget.controller,
        onHome: home,
      ),
    };
    return PopScope(
      canPop: destination == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) home();
      },
      child: Scaffold(
        key: const ValueKey('employee-shell'),
        backgroundColor: AppColors.resolve(
          context,
          EmployeeShellColors.background,
        ),
        appBar: destination == _EmployeeDestination.account
            ? null
            : AppBar(
                leading: destination == null
                    ? Icon(
                        Icons.local_pharmacy_outlined,
                        color: AppColors.resolveHeader(
                          context,
                          EmployeeShellColors.headerForeground,
                        ),
                      )
                    : IconButton(
                        key: const ValueKey('employee-home-button'),
                        tooltip: 'Trang chủ nhân viên',
                        onPressed: home,
                        icon: const Icon(Icons.home_outlined),
                      ),
                title: Text(destination?.label ?? 'Lan Yến Pharmacy'),
                backgroundColor: AppColors.resolveHeader(
                  context,
                  EmployeeShellColors.headerBackground,
                ),
                foregroundColor: AppColors.resolveHeader(
                  context,
                  EmployeeShellColors.headerForeground,
                ),
              ),
        body: SafeArea(top: false, bottom: false, child: content),
        bottomNavigationBar: _EmployeeNavigation(
          selected: destination,
          data: widget.homeData,
          onSelect: select,
        ),
      ),
    );
  }
}

class _EmployeeWorkspace extends StatelessWidget {
  const _EmployeeWorkspace({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.preparing = false,
  });
  final IconData icon;
  final String title, description;
  final bool preparing;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.resolve(
                    context,
                    EmployeeShellColors.workspaceIconBackground,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: AppColors.resolve(
                    context,
                    EmployeeShellColors.workspaceIcon,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 24,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: AppColors.resolve(
                      context,
                      EmployeeShellColors.workspaceTitle,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                description,
                style: TextStyle(
                  height: 1.6,
                  color: AppColors.resolve(
                    context,
                    EmployeeShellColors.workspaceDescription,
                  ),
                ),
              ),
              if (preparing) ...[
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.resolve(
                      context,
                      EmployeeShellColors.preparationBackground,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 20,
                        color: AppColors.resolve(
                          context,
                          EmployeeShellColors.preparationIcon,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tính năng đang được chuẩn bị.',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.resolve(
                              context,
                              EmployeeShellColors.preparationText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

class _EmployeeNavigation extends StatelessWidget {
  const _EmployeeNavigation({
    required this.selected,
    required this.data,
    required this.onSelect,
  });
  final _EmployeeDestination? selected;
  final EmployeeHomeData data;
  final ValueChanged<_EmployeeDestination> onSelect;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.resolve(context, EmployeeShellColors.navigationBackground),
    child: SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: AppColors.resolve(
                context,
                EmployeeShellColors.navigationBorder,
              ),
            ),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final width = constraints.maxWidth / 5;
            final itemWidth = width < 64 * scale ? 64 * scale : width;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final value in _EmployeeDestination.values)
                    SizedBox(
                      width: itemWidth,
                      child: _EmployeeNavigationItem(
                        destination: value,
                        selected: value == selected,
                        onTap: () => onSelect(value),
                        count: switch (value) {
                          _EmployeeDestination.messages =>
                            data.incomingMessageCount,
                          _EmployeeDestination.orders => data.pendingOrderCount,
                          _ => null,
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _EmployeeNavigationItem extends StatelessWidget {
  const _EmployeeNavigationItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    this.count,
  });
  final _EmployeeDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  @override
  Widget build(BuildContext context) {
    final create = destination == _EmployeeDestination.createOrder;
    final icon = Icon(
      selected ? destination.selectedIcon : destination.icon,
      size: 24,
      color: AppColors.resolve(
        context,
        create
            ? EmployeeShellColors.createIcon
            : selected
            ? EmployeeShellColors.navigationSelectedIcon
            : EmployeeShellColors.navigationIcon,
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: count != null && count! > 0
          ? '${destination.label}, $count ${destination == _EmployeeDestination.messages ? 'tin nhắn đến' : 'đơn chờ xử lý'}'
          : destination.label,
      child: InkWell(
        key: ValueKey('employee-tab-${destination.index}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(create ? 12 : 20),
                    color: create
                        ? AppColors.resolve(
                            context,
                            EmployeeShellColors.createBackground,
                          )
                        : selected
                        ? AppColors.resolve(
                            context,
                            EmployeeShellColors.navigationSelectedBackground,
                          )
                        : null,
                  ),
                  child: Badge(
                    isLabelVisible: count != null && count! > 0,
                    backgroundColor: AppColors.resolve(
                      context,
                      EmployeeShellColors.badgeBackground,
                    ),
                    textColor: AppColors.resolve(
                      context,
                      EmployeeShellColors.badgeText,
                    ),
                    label: Text(
                      count != null && count! > 99 ? '99+' : '${count ?? 0}',
                    ),
                    child: icon,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  destination.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: AppColors.resolve(
                      context,
                      selected
                          ? EmployeeShellColors.navigationSelectedLabel
                          : EmployeeShellColors.navigationLabel,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
