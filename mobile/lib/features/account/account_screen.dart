import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/storage/checkout_storage.dart';
import '../../core/theme/app_colors.dart';

import '../../models/checkout.dart';
import '../auth/auth_controller.dart';
import '../customer/customer_cart_screen.dart';
import '../customer/customer_checkout_screen.dart';
import '../customer/customer_home_controller.dart';
import '../customer/customer_messages_screen.dart';
import '../customer/customer_order_screen.dart';
import '../customer/customer_rewards_screen.dart';
import '../customer/customer_orders_screen.dart';
import 'account_controller.dart';
import 'account_widgets.dart';
import 'address_book_screen.dart';
import 'profile_screen.dart';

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
  const AccountScreen({super.key, required this.auth, this.onOrders});
  final AuthController auth;
  final ValueChanged<String>? onOrders;
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final controller = AccountController(widget.auth)..load();
  late final int owner = widget.auth.user!.id;
  CustomerHomeController? _cartHome;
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
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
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
    if (!active) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            _AccountPrivateRoute(auth: widget.auth, owner: owner, child: page),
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
        onContinue: () => Navigator.of(context).pop(),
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
        onConsult: () => push(const CustomerMessagesScreen()),
      ),
    );
  }

  Future<void> information(String title, String content) =>
      push(_AccountInformationScreen(title: title, content: content));
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.auth, controller]),
    builder: (context, _) {
      final user = widget.auth.user;
      if (!active || user == null) return const SizedBox.shrink();
      final headerHeight = math.min(
        MediaQuery.sizeOf(context).height * .45,
        math.max(132.0, MediaQuery.textScalerOf(context).scale(18) * 7),
      );
      return Scaffold(
        backgroundColor: AccountColors.background,
        appBar: AppBar(
          backgroundColor: AccountColors.header,
          foregroundColor: AccountColors.headerText,
          toolbarHeight: headerHeight,
          titleSpacing: 20,
          title: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AccountAvatar(url: user.avatar, onHeader: true),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          user.name,
                          style: const TextStyle(
                            color: AccountColors.headerText,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Text(
                              user.phone,
                              style: const TextStyle(
                                color: AccountColors.headerText,
                                fontSize: 14,
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () async {
                                await push(
                                  CustomerRewardsScreen(
                                    api: RewardsApi(widget.auth.api),
                                  ),
                                );
                                if (mounted && active) await controller.load();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Semantics(
                                  label: 'Xem điểm thưởng',
                                  button: true,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const AccountCoin(),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          controller.balance == null
                                              ? '— xu'
                                              : '${controller.balance}',
                                          key: const ValueKey(
                                            'account-balance',
                                          ),
                                          style: const TextStyle(
                                            color: AccountColors.headerText,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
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
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: controller.load,
          color: AccountColors.primary,
          child: ListView(
            key: const ValueKey('customer-account'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              if (controller.error != null) ...[
                Text(
                  controller.error!,
                  style: const TextStyle(color: AccountColors.error),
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
                  color: AccountColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final entry in [
                      ('processing', 'Đang xử lý', Icons.inventory_2_outlined),
                      ('shipping', 'Đang giao', Icons.local_shipping_outlined),
                      ('delivered', 'Đã giao', Icons.inventory_outlined),
                      ('returns', 'Đổi trả', Icons.assignment_return_outlined),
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
                                  color: AccountColors.primary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  entry.$2,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AccountColors.text,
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
                    onTap: () => push(AddressBookScreen(api: controller.api)),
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
                    onTap: () => information(
                      'Cài đặt ứng dụng',
                      'Cỡ chữ hệ thống và chế độ sáng/tối sẽ được bổ sung ở phiên bản sau.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const _AccountHeading('Về nhà thuốc'),
              const SizedBox(height: 12),
              _AccountGroup(
                children: [
                  for (final item in [
                    (
                      'Hướng dẫn mua hàng',
                      Icons.shopping_bag_outlined,
                      'Hướng dẫn mua hàng đang được chuẩn bị để công bố.',
                    ),
                    (
                      'Chính sách bảo mật',
                      Icons.privacy_tip_outlined,
                      'Nội dung chính sách bảo mật đang được chuẩn bị để công bố.',
                    ),
                    (
                      'Điều khoản sử dụng',
                      Icons.description_outlined,
                      'Nội dung điều khoản sử dụng đang được chuẩn bị để công bố.',
                    ),
                  ])
                    _AccountMenu(
                      icon: item.$2,
                      title: item.$1,
                      onTap: () => information(item.$1, item.$3),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              if (widget.auth.error != null)
                Text(
                  widget.auth.error!,
                  style: const TextStyle(color: AccountColors.error),
                ),
              OutlinedButton.icon(
                key: const ValueKey('account-logout'),
                onPressed: widget.auth.busy ? null : widget.auth.logout,
                icon: const Icon(Icons.logout),
                label: Text(widget.auth.busy ? 'Đang đăng xuất…' : 'Đăng xuất'),
              ),
            ],
          ),
        ),
      );
    },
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
      style: const TextStyle(
        color: AccountColors.secondary,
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
    color: AccountColors.surface,
    borderRadius: BorderRadius.circular(16),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            const Divider(
              height: 1,
              color: AccountColors.divider,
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
    leading: Icon(icon, color: AccountColors.primary),
    title: Text(
      title,
      style: const TextStyle(
        color: AccountColors.text,
        fontSize: 15,
        height: 1.5,
      ),
    ),
    trailing: const Icon(Icons.chevron_right, color: AccountColors.secondary),
    onTap: onTap,
  );
}

class _AccountInformationScreen extends StatelessWidget {
  const _AccountInformationScreen({required this.title, required this.content});
  final String title, content;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AccountColors.background,
    appBar: AppBar(
      title: Text(title),
      backgroundColor: AccountColors.header,
      foregroundColor: AccountColors.headerText,
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          content,
          style: const TextStyle(
            color: AccountColors.secondary,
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
