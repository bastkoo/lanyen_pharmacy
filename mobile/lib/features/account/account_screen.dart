// account_screen.dart — Trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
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

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc; giữ nguyên các slot và chú thích màu hiện có.
class AccountColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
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
/// Thành phần AccountScreen dùng cho trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
class AccountScreen extends StatefulWidget {
  /// Khởi tạo AccountScreen với các dữ liệu và phụ thuộc được truyền vào.
  const AccountScreen({
    super.key,
    required this.auth,
    this.onOrders,
    this.locations,
    this.onHome,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final ProvinceApi? locations;
  final VoidCallback? onHome;
  final ValueChanged<String>? onOrders;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

/// Trạng thái và vòng đời của widget AccountScreen.
class _AccountScreenState extends State<AccountScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final controller = AccountController(widget.auth)..load();
  late final int owner = widget.auth.user!.id;
  CustomerHomeController? _cartHome;
  late NavigatorState navigation;
  // ==================== VÒNG ĐỜI ====================
  /// didChangeDependencies: Đồng bộ dữ liệu phụ thuộc vào ngữ cảnh hoặc cấu hình từ widget cha.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    navigation = Navigator.of(context);
  }

  /// home: Quay lại trang chủ hoặc dựng nội dung trang chủ theo lớp sử dụng.
  CustomerHomeController get home => _cartHome ??= CustomerHomeController(
    CatalogApi(widget.auth.api.client),
    cartApi: CartApi(widget.auth.api),
    customerId: owner,
  );

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      widget.auth.stage == AuthStage.authenticated &&
      widget.auth.user?.id == owner;

  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(sessionChanged);
  }

  /// sessionChanged: Đồng bộ state và dữ liệu riêng tư khi phiên người dùng thay đổi.
  void sessionChanged() {
    if (!active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && navigation.mounted) {
          navigation.popUntil((route) => route.isFirst);
        }
      });
    }
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    widget.auth.removeListener(sessionChanged);
    controller.dispose();
    _cartHome?.dispose();
    super.dispose();
  }

  /// push: Mở trang con và quản lý kết quả trả về khi quay lại.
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

  /// profile: Mở trang chỉnh sửa hồ sơ và làm mới thông tin sau khi lưu.
  Future<void> profile() async {
    await push(ProfileScreen(auth: widget.auth));
    if (mounted && active) await controller.load();
  }

  /// buy: Mở luồng xem thuốc hoặc đặt hàng theo ngữ cảnh tài khoản.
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

  /// cart: Mở giỏ thuốc hoặc dựng danh sách thuốc đã chọn theo chức năng.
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

  /// orders: Mở hoặc tải danh sách đơn hàng theo bộ lọc.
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

  /// consult: Mở kênh tư vấn phù hợp với yêu cầu hiện tại.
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

  /// openChatProduct: Mở tư vấn cùng thuốc được chọn.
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

  /// information: Mở trang thông tin hoặc chính sách nhà thuốc.
  Future<void> information(String title, String content) =>
      push(_AccountInformationScreen(title: title, content: content));
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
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
          // Nền chung trang Tài khoản.
          backgroundColor: AppColors.resolve(context, AccountColors.background),
          appBar: AppBar(
            automaticallyImplyLeading: widget.onHome == null,
            // Nền Appbar chứa ảnh và thông tin tài khoản.
            backgroundColor: AppColors.resolveHeader(
              context,
              // Nền Appbar chứa ảnh và thông tin tài khoản.
              AccountColors.header,
            ),
            // Tên, số điện thoại và xu trên Appbar.
            foregroundColor: AppColors.resolveHeader(
              context,
              // Tên, số điện thoại và xu trên Appbar.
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
                              // Tên, số điện thoại và xu trên Appbar.
                              color: AppColors.resolveHeader(
                                context,
                                // Tên, số điện thoại và xu trên Appbar.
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
                              // Tên, số điện thoại và xu trên Appbar.
                              color: AppColors.resolveHeader(
                                context,
                                // Tên, số điện thoại và xu trên Appbar.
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
                                      // Tên, số điện thoại và xu trên Appbar.
                                      color: AppColors.resolveHeader(
                                        context,
                                        // Tên, số điện thoại và xu trên Appbar.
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
            // Biểu tượng và liên kết xem tất cả.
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
                      // Lỗi tải xu/hồ sơ hoặc đăng xuất.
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
                    // Bề mặt các nhóm tài khoản và chính sách.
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
                                    // Biểu tượng và liên kết xem tất cả.
                                    color: AppColors.resolve(
                                      context,
                                      // Biểu tượng và liên kết xem tất cả.
                                      AccountColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    entry.$2,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      // Tiêu đề mục và nội dung chính.
                                      color: AppColors.resolve(
                                        context,
                                        // Tiêu đề mục và nội dung chính.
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
                      // Lỗi tải xu/hồ sơ hoặc đăng xuất.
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

/// Thành phần _AccountHeading dùng cho trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
class _AccountHeading extends StatelessWidget {
  /// Khởi tạo _AccountHeading với các dữ liệu và phụ thuộc được truyền vào.
  const _AccountHeading(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        // Tên nhóm, mô tả và nút mũi tên.
        color: AppColors.resolve(context, AccountColors.secondary),
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Thành phần _AccountGroup dùng cho trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
class _AccountGroup extends StatelessWidget {
  /// Khởi tạo _AccountGroup với các dữ liệu và phụ thuộc được truyền vào.
  const _AccountGroup({required this.children});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<Widget> children;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
  @override
  Widget build(BuildContext context) => Material(
    // Bề mặt các nhóm tài khoản và chính sách.
    color: AppColors.resolve(context, AccountColors.surface),
    borderRadius: BorderRadius.circular(16),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            Divider(
              height: 1,
              // Đường ngăn cách giữa các mục.
              color: AppColors.resolve(context, AccountColors.divider),
              indent: 56,
              endIndent: 16,
            ),
        ],
      ],
    ),
  );
}

/// Thành phần _AccountMenu dùng cho trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
class _AccountMenu extends StatelessWidget {
  /// Khởi tạo _AccountMenu với các dữ liệu và phụ thuộc được truyền vào.
  const _AccountMenu({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    leading: Icon(
      icon,
      // Biểu tượng và liên kết xem tất cả.
      color: AppColors.resolve(context, AccountColors.primary),
    ),
    title: Text(
      title,
      style: TextStyle(
        // Tiêu đề mục và nội dung chính.
        color: AppColors.resolve(context, AccountColors.text),
        fontSize: 15,
        height: 1.5,
      ),
    ),
    trailing: Icon(
      Icons.chevron_right,
      // Tên nhóm, mô tả và nút mũi tên.
      color: AppColors.resolve(context, AccountColors.secondary),
    ),
    onTap: onTap,
  );
}

/// Thành phần _AccountInformationScreen dùng cho trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
class _AccountInformationScreen extends StatelessWidget {
  /// Khởi tạo _AccountInformationScreen với các dữ liệu và phụ thuộc được truyền vào.
  const _AccountInformationScreen({required this.title, required this.content});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title, content;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
  @override
  Widget build(BuildContext context) => Scaffold(
    // Nền chung trang Tài khoản.
    backgroundColor: AppColors.resolve(context, AccountColors.background),
    appBar: AppBar(
      title: Text(title),
      // Nền Appbar chứa ảnh và thông tin tài khoản.
      backgroundColor: AppColors.resolveHeader(context, AccountColors.header),
      // Tên, số điện thoại và xu trên Appbar.
      foregroundColor: AppColors.resolveHeader(
        context,
        // Tên, số điện thoại và xu trên Appbar.
        AccountColors.headerText,
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          content,
          style: TextStyle(
            // Tên nhóm, mô tả và nút mũi tên.
            color: AppColors.resolve(context, AccountColors.secondary),
            fontSize: 16,
            height: 1.6,
          ),
        ),
      ],
    ),
  );
}

/// Thành phần _AccountPrivateRoute dùng cho trang tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
class _AccountPrivateRoute extends StatelessWidget {
  /// Khởi tạo _AccountPrivateRoute với các dữ liệu và phụ thuộc được truyền vào.
  const _AccountPrivateRoute({
    required this.auth,
    required this.owner,
    required this.child,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final int owner;
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện tài khoản dùng chung, điều hướng hồ sơ, đơn hàng và thông tin nhà thuốc.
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
