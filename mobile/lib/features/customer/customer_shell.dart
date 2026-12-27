// customer_shell.dart — Khung điều hướng khách hàng, đăng nhập và mở các trang con.
import 'package:flutter/material.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/storage/checkout_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/checkout.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import '../auth/login_required_dialog.dart';
import 'customer_home_controller.dart';
import 'customer_home_screen.dart';
import 'customer_navigation.dart';
import 'customer_account_screen.dart';
import 'customer_rewards_screen.dart';
import 'customer_messages_screen.dart';
import '../chat/chat_screen.dart';
import '../chat/chat_controller.dart';
import 'customer_cart_screen.dart';
import 'customer_products_screen.dart';
import 'customer_product_detail_screen.dart';
import 'customer_checkout_screen.dart';
import 'customer_order_screen.dart';
import 'customer_orders_screen.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Khung điều hướng khách hàng, đăng nhập và mở các trang con; giữ nguyên các slot và chú thích màu hiện có.
class CustomerShellColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerShellColors._();
  // Nền sau các trang và phía trên nút tư vấn nổi của khung khách hàng.
  static const background = AppColors.background;
  // Nền trang mở biểu mẫu đăng nhập từ hộp thoại thành viên.
  static const loginBackground = AppColors.background;
  // Nền thanh tiêu đề Đăng nhập.
  static const loginHeaderBackground = AppColors.appBarBackground;
  // Chữ Đăng nhập trên thanh tiêu đề.
  static const loginHeaderTitle = AppColors.appBarForeground;
  // Mũi tên quay lại trang đang xem trước khi đăng nhập.
  static const loginBackIcon = AppColors.appBarForeground;
}

// Khung khách hàng chỉ sở hữu state dùng chung và chuyển trang; không chứa UI của từng trang.
/// Thành phần CustomerShell dùng cho khung điều hướng khách hàng, đăng nhập và mở các trang con.
class CustomerShell extends StatefulWidget {
  /// Khởi tạo CustomerShell với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerShell({super.key, required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

// Quản lý năm mục dưới cùng và state giỏ/ưu đãi dùng chung giữa danh sách và chi tiết.
/// Trạng thái và vòng đời của widget CustomerShell.
class _CustomerShellState extends State<CustomerShell>
    with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final CustomerHomeController home;
  late final CustomerUnreadController unread;
  int tab = 0;
  int _tabBeforeCart = 0;
  int _tabBeforeRewards = 0;
  Future<void>? cartSessionUpdate;
  late NavigatorState navigation;
  ScaffoldMessengerState? messenger;
  ModalRoute<dynamic>? shellRoute;
  // ==================== VÒNG ĐỜI ====================
  /// didChangeDependencies: Đồng bộ dữ liệu phụ thuộc vào ngữ cảnh hoặc cấu hình từ widget cha.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    navigation = Navigator.of(context);
    messenger = ScaffoldMessenger.maybeOf(context);
    shellRoute = ModalRoute.of(context);
  }

  /// authenticated: Kiểm tra phiên hiện đã được xác thực.
  bool get authenticated =>
      widget.controller.stage == AuthStage.authenticated &&
      widget.controller.user?.role == AppRole.customer;

  /// customerId: Lấy mã khách hàng của phiên hiện tại.
  int? get customerId => authenticated ? widget.controller.user!.id : null;

  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    home = CustomerHomeController(
      CatalogApi(widget.controller.api.client),
      cartApi: CartApi(widget.controller.api),
      guestCart: widget.controller.guestCart,
      customerId: customerId,
    );
    widget.controller.addListener(authChanged);
    unread = CustomerUnreadController(widget.controller);
    home.load();
  }

  /// authChanged: Đồng bộ điều hướng và dữ liệu khi trạng thái xác thực thay đổi.
  void authChanged() {
    if (home.customerId != customerId) {
      tab = 0;
      _tabBeforeCart = 0;
      cartSessionUpdate = home.changeCustomer(customerId);
    }
  }

  /// requestLogin: Yêu cầu mở luồng đăng nhập trước thao tác cần tài khoản.
  Future<void> requestLogin() async {
    if (!await showLoginRequired(context) || !mounted) return;
    await openLogin();
  }

  /// openLogin: Mở màn hình đăng nhập và xử lý kết quả trở về.
  Future<void> openLogin() async {
    await navigation.push<void>(
      MaterialPageRoute(
        builder: (_) => _LoginRoute(controller: widget.controller),
      ),
    );
  }

  /// checkout: Chuyển tới thanh toán theo lựa chọn thuốc hiện tại.
  Future<void> checkout(List<int> units) async {
    if (!authenticated) {
      await openLogin();
      if (!mounted || !authenticated) return;
    }
    await cartSessionUpdate;
    if (!mounted || !authenticated) return;
    if (home.cartLoading || home.cartError != null || home.cart == null) {
      showCart();
      return;
    }
    await openPage(
      CustomerCheckoutScreen(
        api: CheckoutApi(widget.controller.api),
        units: units,
        user: widget.controller.user!,
        storage: CheckoutStorage(widget.controller.checkoutStore, customerId!),
        onCreated: home.loadCart,
      ),
    );
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) home.load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(authChanged);
    home.dispose();
    unread.dispose();
    super.dispose();
  }

  /// selectTab: Chuyển mục điều hướng và cập nhật trang đang xem.
  void selectTab(int value) {
    if (!mounted) return;
    if (messenger?.mounted == true) messenger!.hideCurrentSnackBar();
    if (!authenticated && (value == 1 || value == 2 || value == 4)) {
      requestLogin();
      return;
    }
    if (value == 2) {
      openMessages();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (value == 3 && tab != 3) _tabBeforeCart = tab;
      if (value == 1 && tab != 1) _tabBeforeRewards = tab;
      tab = value;
    });
    if (value == 3) home.loadCart();
  }

  /// openPage: Mở trang con trong luồng khách hàng hiện tại.
  Future<void> openPage(Widget page) {
    if (!mounted || !navigation.mounted) return Future.value();
    final user = widget.controller.user;
    if (user != null && user.role != AppRole.customer) {
      return Future.value();
    }
    final ownerId = authenticated ? user!.id : null;
    return navigation.push<void>(
      MaterialPageRoute(
        builder: (_) => _CustomerRoute(
          controller: widget.controller,
          userId: ownerId,
          child: page,
        ),
      ),
    );
  }

  bool choosingSupport = false;

  /// openMessages: Mở danh sách hoặc kênh hội thoại hỗ trợ.
  Future<void> openMessages({CatalogProduct? product}) async {
    if (!authenticated) {
      await requestLogin();
      if (!mounted || !authenticated) return;
    }
    if (choosingSupport) return;
    choosingSupport = true;
    final owner = customerId;
    final channel = product == null
        ? await showSupportOptions(context)
        : SupportChannel.pharmacist;
    if (!mounted || !authenticated || owner != customerId || channel == null) {
      choosingSupport = false;
      return;
    }
    try {
      await openPage(
        ChatScreen(
          auth: widget.controller,
          initialAi: channel == SupportChannel.ai,
          initialProduct: product,
          onCartChanged: home.loadCart,
          onProductConsultation: openChatProduct,
          onBuyOffer: (id) async {
            if (!authenticated || customerId != owner) return;
            await openPage(
              CustomerCheckoutScreen(
                api: CheckoutApi(widget.controller.api, offerId: id),
                units: const [],
                user: widget.controller.user!,
                storage: CheckoutStorage(
                  widget.controller.checkoutStore,
                  owner!,
                ),
                onCreated: home.loadCart,
              ),
            );
          },
        ),
      );
    } finally {
      choosingSupport = false;
    }
    if (mounted) await unread.load();
  }

  /// openChatProduct: Mở tư vấn cùng thuốc được chọn.
  Future<String?> openChatProduct(int id) async {
    if (!mounted || !authenticated) return null;
    var closed = false;

    /// close: Đóng tài nguyên, trang hoặc vùng nội dung do đối tượng quản lý.
    void close(String? text) {
      if (closed || !navigation.mounted) return;
      closed = true;
      navigation.pop(text);
    }

    return navigation.push<String>(
      MaterialPageRoute(
        builder: (_) => _CustomerRoute(
          controller: widget.controller,
          userId: customerId,
          child: CustomerProductDetailScreen(
            home: home,
            productId: id,
            onCart: showCart,
            onConsult: () => close(null),
            onProductConsult: (product) =>
                close('Tôi cần tư vấn thuốc ${product.displayName}.'),
          ),
        ),
      ),
    );
  }

  /// showHome: Chuyển về trang chủ khách hàng.
  void showHome() {
    selectTab(0);
    if (navigation.mounted) navigation.popUntil((route) => route.isFirst);
  }

  /// showCart: Chuyển tới giỏ thuốc khách hàng.
  void showCart() {
    // Mở giỏ trên trang hiện tại, giữ nguyên danh sách/bộ lọc/chi tiết phía dưới.
    if (!mounted || (tab == 3 && shellRoute?.isCurrent == true)) return;
    home.loadCart();
    openPage(
      CustomerCartScreen(
        home: home,
        onContinue: () => openProducts('', null),
        onCheckout: checkout,
      ),
    );
  }

  /// openDetail: Mở trang chi tiết thuốc được chọn.
  Future<void> openDetail(CatalogProduct product, {int? promotionId}) =>
      openPage(
        CustomerProductDetailScreen(
          home: home,
          productId: product.id,
          promotionId: promotionId ?? product.promotionId,
          onConsult: openMessages,
          onProductConsult: (product) => openMessages(product: product),
          onCart: showCart,
        ),
      );

  /// openProducts: Mở danh sách thuốc theo bộ lọc được yêu cầu.
  Future<void> openProducts(String query, CatalogCategory? category) =>
      openPage(
        CustomerProductsScreen(
          home: home,
          initialQuery: query,
          initialCategory: category,
          onHome: showHome,
          onCart: showCart,
          onProduct: (product) => openDetail(product),
          onConsult: openMessages,
          onProductConsult: (product) => openMessages(product: product),
        ),
      );

  /// showOrders: Mở danh sách đơn với trạng thái được chỉ định.
  void showOrders([String status = 'all']) {
    if (!authenticated) {
      requestLogin();
      return;
    }
    final api = CheckoutApi(widget.controller.api);
    openPage(
      CustomerOrdersScreen(
        api: api,
        initialStatus: status,
        onConsult: openMessages,
        onCart: showCart,
        onCartChanged: home.loadCart,
        onBuy: (ReorderSelection selection) async {
          if (!mounted || !authenticated) return;
          await openPage(
            CustomerCheckoutScreen(
              api: api,
              units: const [],
              user: widget.controller.user!,
              storage: CheckoutStorage(
                widget.controller.checkoutStore,
                customerId!,
              ),
              reorder: selection,
              onCreated: home.loadCart,
            ),
          );
        },
        onOrder: (order) =>
            openPage(CustomerOrderScreen(api: api, initial: order)),
      ),
    );
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng khách hàng, đăng nhập và mở các trang con.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([home, unread]),
    builder: (context, _) => PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          selectTab(
            tab == 3
                ? _tabBeforeCart
                : tab == 1
                ? _tabBeforeRewards
                : 0,
          );
        }
      },
      child: Scaffold(
        key: const ValueKey('shell-customer'),
        // Nền sau các trang và phía trên nút tư vấn nổi của khung khách hàng.
        backgroundColor: AppColors.resolve(
          context,
          // Nền sau các trang và phía trên nút tư vấn nổi của khung khách hàng.
          CustomerShellColors.background,
        ),
        body: SafeArea(
          bottom: false,
          child: switch (tab) {
            1 => CustomerRewardsScreen(
              api: RewardsApi(widget.controller.api),
              onBack: () => selectTab(_tabBeforeRewards),
            ),
            3 => CustomerCartScreen(
              home: home,
              onContinue: () => openProducts('', null),
              onCheckout: checkout,
              onBack: () => selectTab(_tabBeforeCart),
            ),
            4 => CustomerAccountScreen(
              controller: widget.controller,
              onOrders: showOrders,
            ),
            _ => CustomerHomeScreen(
              home: home,
              userName: authenticated ? widget.controller.user!.name : '',
              onOrders: showOrders,
              onConsult: () => selectTab(2),
              onProductConsult: (product) => openMessages(product: product),
              onProduct: (product) =>
                  openDetail(product, promotionId: home.selectedPromotion?.id),
              onBrowse: openProducts,
            ),
          },
        ),
        bottomNavigationBar:
            tab == 3 || MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : CustomerNavigation(
                selected: tab,
                messageCount: unread.count,
                onSelect: selectTab,
                cartCount: home.cartError == null
                    ? home.cart?.productCount
                    : null,
              ),
      ),
    ),
  );
}

// Bảo vệ các trang Navigator con khi phiên/role thay đổi, không để trang mua của phiên cũ nằm trên login.
/// Thành phần _CustomerRoute dùng cho khung điều hướng khách hàng, đăng nhập và mở các trang con.
class _CustomerRoute extends StatelessWidget {
  /// Khởi tạo _CustomerRoute với các dữ liệu và phụ thuộc được truyền vào.
  const _CustomerRoute({
    required this.controller,
    required this.userId,
    required this.child,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;
  final int? userId;
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng khách hàng, đăng nhập và mở các trang con.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if ((userId == null && controller.stage != AuthStage.authenticated) ||
          (controller.stage == AuthStage.authenticated &&
              controller.user?.role == AppRole.customer &&
              controller.user?.id == userId)) {
        return child;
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

// Trang đăng nhập mở từ hộp thoại; thành công đóng các route phụ để router chọn đúng vai trò.
/// Thành phần _LoginRoute dùng cho khung điều hướng khách hàng, đăng nhập và mở các trang con.
class _LoginRoute extends StatelessWidget {
  /// Khởi tạo _LoginRoute với các dữ liệu và phụ thuộc được truyền vào.
  const _LoginRoute({required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung điều hướng khách hàng, đăng nhập và mở các trang con.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.stage == AuthStage.authenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        });
        return const SizedBox.shrink();
      }
      return Scaffold(
        // Nền trang mở biểu mẫu đăng nhập từ hộp thoại thành viên.
        backgroundColor: AppColors.resolve(
          context,
          // Nền trang mở biểu mẫu đăng nhập từ hộp thoại thành viên.
          CustomerShellColors.loginBackground,
        ),
        appBar: AppBar(
          // Nền thanh tiêu đề Đăng nhập.
          backgroundColor: AppColors.resolveHeader(
            context,
            // Nền thanh tiêu đề Đăng nhập.
            CustomerShellColors.loginHeaderBackground,
          ),
          iconTheme: IconThemeData(
            // Mũi tên quay lại trang đang xem trước khi đăng nhập.
            color: AppColors.resolveHeader(
              context,
              // Mũi tên quay lại trang đang xem trước khi đăng nhập.
              CustomerShellColors.loginBackIcon,
            ),
          ),
          title: Text(
            'Đăng nhập',
            style: TextStyle(
              // Chữ Đăng nhập trên thanh tiêu đề.
              color: AppColors.resolveHeader(
                context,
                // Chữ Đăng nhập trên thanh tiêu đề.
                CustomerShellColors.loginHeaderTitle,
              ),
            ),
          ),
        ),
        body: LoginScreen(controller: controller),
      );
    },
  );
}
