import 'pharmacy_information_screen.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/constants/app_roles.dart';
import '../../core/storage/checkout_storage.dart';
import '../../core/theme/app_colors.dart';

import '../../models/checkout.dart';
import '../../models/catalog.dart';
import '../auth/auth_controller.dart';
import '../customer/customer_cart_screen.dart';
import '../customer/customer_checkout_screen.dart';
import '../customer/customer_home_controller.dart';
import '../customer/customer_messages_screen.dart';
import '../customer/customer_product_detail_screen.dart';
import '../chat/chat_screen.dart';
import '../customer/customer_order_screen.dart';
import '../customer/customer_rewards_screen.dart';
import '../customer/customer_orders_screen.dart';
import 'account_controller.dart';
import 'account_widgets.dart';
import 'address_book_screen.dart';
import 'profile_screen.dart';
import 'app_settings_screen.dart';

class AccountColors {
  AccountColors._();
  // Nền chung trang Tài khoản.
  static const background = AppColors.background;
  // Nền Appbar chứa ảnh và thông tin tài khoản.
  static const header = AppColors.appBarBackground;
  // Tên, số điện thoại và xu trên Appbar.
  static const headerText = AppColors.appBarForeground;
  // Bề mặt các nhóm tài khoản và chính sách.
  static const surface = AppColors.surface;
  // Tiêu đề mục và nội dung chính.
  static const text = AppColors.textPrimary;
  // Tên nhóm, mô tả và nút mũi tên.
  static const secondary = AppColors.textSecondary;
  // Biểu tượng và liên kết xem tất cả.
  static const primary = AppColors.primaryDark;
  // Lỗi tải xu/hồ sơ hoặc đăng xuất.
  static const error = AppColors.error;
  // Đường ngăn cách giữa các mục.
  static const divider = AppColors.border;
}

// Trang cá nhân dùng chung, không chứa quyền quản trị hoặc dữ liệu người khác.
class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.auth,
    this.onOrders,
    this.locations,
    this.onHome,
  });
  final AuthController auth;
  final ProvinceApi? locations;
  final VoidCallback? onHome;
  final ValueChanged<String>? onOrders;
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final controller = AccountController(widget.auth)..load();
  late final int owner = widget.auth.user!.id;
  CustomerHomeController? _cartHome;
  late NavigatorState navigation;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    navigation = Navigator.of(context);
  }

  CustomerHomeController get home => _cartHome ??= CustomerHomeController(
    CatalogApi(widget.auth.api.client),
    cartApi: CartApi(widget.auth.api),
    customerId: owner,
  );
  bool get active =>
      widget.auth.stage == AuthStage.authenticated &&
      widget.auth.user?.id == owner;
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(sessionChanged);
  }

  void sessionChanged() {
    if (!active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && navigation.mounted) {
          navigation.popUntil((route) => route.isFirst);
        }
      });
    }
  }

  @override
  void dispose() {
    widget.auth.removeListener(sessionChanged);
    controller.dispose();
    _cartHome?.dispose();
    super.dispose();
  }

  Future<void> push(Widget page) async {
    if (!mounted || !active || !navigation.mounted) return;
    final auth = widget.auth, userId = owner;
    await navigation.push<void>(
      MaterialPageRoute(
        builder: (_) =>
            _AccountPrivateRoute(auth: auth, owner: userId, child: page),
      ),
    );
  }

  Future<void> profile() async {
    await push(ProfileScreen(auth: widget.auth));
    if (mounted && active) await controller.load();
  }

  Future<void> buy(ReorderSelection selection) async {
    if (!active) return;
    await push(
      CustomerCheckoutScreen(
        api: CheckoutApi(widget.auth.api),
        units: const [],
        user: widget.auth.user!,
        storage: CheckoutStorage(widget.auth.checkoutStore, owner),
        reorder: selection,
        onCreated: () => home.loadCart(),
      ),
    );
    if (mounted && active) await controller.load();
  }

  void cart() {
    if (!active) return;
    home.loadCart();
    push(
      CustomerCartScreen(
        home: home,
        onContinue: () {
          if (mounted && navigation.mounted) navigation.maybePop();
        },
        onCheckout: (units) {
          if (!active) return;
          push(
            CustomerCheckoutScreen(
              api: CheckoutApi(widget.auth.api),
              units: units,
              user: widget.auth.user!,
              storage: CheckoutStorage(widget.auth.checkoutStore, owner),
              onCreated: () => home.loadCart(),
            ),
          );
        },
      ),
    );
  }

  void orders(String status) {
    if (!active) return;
    if (widget.onOrders != null) {
      widget.onOrders!(status);
      return;
    }
    final api = CheckoutApi(widget.auth.api);
    push(
      CustomerOrdersScreen(
        api: api,
        initialStatus: status,
        onOrder: (order) => push(CustomerOrderScreen(api: api, initial: order)),
        onBuy: buy,
        onCart: cart,
        onCartChanged: () => home.loadCart(),
        onConsult: consult,
      ),
    );
  }

  Future<void> consult({CatalogProduct? product}) async {
    final channel = product == null
        ? await showSupportOptions(context)
        : SupportChannel.pharmacist;
    if (!mounted || !active || channel == null) return;
    await push(
      ChatScreen(
        auth: widget.auth,
        initialAi: channel == SupportChannel.ai,
        initialText: product == null
            ? null
            : 'Tôi cần tư vấn thuốc ${product.displayName}.',
        onProductConsultation: openChatProduct,
        onCartChanged: home.loadCart,
        onBuyOffer: (id) => push(
          CustomerCheckoutScreen(
            api: CheckoutApi(widget.auth.api, offerId: id),
            units: const [],
            user: widget.auth.user!,
            storage: CheckoutStorage(widget.auth.checkoutStore, owner),
            onCreated: home.loadCart,
          ),
        ),
      ),
    );
  }

  Future<String?> openChatProduct(int id) async {
    if (!mounted || !active) return null;
    return navigation.push<String>(
      MaterialPageRoute(
        builder: (_) => _AccountPrivateRoute(
          auth: widget.auth,
          owner: owner,
          child: CustomerProductDetailScreen(
            home: home,
            productId: id,
            onCart: cart,
            onConsult: () => navigation.pop(),
            onProductConsult: (product) =>
                navigation.pop('Tôi cần tư vấn thuốc ${product.displayName}.'),
          ),
        ),
      ),
    );
  }

  Future<void> information(String title, String content) =>
      push(_AccountInformationScreen(title: title, content: content));
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListenableBuilder(
      listenable: Listenable.merge([widget.auth, controller]),
      builder: (context, _) {
        final user = widget.auth.user;
        if (!active || user == null) return const SizedBox.shrink();
        final headerHeight = math.min(
          math.max(64.0, constraints.maxHeight * .45),
          math.max(80.0, MediaQuery.textScalerOf(context).scale(16) * 4.5),
        );
        return Scaffold(
          backgroundColor: AppColors.resolve(context, AccountColors.background),
          appBar: AppBar(
            automaticallyImplyLeading: widget.onHome == null,
            backgroundColor: AppColors.resolveHeader(
              context,
              AccountColors.header,
            ),
            foregroundColor: AppColors.resolveHeader(
              context,
              AccountColors.headerText,
            ),
            toolbarHeight: headerHeight,
            titleSpacing: 16,
            title: SizedBox(
              key: const ValueKey('account-header-content'),
              height: headerHeight - 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AccountAvatar(url: user.avatar, onHeader: true, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(top: 8, bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            user.name,
                            key: const ValueKey('account-header-name'),
                            style: TextStyle(
                              color: AppColors.resolveHeader(
                                context,
                                AccountColors.headerText,
                              ),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.displayPhone,
                            key: const ValueKey('account-header-phone'),
                            style: TextStyle(
                              color: AppColors.resolveHeader(
                                context,
                                AccountColors.headerText,
                              ),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.min(112, constraints.maxWidth * .26),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        await push(
                          CustomerRewardsScreen(
                            api: RewardsApi(widget.auth.api),
                          ),
                        );
                        if (mounted && active) await controller.load();
                      },
                      child: SizedBox(
                        height: headerHeight - 16,
                        child: Semantics(
                          label: 'Xem điểm thưởng',
                          button: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AccountCoin(
                                key: ValueKey('account-header-coin'),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: SingleChildScrollView(
                                  child: Text(
                                    controller.balance == null
                                        ? '— xu'
                                        : '${controller.balance}',
                                    key: const ValueKey('account-balance'),
                                    style: TextStyle(
                                      color: AppColors.resolveHeader(
                                        context,
                                        AccountColors.headerText,
                                      ),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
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
                ],
              ),
            ),
          ),
          body: RefreshIndicator(
            onRefresh: controller.load,
            color: AppColors.resolve(context, AccountColors.primary),
            child: ListView(
              key: const ValueKey('customer-account'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                if (controller.error != null) ...[
                  Text(
                    controller.error!,
                    style: TextStyle(
                      color: AppColors.resolve(context, AccountColors.error),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.loading ? null : controller.load,
                    child: const Text('Tải lại thông tin'),
                  ),
                ],
                Row(
                  children: [
                    const Expanded(child: _AccountHeading('Đơn của tôi')),
                    Expanded(
                      child: TextButton(
                        key: const ValueKey('account-all-orders'),
                        onPressed: () => orders('all'),
                        child: const Text('Xem tất cả'),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.resolve(context, AccountColors.surface),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final entry in [
                        (
                          'processing',
                          'Đang xử lý',
                          Icons.inventory_2_outlined,
                        ),
                        (
                          'shipping',
                          'Đang giao',
                          Icons.local_shipping_outlined,
                        ),
                        ('delivered', 'Đã giao', Icons.inventory_outlined),
                        (
                          'returns',
                          'Đổi trả',
                          Icons.assignment_return_outlined,
                        ),
                      ])
                        Expanded(
                          child: InkWell(
                            key: ValueKey('account-orders-${entry.$1}'),
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => orders(entry.$1),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    entry.$3,
                                    size: 28,
                                    color: AppColors.resolve(
                                      context,
                                      AccountColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    entry.$2,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.resolve(
                                        context,
                                        AccountColors.text,
                                      ),
                                      fontSize: 12,
                                      height: 1.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const _AccountHeading('Tài khoản'),
                const SizedBox(height: 12),
                _AccountGroup(
                  children: [
                    if (user.role == AppRole.employee && widget.onHome != null)
                      _AccountMenu(
                        key: const ValueKey('account-employee-home-entry'),
                        icon: Icons.badge_outlined,
                        title: 'Trang nhân viên',
                        onTap: widget.onHome!,
                      ),
                    _AccountMenu(
                      key: const ValueKey('account-profile-entry'),
                      icon: Icons.person_outline,
                      title: 'Thông tin cá nhân',
                      onTap: profile,
                    ),
                    _AccountMenu(
                      key: const ValueKey('account-addresses-entry'),
                      icon: Icons.location_on_outlined,
                      title: 'Quản lý địa chỉ',
                      onTap: () => push(
                        AddressBookScreen(
                          api: controller.api,
                          locations: widget.locations,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const _AccountHeading('Cài đặt ứng dụng'),
                const SizedBox(height: 12),
                _AccountGroup(
                  children: [
                    _AccountMenu(
                      icon: Icons.tune_outlined,
                      title: 'Cài đặt ứng dụng',
                      onTap: () => push(const AppSettingsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const _AccountHeading('Về nhà thuốc'),
                const SizedBox(height: 12),
                _AccountGroup(
                  children: [
                    for (final document in PharmacyDocument.values)
                      _AccountMenu(
                        icon: document.icon,
                        title: document.title,
                        onTap: () =>
                            push(PharmacyInformationScreen(document: document)),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                if (widget.auth.error != null)
                  Text(
                    widget.auth.error!,
                    style: TextStyle(
                      color: AppColors.resolve(context, AccountColors.error),
                    ),
                  ),
                OutlinedButton.icon(
                  key: const ValueKey('account-logout'),
                  onPressed: widget.auth.busy ? null : widget.auth.logout,
                  icon: const Icon(Icons.logout),
                  label: Text(
                    widget.auth.busy ? 'Đang đăng xuất…' : 'Đăng xuất',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _AccountHeading extends StatelessWidget {
  const _AccountHeading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        color: AppColors.resolve(context, AccountColors.secondary),
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _AccountGroup extends StatelessWidget {
  const _AccountGroup({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.resolve(context, AccountColors.surface),
    borderRadius: BorderRadius.circular(16),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            Divider(
              height: 1,
              color: AppColors.resolve(context, AccountColors.divider),
              indent: 56,
              endIndent: 16,
            ),
        ],
      ],
    ),
  );
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    leading: Icon(
      icon,
      color: AppColors.resolve(context, AccountColors.primary),
    ),
    title: Text(
      title,
      style: TextStyle(
        color: AppColors.resolve(context, AccountColors.text),
        fontSize: 15,
        height: 1.5,
      ),
    ),
    trailing: Icon(
      Icons.chevron_right,
      color: AppColors.resolve(context, AccountColors.secondary),
    ),
    onTap: onTap,
  );
}

class _AccountInformationScreen extends StatelessWidget {
  const _AccountInformationScreen({required this.title, required this.content});
  final String title, content;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.resolve(context, AccountColors.background),
    appBar: AppBar(
      title: Text(title),
      backgroundColor: AppColors.resolveHeader(context, AccountColors.header),
      foregroundColor: AppColors.resolveHeader(
        context,
        AccountColors.headerText,
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          content,
          style: TextStyle(
            color: AppColors.resolve(context, AccountColors.secondary),
            fontSize: 16,
            height: 1.6,
          ),
        ),
      ],
    ),
  );
}

class _AccountPrivateRoute extends StatelessWidget {
  const _AccountPrivateRoute({
    required this.auth,
    required this.owner,
    required this.child,
  });
  final AuthController auth;
  final int owner;
  final Widget child;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: auth,
    builder: (context, _) {
      if (auth.stage != AuthStage.authenticated || auth.user?.id != owner) {
        return const SizedBox.shrink();
      }
      return child;
    },
  );
}
