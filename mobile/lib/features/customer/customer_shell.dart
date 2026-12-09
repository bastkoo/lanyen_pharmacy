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

class CustomerShellColors {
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
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, required this.controller});
  final AuthController controller;
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

// Quản lý năm mục dưới cùng và state giỏ/ưu đãi dùng chung giữa danh sách và chi tiết.
class _CustomerShellState extends State<CustomerShell>
    with WidgetsBindingObserver {
  late final CustomerHomeController home;
  late final CustomerUnreadController unread;
  int tab = 0;
  int _tabBeforeCart = 0;
  int _tabBeforeRewards = 0;
  Future<void>? cartSessionUpdate;
  late NavigatorState navigation;
  ScaffoldMessengerState? messenger;
  ModalRoute<dynamic>? shellRoute;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    navigation = Navigator.of(context);
    messenger = ScaffoldMessenger.maybeOf(context);
    shellRoute = ModalRoute.of(context);
  }

  bool get authenticated =>
      widget.controller.stage == AuthStage.authenticated &&
      widget.controller.user?.role == AppRole.customer;
  int? get customerId => authenticated ? widget.controller.user!.id : null;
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

  void authChanged() {
    if (home.customerId != customerId) {
      tab = 0;
      _tabBeforeCart = 0;
      cartSessionUpdate = home.changeCustomer(customerId);
    }
  }

  Future<void> requestLogin() async {
    if (!await showLoginRequired(context) || !mounted) return;
    await openLogin();
  }

  Future<void> openLogin() async {
    await navigation.push<void>(
      MaterialPageRoute(
        builder: (_) => _LoginRoute(controller: widget.controller),
      ),
    );
  }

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) home.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(authChanged);
    home.dispose();
    unread.dispose();
    super.dispose();
  }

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
          initialText: product == null
              ? null
              : 'Tôi cần tư vấn thuốc ${product.displayName}.',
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

  Future<String?> openChatProduct(int id) async {
    if (!mounted || !authenticated) return null;
    var closed = false;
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

  void showHome() {
    selectTab(0);
    if (navigation.mounted) navigation.popUntil((route) => route.isFirst);
  }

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
        backgroundColor: AppColors.resolve(
          context,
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
class _CustomerRoute extends StatelessWidget {
  const _CustomerRoute({
    required this.controller,
    required this.userId,
    required this.child,
  });
  final AuthController controller;
  final int? userId;
  final Widget child;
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
class _LoginRoute extends StatelessWidget {
  const _LoginRoute({required this.controller});
  final AuthController controller;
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
        backgroundColor: AppColors.resolve(
          context,
          CustomerShellColors.loginBackground,
        ),
        appBar: AppBar(
          backgroundColor: AppColors.resolveHeader(
            context,
            CustomerShellColors.loginHeaderBackground,
          ),
          iconTheme: IconThemeData(
            color: AppColors.resolveHeader(
              context,
              CustomerShellColors.loginBackIcon,
            ),
          ),
          title: Text(
            'Đăng nhập',
            style: TextStyle(
              color: AppColors.resolveHeader(
                context,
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
