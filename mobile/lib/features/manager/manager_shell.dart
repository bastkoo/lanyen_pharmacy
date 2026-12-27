// manager_shell.dart — Khung điều hướng quản lý: khuyến mãi, dashboard và tài khoản.
import 'package:flutter/material.dart';

import '../../core/constants/app_roles.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/brand_logo_button.dart';
import '../auth/auth_controller.dart';
import '../account/account_screen.dart';
import 'manager_dashboard_controller.dart';
import 'manager_dashboard_screen.dart';
import 'manager_promotions_screen.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Khung điều hướng quản lý: khuyến mãi, dashboard và tài khoản; giữ nguyên các slot và chú thích màu hiện có.
class ManagerShellColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  ManagerShellColors._();
  // Nền không gian quản lý.
  static const background = AppColors.background;
  // Nền thanh điều hướng.
  static const navigationBackground = AppColors.surface;
  // Nhãn và icon mục đã chọn.
  static const navigationSelected = AppColors.primaryDark;
  // Nhãn và icon mục chưa chọn.
  static const navigationText = AppColors.textSecondary;
  // Nền nhấn mục Dashboard ở giữa.
  static const dashboardBackground = AppColors.primaryLight;
  // Viền thanh điều hướng.
  static const navigationBorder = AppColors.border;
  // Chữ appbar quản lý.
  static const headerText = AppColors.appBarForeground;
  // Nền appbar quản lý.
  static const headerBackground = AppColors.appBarBackground;
  // Mô tả phạm vi chức năng khuyến mãi.
  static const promotionCaption = AppColors.textSecondary;
}

/// Thành phần ManagerShell dùng cho khung điều hướng quản lý: khuyến mãi, dashboard và tài khoản.
class ManagerShell extends StatefulWidget {
  /// Khởi tạo ManagerShell với các dữ liệu và phụ thuộc được truyền vào.
  const ManagerShell({super.key, required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

/// Trạng thái và vòng đời của widget ManagerShell.
class _ManagerShellState extends State<ManagerShell> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final dashboard = ManagerDashboardController(widget.controller);
  int selected = 1;
  final Set<int> visited = {1};
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    dashboard.load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    dashboard.dispose();
    super.dispose();
  }

  /// home: Quay lại trang chủ hoặc dựng nội dung trang chủ theo lớp sử dụng.
  void home() => setState(() => selected = 1);
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng quản lý: khuyến mãi, dashboard và tài khoản.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (widget.controller.stage != AuthStage.authenticated ||
          widget.controller.user?.role != AppRole.manager) {
        return const SizedBox.shrink();
      }
      return PopScope(
        canPop: selected == 1,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) home();
        },
        child: Scaffold(
          key: const ValueKey('manager-shell'),
          // Nền không gian quản lý.
          backgroundColor: AppColors.resolve(
            context,
            // Nền không gian quản lý.
            ManagerShellColors.background,
          ),
          appBar: selected != 1
              ? null
              : AppBar(
                  automaticallyImplyLeading: false,
                  leading: const BrandLogoButton(
                    logoKey: ValueKey('manager-brand-logo'),
                  ),
                  title: const Text('Dashboard'),
                  // Nền appbar quản lý.
                  backgroundColor: AppColors.resolveHeader(
                    context,
                    // Nền appbar quản lý.
                    ManagerShellColors.headerBackground,
                  ),
                  // Chữ appbar quản lý.
                  foregroundColor: AppColors.resolveHeader(
                    context,
                    // Chữ appbar quản lý.
                    ManagerShellColors.headerText,
                  ),
                ),
          body: SafeArea(
            top: selected == 2,
            bottom: false,
            child: IndexedStack(
              index: selected,
              children: [
                visited.contains(0)
                    ? ManagerPromotionsScreen(auth: widget.controller)
                    : const SizedBox.shrink(),
                ManagerDashboardScreen(controller: dashboard),
                visited.contains(2)
                    ? AccountScreen(auth: widget.controller, onHome: home)
                    : const SizedBox.shrink(),
              ],
            ),
          ),
          bottomNavigationBar: Material(
            // Nền thanh điều hướng.
            color: AppColors.resolve(
              context,
              // Nền thanh điều hướng.
              ManagerShellColors.navigationBackground,
            ),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    // Viền thanh điều hướng.
                    color: AppColors.resolve(
                      context,
                      // Viền thanh điều hướng.
                      ManagerShellColors.navigationBorder,
                    ),
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final entry in const {
                        0: ('Khuyến mãi', Icons.local_offer_outlined),
                        1: ('Dashboard', Icons.dashboard_outlined),
                        2: ('Tài khoản', Icons.person_outline),
                      }.entries)
                        Expanded(
                          child: Semantics(
                            selected: selected == entry.key,
                            child: TextButton(
                              key: ValueKey('manager-tab-${entry.key}'),
                              onPressed: () => setState(() {
                                selected = entry.key;
                                visited.add(entry.key);
                              }),
                              style: TextButton.styleFrom(
                                // Nhãn và icon mục đã chọn.
                                foregroundColor: AppColors.resolve(
                                  context,
                                  selected == entry.key
                                      // Nhãn và icon mục đã chọn.
                                      ? ManagerShellColors.navigationSelected
                                      // Nhãn và icon mục chưa chọn.
                                      : ManagerShellColors.navigationText,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 8,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: entry.key == selected
                                          // Màu này thể hiện thành phần giao diện này.
                                          ? AppColors.resolve(
                                              context,
                                              ManagerShellColors
                                                  .dashboardBackground,
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Icon(entry.value.$2),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    entry.value.$1,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
