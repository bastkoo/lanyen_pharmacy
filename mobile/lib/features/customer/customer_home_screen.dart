// customer_home_screen.dart — Trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

import 'dart:math' as math;

import '../../models/catalog.dart';
import 'customer_components.dart';
import 'customer_product_widgets.dart';
import 'customer_home_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn; giữ nguyên các slot và chú thích màu hiện có.
class HomeColors {
  // Viền chương trình đang diễn ra được chọn.
  static const activeProgramBorder = AppColors.primaryDark;
  // Viền chương trình sắp diễn ra được chọn.
  static const upcomingProgramBorder = AppColors.warning;
  // Viền chương trình chưa chọn.
  static const programBorder = AppColors.border;

  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  HomeColors._();
  // Vòng xanh xuất hiện khi kéo trang chủ xuống để tải lại dữ liệu.
  static const homeRefreshForeground = AppColors.primary;
  // Nền vòng tải lại; null giữ nguyên màu Theme/SDK hiện tại.
  static const Color? homeRefreshBackground = null;
  // Chữ PHARMACY ngay dưới Lan Yến trong cụm nhận diện ở chính giữa.
  static const headerSubtitle = AppColors.primaryDark;
  // Chữ ngày/giờ/phút/giây nằm dưới từng ô số đếm ngược.
  static const countdownUnit = AppColors.primaryDark;
  // Chữ tiêu đề của khung Ưu đãi từ Lan Yến.
  static const promotionTitle = AppColors.textPrimary;

  // Màu đường viền của khung Ưu đãi từ Lan Yến.
  // Màu này thể hiện thành phần giao diện này.
  static final promotionBorder = AppColors.primaryDark.withValues(alpha: .24);

  // Màu biểu tượng của khung Ưu đãi từ Lan Yến.
  static const promotionIcon = AppColors.primaryDark;

  // Màu nền của khung Ưu đãi từ Lan Yến.
  static const promotionBackground = AppColors.primaryLight;

  // Màu nền của ô số của đồng hồ đếm ngược.
  static const countdownCellBackground = AppColors.surface;

  // Màu nhãn của đồng hồ Bắt đầu sau/Kết thúc sau.
  static const countdownLabel = AppColors.primaryDark;

  // Màu chữ số của đồng hồ Bắt đầu sau/Kết thúc sau.
  static const countdownDigit = AppColors.primaryDark;

  // Màu nền của thẻ chương trình đang diễn ra chưa được chọn.
  static const activeProgramBackground = Color(0xFFD1FAE5);

  // Màu nền của thẻ chương trình đang diễn ra mà bạn đang chọn.
  static const activeProgramSelectedBackground = AppColors.primaryDark;

  // Chữ tiêu đề của thẻ chương trình đang diễn ra chưa được chọn.
  static const activeProgramTitle = AppColors.primaryDark;

  // Chữ khoảng ngày áp dụng của thẻ chương trình đang diễn ra chưa được chọn.
  static const activeProgramDates = AppColors.primaryDark;

  // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình đang diễn ra chưa được chọn.
  static const activeProgramStatus = AppColors.primaryDark;

  // Chữ tiêu đề của thẻ chương trình đang diễn ra mà bạn đang chọn.
  static const activeProgramSelectedTitle = AppColors.surface;

  // Chữ khoảng ngày áp dụng của thẻ chương trình đang diễn ra mà bạn đang chọn.
  static const activeProgramSelectedDates = AppColors.surface;

  // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình đang diễn ra mà bạn đang chọn.
  static const activeProgramSelectedStatus = AppColors.surface;

  // Màu nền của thẻ chương trình sắp diễn ra chưa được chọn.
  static const upcomingProgramBackground = AppColors.surface;

  // Màu nền của thẻ chương trình sắp diễn ra mà bạn đang chọn.
  static const upcomingProgramSelectedBackground = AppColors.warningBackground;

  // Chữ tiêu đề của thẻ chương trình sắp diễn ra chưa được chọn.
  static const upcomingProgramTitle = AppColors.warning;

  // Chữ khoảng ngày áp dụng của thẻ chương trình sắp diễn ra chưa được chọn.
  static const upcomingProgramDates = AppColors.warning;

  // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình sắp diễn ra chưa được chọn.
  static const upcomingProgramStatus = AppColors.warning;

  // Chữ tiêu đề của thẻ chương trình sắp diễn ra mà bạn đang chọn.
  static const upcomingProgramSelectedTitle = AppColors.warning;

  // Chữ khoảng ngày áp dụng của thẻ chương trình sắp diễn ra mà bạn đang chọn.
  static const upcomingProgramSelectedDates = AppColors.warning;

  // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình sắp diễn ra mà bạn đang chọn.
  static const upcomingProgramSelectedStatus = AppColors.warning;

  // Hiệu ứng khi bấm của thẻ chọn chương trình khuyến mãi. Null giữ nguyên màu Theme/SDK.
  static const Color? programPressed = null;

  // Màu khi nhận focus bàn phím của thẻ chọn chương trình khuyến mãi. Null giữ nguyên màu Theme/SDK.
  static const Color? programFocus = null;

  // Màu khi trỏ chuột của thẻ chọn chương trình khuyến mãi. Null giữ nguyên màu Theme/SDK.
  static const Color? programHover = null;

  // Màu nền của hộp hiện tên chương trình khi nhấn giữ. Null giữ nguyên màu Theme/SDK.
  static const Color? programTooltipBackground = null;

  // Màu chữ của hộp hiện tên chương trình khi nhấn giữ. Null giữ nguyên màu Theme/SDK.
  static const Color? programTooltipText = null;

  // Chữ tiêu đề của khối danh mục sản phẩm.
  static const categoryTitle = AppColors.textPrimary;

  // Màu nền của khối danh mục sản phẩm.
  static const categoryBackground = AppColors.surface;

  // Màu biểu tượng của khối danh mục sản phẩm.
  static const categoryIcon = AppColors.primaryDark;

  // Màu chữ của khối danh mục sản phẩm.
  static const categoryText = AppColors.textPrimary;

  // Chữ khi bị vô hiệu hóa của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandDisabledText = null;

  // Nền khi bị vô hiệu hóa của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandDisabledBackground = null;

  // Lớp màu khi nhấn/focus/hover của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandOverlay = null;

  // Màu bóng của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandShadow = null;

  // Sắc phủ bề mặt của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandSurfaceTint = null;

  // Chữ/biểu tượng của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandForeground = null;

  // Màu nền của nút Xem thêm/Thu gọn danh mục. Null giữ nguyên màu Theme/SDK.
  static const Color? expandBackground = null;

  // Hiệu ứng khi bấm của khối danh mục sản phẩm. Null giữ nguyên màu Theme/SDK.
  static const Color? categoryPressed = null;

  // Màu khi nhận focus bàn phím của khối danh mục sản phẩm. Null giữ nguyên màu Theme/SDK.
  static const Color? categoryFocus = null;

  // Màu khi trỏ chuột của khối danh mục sản phẩm. Null giữ nguyên màu Theme/SDK.
  static const Color? categoryHover = null;

  // Màu nhấn giữ của khối danh mục sản phẩm. Null giữ nguyên màu Theme/SDK.
  static const Color? categoryHighlight = null;

  // Màu nền của cụm logo và tên nhà thuốc ở đầu trang.
  static const headerBackground = AppColors.surface;

  // Chữ tiêu đề của cụm logo và tên nhà thuốc ở đầu trang.
  static const headerTitle = AppColors.primaryDark;

  // Màu đường viền của thanh tìm kiếm ở đầu trang.
  static const searchBorder = AppColors.textSecondary;

  // Màu nền của nút mũi tên đóng tìm kiếm.
  static const searchBackground = AppColors.background;

  // Màu hiển thị của thanh tìm kiếm ở đầu trang.
  static const searchContainer = AppColors.surface;

  // Màu đường viền của thanh tìm kiếm ở đầu trang.
  static const searchFocusBorder = AppColors.primaryDark;

  // Màu chữ của thanh tìm kiếm ở đầu trang.
  static const searchText = AppColors.textPrimary;

  // Màu nhãn của thanh tìm kiếm ở đầu trang.
  static const searchLabel = AppColors.textSecondary;

  // Màu nhãn của thanh tìm kiếm ở đầu trang.
  static const searchFocusedLabel = AppColors.primary;

  // Con trỏ nhập chữ của thanh tìm kiếm ở đầu trang.
  static const searchCursor = AppColors.primary;

  // Màu lỗi của thanh tìm kiếm ở đầu trang.
  static const searchError = AppColors.error;

  // Màu biểu tượng của thanh tìm kiếm ở đầu trang. Null giữ nguyên màu Theme/SDK.
  static const Color? searchPrefixIcon = null;

  // Chữ/biểu tượng của nút mũi tên gửi tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchActionForeground = null;

  // Chữ khi bị vô hiệu hóa của nút mũi tên gửi tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchActionDisabledText = null;

  // Nền khi bị vô hiệu hóa của nút mũi tên gửi tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchActionDisabledBackground = null;

  // Lớp màu khi nhấn/focus/hover của nút mũi tên gửi tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchActionOverlay = null;

  // Màu bóng của nút mũi tên gửi tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchActionShadow = null;

  // Sắc phủ bề mặt của nút mũi tên gửi tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchActionSurfaceTint = null;

  // Chữ/biểu tượng của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackForeground = null;

  // Màu nền của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackBackground = null;

  // Chữ khi bị vô hiệu hóa của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackDisabledText = null;

  // Nền khi bị vô hiệu hóa của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackDisabledBackground = null;

  // Lớp màu khi nhấn/focus/hover của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackOverlay = null;

  // Màu bóng của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackShadow = null;

  // Màu hiển thị của nút mũi tên đóng tìm kiếm. Null giữ nguyên màu Theme/SDK.
  static const Color? searchBackTint = null;

  // Chữ thông điệp của banner lời chào của nhà thuốc.
  static const brandMessage = AppColors.primaryDark;

  // Màu nền của banner lời chào của nhà thuốc.
  static const brandBackground = AppColors.primaryLight;
  // Nhãn dược sĩ phía trên lời chào.
  static const brandEyebrow = AppColors.primaryDark;
  // Lời nhắn ngắn bên dưới thông điệp chính.
  static const brandSupporting = AppColors.textSecondary;
  // Đường viền nhẹ của khối lời chào.
  // Màu này thể hiện thành phần giao diện này.
  static final brandBorder = AppColors.primaryDark.withValues(alpha: .12);
  // Nền tròn nâng ảnh dược sĩ khỏi khối lời chào.
  static const brandPortraitBackground = AppColors.surface;

  // Màu hiển thị của banner lời chào của nhà thuốc.
  static const brandPharmacist = AppColors.primaryDark;

  // Màu hiển thị của banner lời chào của nhà thuốc.
  static const brandCustomer = AppColors.warning;

  // Màu hiển thị của bong bóng trò chuyện trên banner.
  static const brandBubble = AppColors.surface;

  // Màu biểu tượng của bong bóng trò chuyện trên banner.
  static const brandBubbleIcon = AppColors.primaryDark;

  // Màu biểu tượng của khối bấm vào Tư vấn thuốc.
  static const consultPharmacistIcon = AppColors.warning;

  // Màu nền của khối bấm vào Tư vấn thuốc.
  static const consultBackground = AppColors.warningBackground;

  // Màu biểu tượng của khối bấm vào Tư vấn thuốc.
  static const consultChatIcon = AppColors.error;

  // Màu hiển thị của khối bấm vào Tư vấn thuốc.
  static const consultSubtitle = AppColors.textSecondary;

  // Hiệu ứng khi bấm của khối bấm vào Tư vấn thuốc. Null giữ nguyên màu Theme/SDK.
  static const Color? consultPressed = null;

  // Màu khi nhận focus bàn phím của khối bấm vào Tư vấn thuốc. Null giữ nguyên màu Theme/SDK.
  static const Color? consultFocus = null;

  // Màu khi trỏ chuột của khối bấm vào Tư vấn thuốc. Null giữ nguyên màu Theme/SDK.
  static const Color? consultHover = null;

  // Màu nhấn giữ của khối bấm vào Tư vấn thuốc. Null giữ nguyên màu Theme/SDK.
  static const Color? consultHighlight = null;

  // Chữ tiêu đề của khối bấm vào Tư vấn thuốc.
  static const consultTitle = AppColors.textPrimary;

  // Màu hiển thị của khối thông điệp nhà thuốc cuối trang.
  static const footerBody = AppColors.textSecondary;

  // Màu hiển thị của khối thông điệp nhà thuốc cuối trang.
  static const footerHeading = AppColors.primaryDark;

  // Màu biểu tượng của khối thông điệp nhà thuốc cuối trang.
  static const footerHeartIcon = AppColors.error;

  // Đường phân cách của khối thông điệp nhà thuốc cuối trang.
  static const footerDivider = AppColors.border;

  // Màu biểu tượng của khối thông điệp nhà thuốc cuối trang.
  static const footerLeafIcon = AppColors.primaryDark;

  // Chữ LAN YẾN PHARMACY nhỏ của khối thông điệp nhà thuốc cuối trang.
  static const footerEyebrow = AppColors.primaryDark;

  // Chữ câu nói cuối trang của khối thông điệp nhà thuốc cuối trang.
  static const footerTagline = AppColors.primaryDark;

  // Màu chữ của dòng Xin chào tên khách hàng.
  static const greetingText = AppColors.textPrimary;

  // Màu chữ của nút Đơn của tôi.
  static const ordersText = AppColors.primaryDark;

  // Màu biểu tượng của nút Đơn của tôi.
  static const ordersIcon = AppColors.primaryDark;

  // Chữ khi bị vô hiệu hóa của nút Đơn của tôi. Null giữ nguyên màu Theme/SDK.
  static const Color? ordersDisabledText = null;

  // Nền khi bị vô hiệu hóa của nút Đơn của tôi. Null giữ nguyên màu Theme/SDK.
  static const Color? ordersDisabledBackground = null;

  // Lớp màu khi nhấn/focus/hover của nút Đơn của tôi. Null giữ nguyên màu Theme/SDK.
  static const Color? ordersOverlay = null;

  // Màu bóng của nút Đơn của tôi. Null giữ nguyên màu Theme/SDK.
  static const Color? ordersShadow = null;

  // Sắc phủ bề mặt của nút Đơn của tôi. Null giữ nguyên màu Theme/SDK.
  static const Color? ordersSurfaceTint = null;

  // Màu nền của nút Đơn của tôi. Null giữ nguyên màu Theme/SDK.
  static const Color? ordersBackground = null;

  // Lớp màu khi nhấn/focus/hover của thẻ chọn chương trình khuyến mãi.
  /// programOverlay: Chọn lớp màu tương tác cho thẻ chương trình theo trạng thái.
  static WidgetStateProperty<Color?> programOverlay(BuildContext context) =>
      WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) return programPressed;
        if (states.contains(WidgetState.focused)) return programFocus;
        if (states.contains(WidgetState.hovered)) return programHover;
        return null;
      });

  // Màu hiển thị của hộp hiện tên chương trình khi nhấn giữ. Null giữ nguyên màu Theme/SDK.
  /// programTooltipDecoration: Tạo nền và viền tooltip chương trình theo Theme.
  static Decoration? programTooltipDecoration(BuildContext context) =>
      programTooltipBackground == null
      ? Theme.of(context).tooltipTheme.decoration
      : BoxDecoration(
          color: programTooltipBackground,
          borderRadius: BorderRadius.circular(4),
        );

  // Màu hiển thị của hộp hiện tên chương trình khi nhấn giữ. Null giữ nguyên màu Theme/SDK.
  /// programTooltipTextStyle: Tạo kiểu chữ tooltip chương trình theo Theme.
  static TextStyle? programTooltipTextStyle(BuildContext context) =>
      programTooltipText == null
      ? Theme.of(context).tooltipTheme.textStyle
      : (Theme.of(context).tooltipTheme.textStyle ??
                Theme.of(context).textTheme.bodyMedium)
            ?.copyWith(color: programTooltipText);

  // Màu hiển thị của nút mũi tên đóng tìm kiếm.
  /// searchBackStyle: Tạo kiểu nút quay lại vùng tìm kiếm từ slot màu hiện có.
  static ButtonStyle searchBackStyle(BuildContext context) => _colors(
    const ButtonStyle().merge(Theme.of(context).iconButtonTheme.style),
    foreground: searchBackForeground,
    background: searchBackBackground,
    disabledText: searchBackDisabledText,
    disabledBackground: searchBackDisabledBackground,
    overlay: searchBackOverlay,
    shadow: searchBackShadow,
    tint: searchBackTint,
  );

  // Màu hiển thị của thành phần thông báo trên màn hình.
  /// _effectiveStyle: Chọn kiểu chữ hiệu lực theo Theme và cấu hình truyền vào.
  static ButtonStyle _effectiveStyle(
    ButtonStyle defaults,
    ButtonStyle? themed,
  ) => themed?.merge(defaults) ?? defaults;

  // Màu hiển thị của thành phần thông báo trên màn hình. Null giữ nguyên màu Theme/SDK.
  /// _colors: Tạo bộ màu trạng thái cho điều khiển từ các slot hiện có.
  static ButtonStyle _colors(
    ButtonStyle base, {
    Color? foreground,
    Color? background,
    Color? disabledText,
    Color? disabledBackground,
    Color? overlay,
    Color? shadow,
    Color? tint,
  }) => base.copyWith(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? disabledText ?? base.foregroundColor?.resolve(states)
          : foreground ?? base.foregroundColor?.resolve(states),
    ),
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? disabledBackground ?? base.backgroundColor?.resolve(states)
          : background ?? base.backgroundColor?.resolve(states),
    ),
    overlayColor: overlay == null
        ? base.overlayColor
        : WidgetStatePropertyAll(overlay),
    shadowColor: shadow == null
        ? base.shadowColor
        : WidgetStatePropertyAll(shadow),
    surfaceTintColor: tint == null
        ? base.surfaceTintColor
        : WidgetStatePropertyAll(tint),
  );

  // Màu hiển thị của nút Đơn của tôi.
  /// ordersStyle: Tạo kiểu nút mở đơn hàng từ slot màu hiện có.
  static ButtonStyle ordersStyle(BuildContext context) => _colors(
    _effectiveStyle(
      const TextButton(
        onPressed: null,
        child: SizedBox(),
      ).defaultStyleOf(context),
      Theme.of(context).textButtonTheme.style,
    ),
    // Màu này thể hiện thành phần giao diện này.
    foreground: AppColors.resolve(context, ordersText),
    background: ordersBackground,
    disabledText: ordersDisabledText,
    disabledBackground: ordersDisabledBackground,
    overlay: ordersOverlay,
    shadow: ordersShadow,
    tint: ordersSurfaceTint,
  );

  // Màu hiển thị của nút Xem thêm/Thu gọn danh mục.
  /// expandStyle: Tạo kiểu nút mở rộng danh mục từ slot màu hiện có.
  static ButtonStyle expandStyle(BuildContext context) => _colors(
    _effectiveStyle(
      const TextButton(
        onPressed: null,
        child: SizedBox(),
      ).defaultStyleOf(context),
      Theme.of(context).textButtonTheme.style,
    ),
    foreground: expandForeground,
    background: expandBackground,
    disabledText: expandDisabledText,
    disabledBackground: expandDisabledBackground,
    overlay: expandOverlay,
    shadow: expandShadow,
    tint: expandSurfaceTint,
  );

  // Màu hiển thị của nút mũi tên gửi tìm kiếm.
  /// searchActionStyle: Tạo kiểu thao tác tìm kiếm từ slot màu hiện có.
  static ButtonStyle searchActionStyle(BuildContext context) => _colors(
    const ButtonStyle().merge(Theme.of(context).iconButtonTheme.style),
    foreground: searchActionForeground,
    background: null,
    disabledText: searchActionDisabledText,
    disabledBackground: searchActionDisabledBackground,
    overlay: searchActionOverlay,
    shadow: searchActionShadow,
    tint: searchActionSurfaceTint,
  );
}

// Trang chủ chỉ gồm nhận diện, lời chào, ưu đãi, danh mục và thông điệp thương hiệu.
/// Thành phần CustomerHomeScreen dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class CustomerHomeScreen extends StatefulWidget {
  /// Khởi tạo CustomerHomeScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerHomeScreen({
    super.key,
    required this.home,
    required this.userName,
    required this.onOrders,
    required this.onConsult,
    this.onProductConsult,
    required this.onProduct,
    required this.onBrowse,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final String userName;
  final VoidCallback onOrders, onConsult;
  final ValueChanged<CatalogProduct>? onProductConsult;
  final ValueChanged<CatalogProduct> onProduct;
  final void Function(String query, CatalogCategory? category) onBrowse;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

// Theo dõi cuộn để chuyển nhận diện lớn thành logo nhỏ cạnh ô tìm kiếm.
/// Trạng thái và vòng đời của widget CustomerHomeScreen.
class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final search = TextEditingController();
  final scroll = ScrollController();
  bool collapsed = false;
  double headerHeight = 68;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    scroll.addListener(_scrolled);
  }

  /// _scrolled: Theo dõi vị trí cuộn để cập nhật trạng thái đầu trang.
  void _scrolled() {
    final next = scroll.hasClients && scroll.offset >= headerHeight - 1;
    if (next != collapsed && mounted) setState(() => collapsed = next);
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    scroll.removeListener(_scrolled);
    scroll.dispose();
    search.dispose();
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) {
    headerHeight =
        68 * math.max(1, MediaQuery.textScalerOf(context).scale(16) / 16);
    return ListenableBuilder(
      listenable: widget.home,
      builder: (context, _) => NestedScrollView(
        controller: scroll,
        headerSliverBuilder: (context, innerScrolled) => [
          SliverToBoxAdapter(
            child: SizedBox(height: headerHeight, child: const _BrandHeader()),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchHeaderDelegate(
              height:
                  84 +
                  math.max(0, MediaQuery.textScalerOf(context).scale(16) - 16) *
                      1.5,
              child: _SearchBar(
                search: search,
                collapsed: collapsed,
                browsing: false,
                onBack: () {},
                onSearch: (value) {
                  FocusScope.of(context).unfocus();
                  widget.onBrowse(value.trim(), null);
                },
              ),
            ),
          ),
        ],
        body: RefreshIndicator(
          onRefresh: widget.home.load,
          // Vòng xanh xuất hiện khi kéo trang chủ xuống để tải lại dữ liệu.
          color: AppColors.resolve(context, HomeColors.homeRefreshForeground),
          // Màu này thể hiện nền.
          backgroundColor: HomeColors.homeRefreshBackground,
          child: ListView(
            key: const ValueKey('customer-home-content'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Greeting(
                        name: widget.userName,
                        onOrders: widget.onOrders,
                      ),
                      const SizedBox(height: 12),
                      const _BrandBanner(),
                      const SizedBox(height: 10),
                      _ConsultBanner(onTap: widget.onConsult),
                      const SizedBox(height: 18),
                      _PromotionsSection(
                        home: widget.home,
                        onProduct: widget.onProduct,
                        onConsult: widget.onConsult,
                        onProductConsult: widget.onProductConsult,
                      ),
                      const SizedBox(height: 24),
                      _CategoriesSection(
                        home: widget.home,
                        onCategory: (category) => widget.onBrowse('', category),
                      ),
                      const SizedBox(height: 28),
                      const _BrandQuestions(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Logo và tên nhà thuốc ở đầu trang.
// Nhận diện căn giữa: logo cạnh hai dòng Lan Yến và PHARMACY có cùng chiều ngang.
/// Phần nhận diện nhà thuốc ở đầu màn hình.
class _BrandHeader extends StatelessWidget {
  /// Khởi tạo _BrandHeader với các dữ liệu và phụ thuộc được truyền vào.
  const _BrandHeader();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Phần nhận diện nhà thuốc ở đầu màn hình.
  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge!.copyWith(
      fontSize: 22,
      // Chữ tiêu đề của cụm logo và tên nhà thuốc ở đầu trang.
      color: AppColors.resolve(context, HomeColors.headerTitle),
      fontWeight: FontWeight.w600,
    );
    final measure = TextPainter(
      text: TextSpan(text: 'Lan Yến', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return ColoredBox(
      // Màu nền của cụm logo và tên nhà thuốc ở đầu trang.
      color: AppColors.resolve(context, HomeColors.headerBackground),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo.png',
                key: const ValueKey('home-brand-logo'),
                width: 44,
                height: 44,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: measure.width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Lan Yến', style: style),
                    FittedBox(
                      fit: BoxFit.fitWidth,
                      child: Text(
                        'PHARMACY',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 2.4,
                          fontWeight: FontWeight.w600,
                          // Chữ PHARMACY ngay dưới Lan Yến trong cụm nhận diện ở chính giữa.
                          color: AppColors.resolve(
                            context,
                            // Chữ PHARMACY ngay dưới Lan Yến trong cụm nhận diện ở chính giữa.
                            HomeColors.headerSubtitle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lớp _SearchHeaderDelegate phục vụ trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _SearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  /// Khởi tạo _SearchHeaderDelegate với các dữ liệu và phụ thuộc được truyền vào.
  _SearchHeaderDelegate({required this.height, required this.child});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final double height;
  final Widget child;

  /// minExtent: Lấy chiều cao tối thiểu của header cuộn.
  @override
  double get minExtent => height;

  /// maxExtent: Lấy chiều cao tối đa của header cuộn.
  @override
  double get maxExtent => height;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  /// shouldRebuild: Kiểm tra header cần dựng lại khi cấu hình của delegate thay đổi.
  @override
  bool shouldRebuild(_SearchHeaderDelegate oldDelegate) =>
      oldDelegate.height != height || oldDelegate.child != child;
}

// Thanh nhập từ khóa và nút tìm thuốc.
/// Thành phần _SearchBar dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _SearchBar extends StatelessWidget {
  /// Khởi tạo _SearchBar với các dữ liệu và phụ thuộc được truyền vào.
  const _SearchBar({
    required this.search,
    this.collapsed = false,
    required this.browsing,
    required this.onBack,
    required this.onSearch,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final TextEditingController search;
  final bool collapsed;
  final bool browsing;
  final VoidCallback onBack;
  final ValueChanged<String> onSearch;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => Material(
    // Màu hiển thị của thanh tìm kiếm ở đầu trang.
    color: AppColors.resolve(context, HomeColors.searchContainer),
    shape: Theme.of(context).appBarTheme.shape,
    clipBehavior: Clip.antiAlias,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 792),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (collapsed) ...[
                Image.asset(
                  'assets/images/logo.png',
                  key: const ValueKey('home-search-logo'),
                  width: 32,
                  height: 32,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: TextField(
                  key: const ValueKey('home-search'),
                  style: TextStyle(
                    // Màu chữ của thanh tìm kiếm ở đầu trang.
                    color: AppColors.resolve(context, HomeColors.searchText),
                  ),
                  // Con trỏ nhập chữ của thanh tìm kiếm ở đầu trang.
                  cursorColor: AppColors.resolve(
                    context,
                    // Con trỏ nhập chữ của thanh tìm kiếm ở đầu trang.
                    HomeColors.searchCursor,
                  ),
                  controller: search,
                  textInputAction: TextInputAction.search,
                  maxLength: 255,
                  onSubmitted: onSearch,
                  decoration: InputDecoration(
                    labelText: 'Tìm thông tin thuốc',
                    // Màu này thể hiện biểu tượng.
                    prefixIconColor: HomeColors.searchPrefixIcon,
                    labelStyle: WidgetStateTextStyle.resolveWith(
                      (states) => TextStyle(
                        color: states.contains(WidgetState.error)
                            // Màu lỗi của thanh tìm kiếm ở đầu trang.
                            ? AppColors.resolve(context, HomeColors.searchError)
                            : states.contains(WidgetState.focused)
                            // Màu nhãn của thanh tìm kiếm ở đầu trang.
                            ? AppColors.resolve(
                                context,
                                // Màu nhãn của thanh tìm kiếm ở đầu trang.
                                HomeColors.searchFocusedLabel,
                              )
                            // Màu nhãn của thanh tìm kiếm ở đầu trang.
                            : AppColors.resolve(
                                context,
                                // Màu nhãn của thanh tìm kiếm ở đầu trang.
                                HomeColors.searchLabel,
                              ),
                      ),
                    ),
                    counterText: '',
                    filled: true,
                    // Màu nền của nút mũi tên đóng tìm kiếm.
                    fillColor: AppColors.resolve(
                      context,
                      // Màu nền của nút mũi tên đóng tìm kiếm.
                      HomeColors.searchBackground,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(100),
                      borderSide: BorderSide(
                        // Màu đường viền của thanh tìm kiếm ở đầu trang.
                        color: AppColors.resolve(
                          context,
                          // Màu đường viền của thanh tìm kiếm ở đầu trang.
                          HomeColors.searchBorder,
                        ),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(100),
                      borderSide: BorderSide(
                        // Màu đường viền của thanh tìm kiếm ở đầu trang.
                        color: AppColors.resolve(
                          context,
                          // Màu đường viền của thanh tìm kiếm ở đầu trang.
                          HomeColors.searchFocusBorder,
                        ),
                        width: 2,
                      ),
                    ),
                    prefixIcon: browsing
                        ? IconButton(
                            // Màu này thể hiện màu chữ và nền của nút thao tác.
                            style: HomeColors.searchBackStyle(context),
                            onPressed: onBack,
                            tooltip: 'Đóng tìm kiếm',
                            icon: const Icon(Icons.arrow_back),
                          )
                        : const Icon(Icons.search),
                    suffixIcon: IconButton(
                      // Màu này thể hiện màu chữ và nền của nút thao tác.
                      style: HomeColors.searchActionStyle(context),
                      tooltip: 'Tìm kiếm',
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => onSearch(search.text),
                    ),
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

// Lời chào theo tên và nút Đơn của tôi.
/// Thành phần _Greeting dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _Greeting extends StatelessWidget {
  /// Khởi tạo _Greeting với các dữ liệu và phụ thuộc được truyền vào.
  const _Greeting({required this.name, required this.onOrders});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String name;
  final VoidCallback onOrders;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final greeting = Text(
        name.isEmpty
            ? 'Chào mừng bạn đến với Lan Yến Pharmacy'
            : 'Xin chào, $name',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          // Màu chữ của dòng Xin chào tên khách hàng.
          color: AppColors.resolve(context, HomeColors.greetingText),
        ),
      );
      final orders = TextButton.icon(
        // Màu này thể hiện màu chữ và nền của nút thao tác.
        style: HomeColors.ordersStyle(context),
        onPressed: onOrders,
        icon: Icon(
          Icons.receipt_long_outlined,
          size: 20,
          // Màu biểu tượng của nút Đơn của tôi.
          color: AppColors.resolve(context, HomeColors.ordersIcon),
        ),
        label: const Text('Đơn của tôi'),
      );
      if (constraints.maxWidth < 320 ||
          MediaQuery.textScalerOf(context).scale(16) > 20) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [greeting, orders],
        );
      }
      return Row(
        children: [
          Expanded(child: greeting),
          const SizedBox(width: 8),
          orders,
        ],
      );
    },
  );
}

// Lời nhắn thương hiệu ngắn ở trang chủ.
/// Thành phần _BrandBanner dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _BrandBanner extends StatelessWidget {
  /// Khởi tạo _BrandBanner với các dữ liệu và phụ thuộc được truyền vào.
  const _BrandBanner();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      // Màu nền của banner lời chào của nhà thuốc.
      color: AppColors.resolve(context, HomeColors.brandBackground),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        // Màu này thể hiện thành phần giao diện này.
        color: AppColors.resolve(context, HomeColors.brandBorder),
      ),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(16) > 21;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DƯỢC SĨ LAN YẾN',
              style: TextStyle(
                // Nhãn dược sĩ phía trên lời chào.
                color: AppColors.resolve(context, HomeColors.brandEyebrow),
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Chút quan tâm.\nThêm an tâm.',
              style: TextStyle(
                // Chữ thông điệp của banner lời chào của nhà thuốc.
                color: AppColors.resolve(context, HomeColors.brandMessage),
                fontSize: stacked ? 23 : 21,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
        final supporting = Text(
          'Chăm sóc bắt đầu\ntừ sự lắng nghe.',
          style: TextStyle(
            // Lời nhắn ngắn bên dưới thông điệp chính.
            color: AppColors.resolve(context, HomeColors.brandSupporting),
            fontSize: 13,
            height: 1.6,
          ),
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: supporting),
                  const SizedBox(width: 12),
                  const _PharmacistIllustration(size: 104),
                ],
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 12), supporting],
              ),
            ),
            const SizedBox(width: 8),
            const _PharmacistIllustration(size: 116),
          ],
        );
      },
    ),
  );
}

// Ảnh dược sĩ do nhà thuốc cung cấp, giữ nguyên tỷ lệ.
/// Thành phần _PharmacistIllustration dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _PharmacistIllustration extends StatelessWidget {
  /// Khởi tạo _PharmacistIllustration với các dữ liệu và phụ thuộc được truyền vào.
  const _PharmacistIllustration({required this.size});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final double size;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size + 16,
    child: Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            // Nền tròn nâng ảnh dược sĩ khỏi khối lời chào.
            color: AppColors.resolve(
              context,
              // Nền tròn nâng ảnh dược sĩ khỏi khối lời chào.
              HomeColors.brandPortraitBackground,
            ),
            shape: BoxShape.circle,
          ),
        ),
        Image.asset(
          'assets/images/hinhanh_duocsi.png',
          width: size,
          height: size + 16,
          fit: BoxFit.contain,
          semanticLabel: 'Dược sĩ Lan Yến',
        ),
      ],
    ),
  );
}

/// Thành phần _ConsultBanner dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _ConsultBanner extends StatelessWidget {
  /// Khởi tạo _ConsultBanner với các dữ liệu và phụ thuộc được truyền vào.
  const _ConsultBanner({required this.onTap});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => Material(
    // Màu nền của khối bấm vào Tư vấn thuốc.
    color: AppColors.resolve(context, HomeColors.consultBackground),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      // Màu này thể hiện viền nhấn khi mục được chọn bằng bàn phím.
      focusColor: HomeColors.consultFocus,
      // Màu này thể hiện lớp phủ khi con trỏ trỏ lên mục.
      hoverColor: HomeColors.consultHover,
      // Màu này thể hiện màu làm nổi mục đang tương tác.
      highlightColor: HomeColors.consultHighlight,
      // Màu này thể hiện lớp phủ khi người dùng nhấn mục.
      splashColor: HomeColors.consultPressed,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.support_agent,
              // Màu biểu tượng của khối bấm vào Tư vấn thuốc.
              color: AppColors.resolve(
                context,
                // Màu biểu tượng của khối bấm vào Tư vấn thuốc.
                HomeColors.consultPharmacistIcon,
              ),
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tư vấn thuốc',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      // Chữ tiêu đề của khối bấm vào Tư vấn thuốc.
                      color: AppColors.resolve(
                        context,
                        // Chữ tiêu đề của khối bấm vào Tư vấn thuốc.
                        HomeColors.consultTitle,
                      ),
                    ),
                  ),
                  Text(
                    'Dược sĩ đồng hành cùng bạn',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      // Màu hiển thị của khối bấm vào Tư vấn thuốc.
                      color: AppColors.resolve(
                        context,
                        // Màu hiển thị của khối bấm vào Tư vấn thuốc.
                        HomeColors.consultSubtitle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.forum_outlined,
              // Màu biểu tượng của khối bấm vào Tư vấn thuốc.
              color: AppColors.resolve(context, HomeColors.consultChatIcon),
              size: 24,
            ),
          ],
        ),
      ),
    ),
  );
}

// Khung ưu đãi tách khỏi nền, chương trình và thời gian cuộn ngang cùng nhau.

// Khung ưu đãi: chương trình, đồng hồ và các thẻ sản phẩm.
/// Thành phần _PromotionsSection dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _PromotionsSection extends StatelessWidget {
  /// Khởi tạo _PromotionsSection với các dữ liệu và phụ thuộc được truyền vào.
  const _PromotionsSection({
    required this.home,
    required this.onProduct,
    required this.onConsult,
    this.onProductConsult,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final ValueChanged<CatalogProduct> onProduct;
  final VoidCallback onConsult;
  final ValueChanged<CatalogProduct>? onProductConsult;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      // Màu nền của khung Ưu đãi từ Lan Yến.
      color: AppColors.resolve(context, HomeColors.promotionBackground),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        // Màu này thể hiện thành phần giao diện này.
        color: AppColors.resolve(context, HomeColors.promotionBorder),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 12),
          child: Row(
            children: [
              Icon(
                Icons.local_offer_rounded,
                // Màu biểu tượng của khung Ưu đãi từ Lan Yến.
                color: AppColors.resolve(context, HomeColors.promotionIcon),
                size: 24,
              ),
              SizedBox(width: 8),
              Expanded(
                child: CustomerHeading(
                  'Ưu đãi từ Lan Yến',
                  // Chữ tiêu đề của khung Ưu đãi từ Lan Yến.
                  color: AppColors.resolve(context, HomeColors.promotionTitle),
                ),
              ),
            ],
          ),
        ),
        if (home.promotionsError != null)
          CustomerStatus(
            message: home.promotionsError!,
            onRetry: home.loadPromotions,
          )
        else if (home.promotionsLoading && home.promotions.isEmpty)
          const CustomerStatus(loading: true)
        else if (home.promotions.isEmpty)
          const CustomerStatus(
            message:
                'Chưa có chương trình khuyến mãi đang diễn ra hoặc sắp tới.',
          )
        else ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: home.promotions
                    .map(
                      (program) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _PromotionTab(
                          program: program,
                          selected: home.selectedPromotion?.id == program.id,
                          onTap: () => home.selectPromotion(program),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          if (home.selectedPromotion case final program?)
            _PromotionClock(home: home, program: program),
          if (home.offersLoading)
            const CustomerStatus(loading: true)
          else if (home.offersError != null)
            CustomerStatus(
              message: home.offersError!,
              onRetry: () => home.selectPromotion(home.selectedPromotion!),
            )
          else if (home.offers.isEmpty)
            const CustomerStatus(
              message: 'Chưa có sản phẩm được công bố trong chương trình này.',
            )
          else
            _ProductRail(
              home: home,
              products: home.offers,
              onProduct: onProduct,
              onConsult: onConsult,
              onProductConsult: onProductConsult,
            ),
          if (!home.offersLoading &&
              home.offersError == null &&
              home.offerPages > 1)
            CustomerPagination(
              page: home.offerPage,
              pages: home.offerPages,
              onPage: (page) =>
                  home.selectPromotion(home.selectedPromotion!, page: page),
            ),
        ],
      ],
    ),
  );
}

// Số ngày, giờ, phút, giây tới mốc bắt đầu/kết thúc.
// Đồng hồ bốn ô; đơn vị nhỏ nằm dưới mỗi số, không công bố mỗi tick cho screen reader.
/// Đồng hồ đếm ngược thời gian chương trình.
class _PromotionClock extends StatelessWidget {
  /// Khởi tạo _PromotionClock với các dữ liệu và phụ thuộc được truyền vào.
  const _PromotionClock({required this.home, required this.program});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final CatalogPromotion program;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Đồng hồ đếm ngược thời gian chương trình.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime>(
    valueListenable: home.clock,
    builder: (context, now, _) {
      final state = program.stateAt(now);
      final seconds = (program.remainingAt(now).inMilliseconds / 1000).ceil();
      final parts = [
        seconds ~/ 86400,
        seconds % 86400 ~/ 3600,
        seconds % 3600 ~/ 60,
        seconds % 60,
      ];
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              state == 'UPCOMING'
                  ? 'Bắt đầu sau'
                  : state == 'ACTIVE'
                  ? 'Kết thúc sau'
                  : 'Đã kết thúc',
              style: TextStyle(
                // Màu nhãn của đồng hồ Bắt đầu sau/Kết thúc sau.
                color: AppColors.resolve(context, HomeColors.countdownLabel),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            if (state != 'ENDED')
              Semantics(
                label:
                    '${parts[0]} ngày ${parts[1]} giờ ${parts[2]} phút ${parts[3]} giây',
                excludeSemantics: true,
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: List.generate(
                    4,
                    (index) => Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          // Màu nền của ô số của đồng hồ đếm ngược.
                          color: AppColors.resolve(
                            context,
                            // Màu nền của ô số của đồng hồ đếm ngược.
                            HomeColors.countdownCellBackground,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              parts[index].toString().padLeft(2, '0'),
                              style: TextStyle(
                                // Màu chữ số của đồng hồ Bắt đầu sau/Kết thúc sau.
                                color: AppColors.resolve(
                                  context,
                                  // Màu chữ số của đồng hồ Bắt đầu sau/Kết thúc sau.
                                  HomeColors.countdownDigit,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              const ['ngày', 'giờ', 'phút', 'giây'][index],
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.2,
                                // Chữ ngày/giờ/phút/giây nằm dưới từng ô số đếm ngược.
                                color: AppColors.resolve(
                                  context,
                                  // Chữ ngày/giờ/phút/giây nằm dưới từng ô số đếm ngược.
                                  HomeColors.countdownUnit,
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
          ],
        ),
      );
    },
  );
}

// Dãy thẻ sản phẩm ưu đãi cuộn ngang.
/// Dải thẻ thuốc có thể cuộn ngang.
class _ProductRail extends StatelessWidget {
  /// Khởi tạo _ProductRail với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductRail({
    required this.home,
    required this.products,
    required this.onProduct,
    required this.onConsult,
    this.onProductConsult,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final List<CatalogProduct> products;
  final ValueChanged<CatalogProduct> onProduct;
  final VoidCallback onConsult;
  final ValueChanged<CatalogProduct>? onProductConsult;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dải thẻ thuốc có thể cuộn ngang.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final width = scale > 1.4
          ? math.min(280.0, constraints.maxWidth)
          : math.min(204.0, math.max(156.0, (constraints.maxWidth - 10) / 2));
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: products
                .map(
                  (product) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: width,
                      child: CustomerProductCard(
                        home: home,
                        product: product,
                        onTap: () => onProduct(product),
                        onConsult: () {
                          if (onProductConsult != null) {
                            onProductConsult!(product);
                          } else {
                            onConsult();
                          }
                        },
                        compact: true,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      );
    },
  );
}

// Sáu danh mục đầu và nút mở rộng toàn bộ.
/// Nhóm danh mục trên trang chủ.
class _CategoriesSection extends StatelessWidget {
  /// Khởi tạo _CategoriesSection với các dữ liệu và phụ thuộc được truyền vào.
  const _CategoriesSection({required this.home, required this.onCategory});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final ValueChanged<CatalogCategory> onCategory;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Nhóm danh mục trên trang chủ.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CustomerHeading(
        'Danh mục sản phẩm',
        // Chữ tiêu đề của khối danh mục sản phẩm.
        color: AppColors.resolve(context, HomeColors.categoryTitle),
      ),
      const SizedBox(height: 12),
      if (home.categoriesLoading)
        const CustomerStatus(loading: true)
      else if (home.categoriesError != null)
        CustomerStatus(
          message: home.categoriesError!,
          onRetry: home.loadCategories,
        )
      else if (home.categories.isEmpty)
        const CustomerStatus(message: 'Chưa có danh mục được công bố.')
      else
        LayoutBuilder(
          builder: (context, constraints) {
            // Android có thể layout route tạm ẩn với chiều rộng 0 khi mở bàn phím.
            // Không trừ khoảng cách cột khi không còn diện tích để dựng danh mục.
            if (constraints.maxWidth <= 0) return const SizedBox.shrink();
            final columns = constraints.maxWidth > 560
                ? 3
                : constraints.maxWidth < 160 ||
                      MediaQuery.textScalerOf(context).scale(16) > 24
                ? 1
                : 2;
            final items =
                (home.expandedCategories
                        ? home.categories
                        : home.categories.take(6))
                    .toList();
            final rows = <Widget>[];
            for (var start = 0; start < items.length; start += columns) {
              final rowItems = items.sublist(
                start,
                math.min(start + columns, items.length),
              );
              if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
              rows.add(
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < columns; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: i < rowItems.length
                              ? _CategoryTile(
                                  category: rowItems[i],
                                  onTap: () => onCategory(rowItems[i]),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }
            return Column(children: rows);
          },
        ),
      if (home.categories.length > 6 &&
          !home.categoriesLoading &&
          home.categoriesError == null)
        TextButton(
          // Màu này thể hiện màu chữ và nền của nút thao tác.
          style: HomeColors.expandStyle(context),
          key: const ValueKey('expand-categories'),
          onPressed: home.toggleCategories,
          child: Text(
            home.expandedCategories
                ? 'Thu gọn danh mục'
                : 'Xem thêm ${home.categories.length - 6} danh mục',
          ),
        ),
    ],
  );
}

// Một ô tên và biểu tượng danh mục.
/// Một mục danh mục với biểu tượng và tên.
class _CategoryTile extends StatelessWidget {
  /// Khởi tạo _CategoryTile với các dữ liệu và phụ thuộc được truyền vào.
  const _CategoryTile({required this.category, required this.onTap});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogCategory category;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Một mục danh mục với biểu tượng và tên.
  @override
  Widget build(BuildContext context) => Material(
    // Màu nền của khối danh mục sản phẩm.
    color: AppColors.resolve(context, HomeColors.categoryBackground),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      // Màu này thể hiện viền nhấn khi mục được chọn bằng bàn phím.
      focusColor: HomeColors.categoryFocus,
      // Màu này thể hiện lớp phủ khi con trỏ trỏ lên mục.
      hoverColor: HomeColors.categoryHover,
      // Màu này thể hiện màu làm nổi mục đang tương tác.
      highlightColor: HomeColors.categoryHighlight,
      // Màu này thể hiện lớp phủ khi người dùng nhấn mục.
      splashColor: HomeColors.categoryPressed,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _categoryIcon(category.name),
              size: 32,
              // Màu biểu tượng của khối danh mục sản phẩm.
              color: AppColors.resolve(context, HomeColors.categoryIcon),
            ),
            const SizedBox(height: 12),
            Text(
              category.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                // Màu chữ của khối danh mục sản phẩm.
                color: AppColors.resolve(context, HomeColors.categoryText),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// Chọn biểu tượng theo tên thật, không gán số lượng hoặc ý nghĩa điều trị.
/// _categoryIcon: Chọn biểu tượng phù hợp với tên danh mục.
IconData _categoryIcon(String name) {
  final text = name.toLowerCase();
  if (text.contains('tim') || text.contains('huyết áp')) {
    return Icons.monitor_heart_outlined;
  }
  if (text.contains('mắt')) return Icons.visibility_outlined;
  if (text.contains('chăm sóc da') || text.contains('cá nhân')) {
    return Icons.spa_outlined;
  }
  if (text.contains('thiết bị')) return Icons.medical_services_outlined;
  if (text.contains('vitamin')) return Icons.health_and_safety_outlined;
  if (text.contains('thần kinh')) return Icons.psychology_outlined;
  if (text.contains('xương')) return Icons.accessibility_new_outlined;
  return Icons.medication_outlined;
}

// Thông điệp thương hiệu cuối trang.
/// Thành phần _BrandQuestions dùng cho trang chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
class _BrandQuestions extends StatelessWidget {
  /// Khởi tạo _BrandQuestions với các dữ liệu và phụ thuộc được truyền vào.
  const _BrandQuestions();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện chủ khách hàng với tìm kiếm, danh mục, ưu đãi và tư vấn.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // Đường phân cách của khối thông điệp nhà thuốc cuối trang.
      Divider(color: AppColors.resolve(context, HomeColors.footerDivider)),
      const SizedBox(height: 24),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.spa_outlined,
            size: 40,
            // Màu biểu tượng của khối thông điệp nhà thuốc cuối trang.
            color: AppColors.resolve(context, HomeColors.footerLeafIcon),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LAN YẾN PHARMACY',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1.5,
                    // Chữ LAN YẾN PHARMACY nhỏ của khối thông điệp nhà thuốc cuối trang.
                    color: AppColors.resolve(context, HomeColors.footerEyebrow),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Trao sự tận tâm,\ngửi trọn an tâm.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    // Màu hiển thị của khối thông điệp nhà thuốc cuối trang.
                    color: AppColors.resolve(context, HomeColors.footerHeading),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Mỗi câu hỏi đều xứng đáng được lắng nghe. Mỗi lựa chọn sức khỏe đều cần sự thấu hiểu.',
                  style: TextStyle(
                    // Màu hiển thị của khối thông điệp nhà thuốc cuối trang.
                    color: AppColors.resolve(context, HomeColors.footerBody),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Icon(
            Icons.favorite_outline,
            // Màu biểu tượng của khối thông điệp nhà thuốc cuối trang.
            color: AppColors.resolve(context, HomeColors.footerHeartIcon),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Quan tâm mỗi ngày. An tâm mỗi lựa chọn.',
              style: TextStyle(
                fontSize: 14,
                // Chữ câu nói cuối trang của khối thông điệp nhà thuốc cuối trang.
                color: AppColors.resolve(context, HomeColors.footerTagline),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ],
  );
}

// Một thẻ chọn chương trình đang diễn ra/sắp tới.
/// Thẻ lựa chọn chương trình khuyến mãi.
class _PromotionTab extends StatelessWidget {
  /// Khởi tạo _PromotionTab với các dữ liệu và phụ thuộc được truyền vào.
  const _PromotionTab({
    required this.program,
    required this.selected,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogPromotion program;
  final bool selected;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thẻ lựa chọn chương trình khuyến mãi.
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final active = program.active;
    final background = active
        ? (selected
              // Màu nền của thẻ chương trình đang diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Màu nền của thẻ chương trình đang diễn ra mà bạn đang chọn.
                  HomeColors.activeProgramSelectedBackground,
                )
              // Màu nền của thẻ chương trình sắp diễn ra mà bạn đang chọn.
              : AppColors.resolve(
                  context,
                  const Color.fromARGB(255, 255, 255, 255),
                ))
        : (selected
              // Màu nền của thẻ chương trình sắp diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Màu nền của thẻ chương trình sắp diễn ra mà bạn đang chọn.
                  HomeColors.upcomingProgramSelectedBackground,
                )
              // Màu nền của thẻ chương trình sắp diễn ra chưa được chọn.
              : AppColors.resolve(
                  context,
                  // Màu nền của thẻ chương trình sắp diễn ra chưa được chọn.
                  HomeColors.upcomingProgramBackground,
                ));
    final title = active
        ? (selected
              // Chữ tiêu đề của thẻ chương trình đang diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Chữ tiêu đề của thẻ chương trình đang diễn ra mà bạn đang chọn.
                  HomeColors.activeProgramSelectedTitle,
                )
              // Chữ tiêu đề của thẻ chương trình đang diễn ra chưa được chọn.
              : AppColors.resolve(context, HomeColors.activeProgramTitle))
        : (selected
              // Chữ tiêu đề của thẻ chương trình sắp diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Chữ tiêu đề của thẻ chương trình sắp diễn ra mà bạn đang chọn.
                  HomeColors.upcomingProgramSelectedTitle,
                )
              // Chữ tiêu đề của thẻ chương trình sắp diễn ra chưa được chọn.
              : AppColors.resolve(context, HomeColors.upcomingProgramTitle));
    final dates = active
        ? (selected
              // Chữ khoảng ngày áp dụng của thẻ chương trình đang diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Chữ khoảng ngày áp dụng của thẻ chương trình đang diễn ra mà bạn đang chọn.
                  HomeColors.activeProgramSelectedDates,
                )
              // Chữ khoảng ngày áp dụng của thẻ chương trình đang diễn ra chưa được chọn.
              : AppColors.resolve(context, HomeColors.activeProgramDates))
        : (selected
              // Chữ khoảng ngày áp dụng của thẻ chương trình sắp diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Chữ khoảng ngày áp dụng của thẻ chương trình sắp diễn ra mà bạn đang chọn.
                  HomeColors.upcomingProgramSelectedDates,
                )
              // Chữ khoảng ngày áp dụng của thẻ chương trình sắp diễn ra chưa được chọn.
              : AppColors.resolve(context, HomeColors.upcomingProgramDates));
    final status = active
        ? (selected
              // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình đang diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình đang diễn ra mà bạn đang chọn.
                  HomeColors.activeProgramSelectedStatus,
                )
              // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình đang diễn ra chưa được chọn.
              : AppColors.resolve(context, HomeColors.activeProgramStatus))
        : (selected
              // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình sắp diễn ra mà bạn đang chọn.
              ? AppColors.resolve(
                  context,
                  // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình sắp diễn ra mà bạn đang chọn.
                  HomeColors.upcomingProgramSelectedStatus,
                )
              // Chữ Đang diễn ra/Sắp diễn ra của thẻ chương trình sắp diễn ra chưa được chọn.
              : AppColors.resolve(context, HomeColors.upcomingProgramStatus));
    return SizedBox(
      width: scale > 1.4 ? 292 : 230,
      child: Semantics(
        selected: selected,
        label:
            '${program.name}, ${program.dates}, ${active ? 'Đang diễn ra' : 'Sắp diễn ra'}',
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              width: selected ? 2 : 1,
              // Viền chương trình đang diễn ra được chọn.
              color: AppColors.resolve(
                context,
                selected
                    ? (active
                          // Viền chương trình đang diễn ra được chọn.
                          ? HomeColors.activeProgramBorder
                          : const Color.fromARGB(255, 234, 232, 228))
                    // Viền chương trình chưa chọn.
                    : HomeColors.programBorder,
              ),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            // Màu này thể hiện thành phần giao diện này.
            overlayColor: HomeColors.programOverlay(context),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tooltip(
                    // Màu này thể hiện thành phần giao diện này.
                    decoration: HomeColors.programTooltipDecoration(context),
                    // Màu này thể hiện màu chữ và nền của nút thao tác.
                    textStyle: HomeColors.programTooltipTextStyle(context),
                    message: program.name,
                    child: Text(
                      program.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        color: title,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 6),
                  Text(
                    program.dates,
                    maxLines: 2,
                    style: TextStyle(fontSize: 12, height: 1.5, color: dates),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    active ? 'Đang diễn ra' : 'Sắp diễn ra',
                    style: TextStyle(fontSize: 12, color: status),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
