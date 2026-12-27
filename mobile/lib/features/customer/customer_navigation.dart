// customer_navigation.dart — Thanh điều hướng khách hàng và trạng thái mục đang chọn.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

import 'dart:async';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Thanh điều hướng khách hàng và trạng thái mục đang chọn; giữ nguyên các slot và chú thích màu hiện có.
class CustomerNavigationColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerNavigationColors._();
  // Màu nền của thanh điều hướng cố định dưới cùng.
  static const navigationBackground = AppColors.surface;

  // Màu nền của nút tư vấn tròn nhô lên giữa thanh dưới.
  static const navigationConsultBackground = AppColors.primaryDark;

  // Màu biểu tượng của mục chưa được chọn trên thanh dưới.
  static const navigationUnselectedIcon = AppColors.textSecondary;

  // Màu biểu tượng của mục đang được chọn trên thanh dưới.
  static const navigationSelectedIcon = AppColors.primaryDark;

  // Màu nhãn của mục đang được chọn trên thanh dưới.
  static const navigationSelectedLabel = AppColors.primaryDark;

  // Màu nhãn của mục chưa được chọn trên thanh dưới.
  static const navigationUnselectedLabel = AppColors.textSecondary;

  // Màu biểu tượng của nút tư vấn tròn nhô lên giữa thanh dưới.
  static const navigationConsultIcon = AppColors.surface;

  // Màu đường viền của nút tư vấn tròn nhô lên giữa thanh dưới.
  static const navigationConsultBorder = AppColors.surface;

  // Màu nền của huy hiệu số sản phẩm trên Giỏ hàng.
  static const navigationBadgeBackground = AppColors.error;

  // Màu chữ của huy hiệu số sản phẩm trên Giỏ hàng.
  static const navigationBadgeText = AppColors.surface;
  // Nền huy hiệu tin tư vấn chưa đọc.
  static const consultBadgeBackground = AppColors.error;
  // Chữ số tin tư vấn chưa đọc.
  static const consultBadgeText = AppColors.surface;

  // Hiệu ứng khi bấm của thanh điều hướng cố định dưới cùng. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationPressed = null;

  // Màu khi nhận focus bàn phím của thanh điều hướng cố định dưới cùng. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationFocus = null;

  // Màu khi trỏ chuột của thanh điều hướng cố định dưới cùng. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationHover = null;

  // Màu nhấn giữ của thanh điều hướng cố định dưới cùng. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationHighlight = null;

  // Màu khi nhận focus bàn phím của nút tư vấn tròn nhô lên giữa thanh dưới. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationConsultFocus = null;

  // Màu khi trỏ chuột của nút tư vấn tròn nhô lên giữa thanh dưới. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationConsultHover = null;

  // Màu nhấn giữ của nút tư vấn tròn nhô lên giữa thanh dưới. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationConsultHighlight = null;

  // Hiệu ứng khi bấm của nút tư vấn tròn nhô lên giữa thanh dưới. Null giữ nguyên màu Theme/SDK.
  static const Color? navigationConsultPressed = null;
}

// Thanh chuyển mục cố định dưới cùng.
/// Thành phần CustomerNavigation dùng cho thanh điều hướng khách hàng và trạng thái mục đang chọn.
class CustomerNavigation extends StatefulWidget {
  /// Khởi tạo CustomerNavigation với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerNavigation({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.cartCount,
    this.messageCount,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int selected;
  final int? cartCount;
  final int? messageCount;
  final ValueChanged<int> onSelect;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerNavigation> createState() => CustomerNavigationState();
}

// Luân phiên biểu tượng trong nút tư vấn tròn.
/// Trạng thái và vòng đời của widget CustomerNavigation.
class CustomerNavigationState extends State<CustomerNavigation> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  Timer? timer;
  int consultIcon = 0;
  static const consultIcons = [
    Icons.forum_outlined,
    Icons.support_agent,
    Icons.smart_toy_outlined,
  ];
  // ==================== VÒNG ĐỜI ====================
  /// didChangeDependencies: Đồng bộ dữ liệu phụ thuộc vào ngữ cảnh hoặc cấu hình từ widget cha.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    timer?.cancel();
    // Giữ tên nút ổn định; tôn trọng thiết lập giảm chuyển động.
    if (!MediaQuery.disableAnimationsOf(context)) {
      timer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => setState(
          () => consultIcon = (consultIcon + 1) % consultIcons.length,
        ),
      );
    }
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thanh điều hướng khách hàng và trạng thái mục đang chọn.
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Material(
            // Màu nền của thanh điều hướng cố định dưới cùng.
            color: AppColors.resolve(
              context,
              // Màu nền của thanh điều hướng cố định dưới cùng.
              CustomerNavigationColors.navigationBackground,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(
                  5,
                  (index) => Expanded(
                    child: _NavigationItem(
                      index: index,
                      selected: widget.selected,
                      cartCount: widget.cartCount,
                      onSelect: widget.onSelect,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Semantics(
          label: (widget.messageCount ?? 0) > 0
              ? 'Tư vấn, ${widget.messageCount} tin nhắn chưa đọc'
              : 'Tư vấn',
          selected: widget.selected == 2,
          button: true,
          child: Badge(
            key: const ValueKey('customer-chat-unread-badge'),
            isLabelVisible: (widget.messageCount ?? 0) > 0,
            // Nền huy hiệu tin tư vấn chưa đọc.
            backgroundColor: AppColors.resolve(
              context,
              // Nền huy hiệu tin tư vấn chưa đọc.
              CustomerNavigationColors.consultBadgeBackground,
            ),
            // Chữ số tin tư vấn chưa đọc.
            textColor: AppColors.resolve(
              context,
              // Chữ số tin tư vấn chưa đọc.
              CustomerNavigationColors.consultBadgeText,
            ),
            label: Text(
              (widget.messageCount ?? 0) > 99
                  ? '99+'
                  : '${widget.messageCount ?? 0}',
            ),
            child: Material(
              // Màu nền của nút tư vấn tròn nhô lên giữa thanh dưới.
              color: AppColors.resolve(
                context,
                // Màu nền của nút tư vấn tròn nhô lên giữa thanh dưới.
                CustomerNavigationColors.navigationConsultBackground,
              ),
              shape: CircleBorder(
                side: BorderSide(
                  // Màu đường viền của nút tư vấn tròn nhô lên giữa thanh dưới.
                  color: AppColors.resolve(
                    context,
                    // Màu đường viền của nút tư vấn tròn nhô lên giữa thanh dưới.
                    CustomerNavigationColors.navigationConsultBorder,
                  ),
                  width: 5,
                ),
              ),
              child: InkWell(
                // Màu này thể hiện lớp phủ khi người dùng nhấn mục.
                splashColor: CustomerNavigationColors.navigationConsultPressed,
                // Màu này thể hiện viền nhấn khi mục được chọn bằng bàn phím.
                focusColor: CustomerNavigationColors.navigationConsultFocus,
                // Màu này thể hiện lớp phủ khi con trỏ trỏ lên mục.
                hoverColor: CustomerNavigationColors.navigationConsultHover,
                highlightColor:
                    // Màu này thể hiện màu làm nổi mục đang tương tác.
                    CustomerNavigationColors.navigationConsultHighlight,
                key: const ValueKey('customer-tab-2'),
                customBorder: const CircleBorder(),
                onTap: () => widget.onSelect(2),
                child: Padding(
                  padding: const EdgeInsets.all(17),
                  child: ExcludeSemantics(
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: Icon(
                        consultIcons[consultIcon],
                        key: ValueKey(consultIcon),
                        // Màu biểu tượng của nút tư vấn tròn nhô lên giữa thanh dưới.
                        color: AppColors.resolve(
                          context,
                          // Màu biểu tượng của nút tư vấn tròn nhô lên giữa thanh dưới.
                          CustomerNavigationColors.navigationConsultIcon,
                        ),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

// Một mục Trang chủ/Điểm thưởng/Giỏ hàng/Tài khoản.
/// Thành phần _NavigationItem dùng cho thanh điều hướng khách hàng và trạng thái mục đang chọn.
class _NavigationItem extends StatelessWidget {
  /// Khởi tạo _NavigationItem với các dữ liệu và phụ thuộc được truyền vào.
  const _NavigationItem({
    required this.index,
    required this.selected,
    required this.cartCount,
    required this.onSelect,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int index, selected;
  final int? cartCount;
  final ValueChanged<int> onSelect;
  static const labels = [
    'Trang chủ',
    'Điểm thưởng',
    'Tư vấn',
    'Giỏ hàng',
    'Tài khoản',
  ];
  static const icons = [
    Icons.home_outlined,
    Icons.stars_outlined,
    Icons.forum_outlined,
    Icons.shopping_cart_outlined,
    Icons.person_outline,
  ];
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thanh điều hướng khách hàng và trạng thái mục đang chọn.
  @override
  Widget build(BuildContext context) {
    final color = selected == index || index == 2
        // Màu biểu tượng của mục đang được chọn trên thanh dưới.
        ? AppColors.resolve(
            context,
            // Màu biểu tượng của mục đang được chọn trên thanh dưới.
            CustomerNavigationColors.navigationSelectedIcon,
          )
        // Màu biểu tượng của mục chưa được chọn trên thanh dưới.
        : AppColors.resolve(
            context,
            // Màu biểu tượng của mục chưa được chọn trên thanh dưới.
            CustomerNavigationColors.navigationUnselectedIcon,
          );
    final labelColor = selected == index || index == 2
        // Màu nhãn của mục đang được chọn trên thanh dưới.
        ? AppColors.resolve(
            context,
            // Màu nhãn của mục đang được chọn trên thanh dưới.
            CustomerNavigationColors.navigationSelectedLabel,
          )
        // Màu nhãn của mục chưa được chọn trên thanh dưới.
        : AppColors.resolve(
            context,
            // Màu nhãn của mục chưa được chọn trên thanh dưới.
            CustomerNavigationColors.navigationUnselectedLabel,
          );
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 40,
            child: index == 2
                ? null
                : Center(
                    child: Badge(
                      // Màu nền của huy hiệu số sản phẩm trên Giỏ hàng.
                      backgroundColor: AppColors.resolve(
                        context,
                        // Màu nền của huy hiệu số sản phẩm trên Giỏ hàng.
                        CustomerNavigationColors.navigationBadgeBackground,
                      ),
                      // Màu chữ của huy hiệu số sản phẩm trên Giỏ hàng.
                      textColor: AppColors.resolve(
                        context,
                        // Màu chữ của huy hiệu số sản phẩm trên Giỏ hàng.
                        CustomerNavigationColors.navigationBadgeText,
                      ),
                      isLabelVisible: index == 3 && (cartCount ?? 0) > 0,
                      label: Text('${cartCount ?? 0}'),
                      child: Icon(icons[index], color: color),
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            labels[index],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: labelColor,
              fontWeight: selected == index ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
    if (index == 2) return ExcludeSemantics(child: content);
    return Semantics(
      selected: selected == index,
      button: true,
      label: index == 3 && cartCount != null
          ? 'Giỏ hàng, $cartCount sản phẩm'
          : labels[index],
      excludeSemantics: true,
      child: InkWell(
        // Màu này thể hiện viền nhấn khi mục được chọn bằng bàn phím.
        focusColor: CustomerNavigationColors.navigationFocus,
        // Màu này thể hiện lớp phủ khi con trỏ trỏ lên mục.
        hoverColor: CustomerNavigationColors.navigationHover,
        // Màu này thể hiện màu làm nổi mục đang tương tác.
        highlightColor: CustomerNavigationColors.navigationHighlight,
        // Màu này thể hiện lớp phủ khi người dùng nhấn mục.
        splashColor: CustomerNavigationColors.navigationPressed,
        key: ValueKey('customer-tab-$index'),
        onTap: () => onSelect(index),
        borderRadius: BorderRadius.circular(8),
        child: content,
      ),
    );
  }
}
