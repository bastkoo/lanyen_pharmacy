// employee_shell.dart — Khung điều hướng nhân viên và các trang công việc.
import 'package:flutter/material.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/brand_logo_button.dart';
import '../account/account_screen.dart';
import '../auth/auth_controller.dart';
import 'employee_home_screen.dart';
import 'employee_orders_screen.dart';
import 'employee_order_detail_screen.dart';
import 'employee_orders_controller.dart';
import '../chat/chat_controller.dart';
import 'employee_messages_screen.dart';
import 'employee_returns_screen.dart';
import 'employee_counter_screen.dart';
import 'employee_counter_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Khung điều hướng nhân viên và các trang công việc; giữ nguyên các slot và chú thích màu hiện có.
class EmployeeShellColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  EmployeeShellColors._();
  // Nền các màn làm việc của nhân viên.
  static const background = AppColors.background;
  // Nền thanh tiêu đề nhận diện nhà thuốc.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ trên thanh tiêu đề.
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
  // Lỗi tải chi tiết đơn từ máy chủ.
  static const readError = AppColors.error;
  // Vòng chờ tải chi tiết đơn.
  static const readProgress = AppColors.primary;
}

/// Các giá trị trạng thái hoặc lựa chọn dùng cho khung điều hướng nhân viên và các trang công việc.
enum _EmployeeDestination {
  messages('Nhắn tin', Icons.forum_outlined, Icons.forum),
  orders('Xử lý đơn', Icons.receipt_long_outlined, Icons.receipt_long),
  createOrder('Tạo đơn', Icons.add_rounded, Icons.add_rounded),
  returns('Đổi trả', Icons.assignment_return_outlined, Icons.assignment_return),
  account('Tài khoản', Icons.person_outline, Icons.person);

  /// Khởi tạo _EmployeeDestination với các dữ liệu và phụ thuộc được truyền vào.
  const _EmployeeDestination(this.label, this.icon, this.selectedIcon);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final IconData icon, selectedIcon;
}

// Dữ liệu thật qua JWT; homeData chỉ được inject cho kiểm thử/ảnh dựng cô lập.
/// Thành phần EmployeeShell dùng cho khung điều hướng nhân viên và các trang công việc.
class EmployeeShell extends StatefulWidget {
  /// Khởi tạo EmployeeShell với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeShell({super.key, required this.controller, this.homeData});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;
  final EmployeeHomeData? homeData;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

/// Trạng thái và vòng đời của widget EmployeeShell.
class _EmployeeShellState extends State<EmployeeShell> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final EmployeeOrdersController? ordersController;
  late final ChatInboxController? inbox;
  late final EmployeeCounterController? counter;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    counter = widget.homeData == null
        ? EmployeeCounterController(widget.controller)
        : null;
    ordersController = widget.homeData == null
        ? EmployeeOrdersController(widget.controller)
        : null;
    ordersController?.loadHome();
    inbox = widget.homeData == null
        ? ChatInboxController(widget.controller)
        : null;
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    counter?.dispose();
    ordersController?.dispose();
    inbox?.dispose();
    super.dispose();
  }

  /// data: Lấy dữ liệu hiện tại dùng cho trang nhân viên.
  EmployeeHomeData get data =>
      widget.homeData ??
      EmployeeHomeData(
        pendingOrderCount: ordersController!.pendingCount,
        incomingMessageCount: inbox?.count,
        orders: ordersController!.homeOrders,
      );
  _EmployeeDestination? destination;

  /// home: Quay lại trang chủ hoặc dựng nội dung trang chủ theo lớp sử dụng.
  void home() {
    setState(() => destination = null);
    ordersController?.loadHome();
  }

  /// select: Cập nhật mục hoặc thuốc được chọn để thao tác.
  void select(_EmployeeDestination value) {
    if (destination == null && value == _EmployeeDestination.orders) {
      ordersController?.search = '';
    }
    setState(() => destination = value);
    if (value == _EmployeeDestination.orders && ordersController != null) {
      if (ordersController!.status != 'processing') {
        ordersController!.filter('processing');
      } else {
        ordersController!.load(reset: true);
      }
    }
  }

  /// openOrder: Mở trang chi tiết đơn nhân viên đang chọn.
  void openOrder(EmployeeOrderPreview order) {
    final user = widget.controller.user;
    if (widget.controller.stage != AuthStage.authenticated ||
        user?.role != AppRole.employee) {
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _EmployeeOrderRoute(
          controller: widget.controller,
          owner: user!.id,
          order: order,
          api: ordersController?.api,
          actions: ordersController,
          onAccessDenied: ordersController?.handleAccessFailure,
        ),
      ),
    );
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng nhân viên và các trang công việc.
  @override
  Widget build(BuildContext context) => ordersController == null
      ? buildShell(context)
      : ListenableBuilder(
          listenable: Listenable.merge([ordersController!, inbox!]),
          builder: (context, _) => buildShell(context),
        );

  /// buildShell: Dựng khung nội dung và điều hướng theo chức năng nhân viên đang chọn.
  Widget buildShell(BuildContext context) {
    final user = widget.controller.user;
    if (widget.controller.stage != AuthStage.authenticated ||
        user?.role != AppRole.employee) {
      return const SizedBox.shrink();
    }
    final content = switch (destination) {
      null => EmployeeHomeScreen(
        userName: user!.name,
        data: data,
        loading: ordersController?.homeLoading ?? false,
        error: ordersController?.homeError,
        onRefresh: ordersController?.loadHome,
        onOrders: () => select(_EmployeeDestination.orders),
        onMessages: () => select(_EmployeeDestination.messages),
      ),
      _EmployeeDestination.orders => EmployeeOrdersScreen(
        orders: ordersController == null
            ? data.orders
            : ordersController!.orders,
        onOrder: openOrder,
        loading: ordersController?.loading ?? false,
        error: ordersController?.error,
        total: ordersController?.total,
        hasMore: ordersController?.hasMore ?? false,
        onFilter: ordersController?.filter,
        onRefresh: ordersController == null
            ? null
            : () => ordersController!.load(reset: true),
        onMore: ordersController == null
            ? null
            : () => ordersController!.load(),
        onRetry: ordersController?.retry,
        search: ordersController?.search ?? '',
        onSearch: ordersController?.searchFor,
        actionMessage: ordersController?.actionMessage,
      ),
      _EmployeeDestination.messages =>
        inbox != null
            ? EmployeeMessagesScreen(auth: widget.controller, inbox: inbox!)
            : const _EmployeeWorkspace(
                key: ValueKey('employee-messages'),
                icon: Icons.forum_outlined,
                title: 'Hộp thư của bạn',
                preparing: false,
                description:
                    'Các cuộc trò chuyện với khách hàng sẽ xuất hiện tại đây.',
              ),
      _EmployeeDestination.createOrder => EmployeeCounterScreen(
        key: const ValueKey('employee-create-order'),
        auth: widget.controller,
        controller: counter,
        onExit: home,
      ),
      _EmployeeDestination.returns => EmployeeReturnsScreen(
        key: const ValueKey('employee-returns'),
        auth: widget.controller,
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
        // Nền các màn làm việc của nhân viên.
        backgroundColor: AppColors.resolve(
          context,
          // Nền các màn làm việc của nhân viên.
          EmployeeShellColors.background,
        ),
        appBar:
            destination == _EmployeeDestination.account ||
                destination == _EmployeeDestination.createOrder ||
                destination == _EmployeeDestination.returns
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                leading: BrandLogoButton(
                  logoKey: destination == null
                      ? const ValueKey('employee-brand-logo')
                      : null,
                ),
                title: Text(destination?.label ?? 'Lan Yến Pharmacy'),
                // Nền thanh tiêu đề nhận diện nhà thuốc.
                backgroundColor: AppColors.resolveHeader(
                  context,
                  // Nền thanh tiêu đề nhận diện nhà thuốc.
                  EmployeeShellColors.headerBackground,
                ),
                // Chữ trên thanh tiêu đề.
                foregroundColor: AppColors.resolveHeader(
                  context,
                  // Chữ trên thanh tiêu đề.
                  EmployeeShellColors.headerForeground,
                ),
              ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: content,
        ),
        bottomNavigationBar: destination == _EmployeeDestination.createOrder
            ? null
            : _EmployeeNavigation(
                selected: destination,
                data: data,
                onSelect: select,
              ),
      ),
    );
  }
}

// Đóng chi tiết và ẩn dữ liệu khách ngay khi phiên hoặc vai trò thay đổi.
/// Thành phần _EmployeeOrderRoute dùng cho khung điều hướng nhân viên và các trang công việc.
class _EmployeeOrderRoute extends StatelessWidget {
  /// Khởi tạo _EmployeeOrderRoute với các dữ liệu và phụ thuộc được truyền vào.
  const _EmployeeOrderRoute({
    required this.controller,
    required this.owner,
    required this.order,
    this.api,
    this.onAccessDenied,
    this.actions,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;
  final int owner;
  final EmployeeOrderPreview order;
  final EmployeeOrdersApi? api;
  final ValueChanged<ApiException>? onAccessDenied;
  final EmployeeOrdersController? actions;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng nhân viên và các trang công việc.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.stage == AuthStage.authenticated &&
          controller.user?.id == owner &&
          controller.user?.role == AppRole.employee) {
        return api == null
            ? EmployeeOrderDetailScreen(order: order)
            : _EmployeeLiveOrderDetail(
                api: api!,
                actions: actions,
                id: order.id!,
                onAccessDenied: onAccessDenied,
              );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
      return const SizedBox.shrink();
    },
  );
}

/// Thành phần _EmployeeLiveOrderDetail dùng cho khung điều hướng nhân viên và các trang công việc.
class _EmployeeLiveOrderDetail extends StatefulWidget {
  /// Khởi tạo _EmployeeLiveOrderDetail với các dữ liệu và phụ thuộc được truyền vào.
  const _EmployeeLiveOrderDetail({
    required this.api,
    required this.id,
    this.onAccessDenied,
    this.actions,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final EmployeeOrdersApi api;
  final String id;
  final ValueChanged<ApiException>? onAccessDenied;
  final EmployeeOrdersController? actions;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_EmployeeLiveOrderDetail> createState() =>
      _EmployeeLiveOrderDetailState();
}

/// Trạng thái và vòng đời của widget EmployeeLiveOrderDetail.
class _EmployeeLiveOrderDetailState extends State<_EmployeeLiveOrderDetail> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  EmployeeOrderPreview? order;
  String? error;
  bool loading = false;
  Future<void>? pending;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    load();
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() => pending ??= fetch().whenComplete(() => pending = null);

  /// fetch: Tải chi tiết mới nhất của đơn được chọn.
  Future<void> fetch() async {
    setState(() {
      error = null;
      loading = true;
    });
    try {
      final value = await widget.api.detail(widget.id);
      if (mounted) {
        setState(() => order = value);
        widget.actions?.acceptVerifiedRead(value);
      }
    } on ApiException catch (failure) {
      if (!mounted) return;
      if (failure.status == 401 || failure.status == 403) {
        widget.onAccessDenied?.call(failure);
      }
      setState(() {
        if (failure.status == 401 ||
            failure.status == 403 ||
            failure.status == 404) {
          order = null;
        }
        error = failure.code == 'ORDER_NOT_FOUND'
            ? 'Đơn hàng không còn khả dụng.'
            : failure.message;
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng nhân viên và các trang công việc.
  @override
  Widget build(BuildContext context) {
    if (order != null) {
      /// detail: Tải hoặc mở chi tiết đối tượng đang được chọn.
      Widget detail() => EmployeeOrderDetailScreen(
        order: order!,
        onRefresh: load,
        error: error,
        busy: loading || widget.actions?.mutatingId != null,
        blocked:
            error != null ||
            (widget.actions?.uncertain.contains(widget.id) ?? false),
        actionMessage: widget.actions?.actionOrderId == widget.id
            ? widget.actions?.actionMessage
            : null,
        onUpdate: widget.actions == null
            ? null
            : (value) async {
                await widget.actions!.updateOrder(value);
                if (mounted) await load();
              },
        onCancel: widget.actions == null
            ? null
            : (value) async {
                await widget.actions!.cancelOrder(value);
                if (mounted) await load();
              },
      );
      return widget.actions == null
          ? detail()
          : ListenableBuilder(
              listenable: widget.actions!,
              builder: (_, _) => detail(),
            );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Đơn hàng số #${widget.id}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (error == null)
              CircularProgressIndicator(
                // Vòng chờ tải chi tiết đơn.
                color: AppColors.resolve(
                  context,
                  // Vòng chờ tải chi tiết đơn.
                  EmployeeShellColors.readProgress,
                ),
              ),
            const SizedBox(height: 16),
            Text(
              error ?? 'Đang tải chi tiết đơn hàng…',
              style: TextStyle(
                // Nội dung mô tả màn tính năng.
                color: AppColors.resolve(
                  context,
                  error == null
                      // Nội dung mô tả màn tính năng.
                      ? EmployeeShellColors.workspaceDescription
                      // Lỗi tải chi tiết đơn từ máy chủ.
                      : EmployeeShellColors.readError,
                ),
              ),
            ),
            if (error != null)
              TextButton(onPressed: load, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}

/// Thành phần _EmployeeWorkspace dùng cho khung điều hướng nhân viên và các trang công việc.
class _EmployeeWorkspace extends StatelessWidget {
  /// Khởi tạo _EmployeeWorkspace với các dữ liệu và phụ thuộc được truyền vào.
  const _EmployeeWorkspace({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.preparing = false,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final String title, description;
  final bool preparing;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng nhân viên và các trang công việc.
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
                  // Nền biểu tượng chức năng.
                  color: AppColors.resolve(
                    context,
                    // Nền biểu tượng chức năng.
                    EmployeeShellColors.workspaceIconBackground,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: 40,
                  // Biểu tượng chức năng.
                  color: AppColors.resolve(
                    context,
                    // Biểu tượng chức năng.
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
                    // Tiêu đề màn tính năng đang chuẩn bị.
                    color: AppColors.resolve(
                      context,
                      // Tiêu đề màn tính năng đang chuẩn bị.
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
                  // Nội dung mô tả màn tính năng.
                  color: AppColors.resolve(
                    context,
                    // Nội dung mô tả màn tính năng.
                    EmployeeShellColors.workspaceDescription,
                  ),
                ),
              ),
              if (preparing) ...[
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    // Nền ghi chú trạng thái tính năng.
                    color: AppColors.resolve(
                      context,
                      // Nền ghi chú trạng thái tính năng.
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
                        // Biểu tượng thông báo tính năng đang chuẩn bị.
                        color: AppColors.resolve(
                          context,
                          // Biểu tượng thông báo tính năng đang chuẩn bị.
                          EmployeeShellColors.preparationIcon,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tính năng đang được chuẩn bị.',
                          style: TextStyle(
                            fontSize: 14,
                            // Nội dung thông báo tính năng đang chuẩn bị.
                            color: AppColors.resolve(
                              context,
                              // Nội dung thông báo tính năng đang chuẩn bị.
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

/// Thành phần _EmployeeNavigation dùng cho khung điều hướng nhân viên và các trang công việc.
class _EmployeeNavigation extends StatelessWidget {
  /// Khởi tạo _EmployeeNavigation với các dữ liệu và phụ thuộc được truyền vào.
  const _EmployeeNavigation({
    required this.selected,
    required this.data,
    required this.onSelect,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final _EmployeeDestination? selected;
  final EmployeeHomeData data;
  final ValueChanged<_EmployeeDestination> onSelect;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng nhân viên và các trang công việc.
  @override
  Widget build(BuildContext context) => Material(
    // Nền thanh điều hướng dưới.
    color: AppColors.resolve(context, EmployeeShellColors.navigationBackground),
    child: SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              // Viền trên thanh điều hướng dưới.
              color: AppColors.resolve(
                context,
                // Viền trên thanh điều hướng dưới.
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

/// Thành phần _EmployeeNavigationItem dùng cho khung điều hướng nhân viên và các trang công việc.
class _EmployeeNavigationItem extends StatelessWidget {
  /// Khởi tạo _EmployeeNavigationItem với các dữ liệu và phụ thuộc được truyền vào.
  const _EmployeeNavigationItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    this.count,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final _EmployeeDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng nhân viên và các trang công việc.
  @override
  Widget build(BuildContext context) {
    final create = destination == _EmployeeDestination.createOrder;
    final icon = Icon(
      selected ? destination.selectedIcon : destination.icon,
      size: 24,
      // Biểu tượng tạo đơn trên nền xanh.
      color: AppColors.resolve(
        context,
        create
            // Biểu tượng tạo đơn trên nền xanh.
            ? EmployeeShellColors.createIcon
            : selected
            // Biểu tượng mục điều hướng đang chọn.
            ? EmployeeShellColors.navigationSelectedIcon
            // Biểu tượng mục điều hướng chưa chọn.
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
                        // Nền thao tác Tạo đơn ở chính giữa.
                        ? AppColors.resolve(
                            context,
                            // Nền thao tác Tạo đơn ở chính giữa.
                            EmployeeShellColors.createBackground,
                          )
                        : selected
                        // Nền biểu tượng mục điều hướng đang chọn.
                        ? AppColors.resolve(
                            context,
                            // Nền biểu tượng mục điều hướng đang chọn.
                            EmployeeShellColors.navigationSelectedBackground,
                          )
                        : null,
                  ),
                  child: Badge(
                    isLabelVisible: count != null && count! > 0,
                    // Nền huy hiệu số đơn/tin nhắn mới.
                    backgroundColor: AppColors.resolve(
                      context,
                      // Nền huy hiệu số đơn/tin nhắn mới.
                      EmployeeShellColors.badgeBackground,
                    ),
                    // Chữ huy hiệu số đơn/tin nhắn mới.
                    textColor: AppColors.resolve(
                      context,
                      // Chữ huy hiệu số đơn/tin nhắn mới.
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
                    // Nhãn mục điều hướng đang chọn.
                    color: AppColors.resolve(
                      context,
                      selected
                          // Nhãn mục điều hướng đang chọn.
                          ? EmployeeShellColors.navigationSelectedLabel
                          // Nhãn mục điều hướng chưa chọn.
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
