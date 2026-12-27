// customer_components.dart — Tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng; giữ nguyên các slot và chú thích màu hiện có.
class CustomerComponentColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerComponentColors._();
  // Màu chữ của khối Đang tải/Thông báo/Thử lại.
  static const statusText = AppColors.textPrimary;

  // Vòng tiến trình của khối Đang tải/Thông báo/Thử lại.
  static const statusProgress = AppColors.primary;

  // Chữ khi bị vô hiệu hóa của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retryDisabledText = null;

  // Nền khi bị vô hiệu hóa của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retryDisabledBackground = null;

  // Lớp màu khi nhấn/focus/hover của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retryOverlay = null;

  // Màu bóng của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retryShadow = null;

  // Sắc phủ bề mặt của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retrySurfaceTint = null;

  // Chữ khi bị vô hiệu hóa của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationDisabledText = null;

  // Nền khi bị vô hiệu hóa của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationDisabledBackground = null;

  // Lớp màu khi nhấn/focus/hover của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationOverlay = null;

  // Màu bóng của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationShadow = null;

  // Sắc phủ bề mặt của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationSurfaceTint = null;

  // Chữ/biểu tượng của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retryForeground = null;

  // Màu nền của nút Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? retryBackground = null;

  // Chữ/biểu tượng của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationForeground = null;

  // Màu nền của cụm chuyển trang danh sách. Null giữ nguyên màu Theme/SDK.
  static const Color? paginationBackground = null;

  // Màu chữ của cụm chuyển trang danh sách.
  static const paginationText = AppColors.textPrimary;

  // Nền vòng tiến trình của khối Đang tải/Thông báo/Thử lại. Null giữ nguyên màu Theme/SDK.
  static const Color? statusProgressTrack = null;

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

  // Màu hiển thị của nút Thử lại.
  /// retryStyle: Tạo kiểu nút thử lại từ các slot màu hiện có.
  static ButtonStyle retryStyle(BuildContext context) => _colors(
    _effectiveStyle(
      const TextButton(
        onPressed: null,
        child: SizedBox(),
      ).defaultStyleOf(context),
      Theme.of(context).textButtonTheme.style,
    ),
    foreground: retryForeground,
    background: retryBackground,
    disabledText: retryDisabledText,
    disabledBackground: retryDisabledBackground,
    overlay: retryOverlay,
    shadow: retryShadow,
    tint: retrySurfaceTint,
  );

  // Màu hiển thị của cụm chuyển trang danh sách.
  /// paginationStyle: Tạo kiểu nút phân trang từ các slot màu hiện có.
  static ButtonStyle paginationStyle(BuildContext context) => _colors(
    const ButtonStyle().merge(Theme.of(context).iconButtonTheme.style),
    foreground: paginationForeground,
    background: paginationBackground,
    disabledText: paginationDisabledText,
    disabledBackground: paginationDisabledBackground,
    overlay: paginationOverlay,
    shadow: paginationShadow,
    tint: paginationSurfaceTint,
  );
}

// Tiêu đề có phân cấp cho từng khối giao diện.
/// Thành phần CustomerHeading dùng cho tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
class CustomerHeading extends StatelessWidget {
  /// Khởi tạo CustomerHeading với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerHeading(this.text, {super.key, required this.color});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  final Color color;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
    ),
  );
}

// Trạng thái tải, rỗng, lỗi và nút thử lại.
/// Thành phần CustomerStatus dùng cho tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
class CustomerStatus extends StatelessWidget {
  /// Khởi tạo CustomerStatus với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerStatus({
    super.key,
    this.message = 'Đang tải dữ liệu…',
    this.loading = false,
    this.onRetry,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String message;
  final bool loading;
  final VoidCallback? onRetry;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          if (loading)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  // Vòng tiến trình của khối Đang tải/Thông báo/Thử lại.
                  color: AppColors.resolve(
                    context,
                    // Vòng tiến trình của khối Đang tải/Thông báo/Thử lại.
                    CustomerComponentColors.statusProgress,
                  ),
                  // Màu này thể hiện rãnh điều khiển.
                  backgroundColor: CustomerComponentColors.statusProgressTrack,
                ),
              ),
            ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              // Màu chữ của khối Đang tải/Thông báo/Thử lại.
              color: AppColors.resolve(
                context,
                // Màu chữ của khối Đang tải/Thông báo/Thử lại.
                CustomerComponentColors.statusText,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              // Màu này thể hiện màu chữ và nền của nút thao tác.
              style: CustomerComponentColors.retryStyle(context),
              onPressed: onRetry,
              child: const Text('Thử lại'),
            ),
        ],
      ),
    ),
  );
}

// Điều khiển trang trước/sau của danh sách.
/// Thành phần CustomerPagination dùng cho tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
class CustomerPagination extends StatelessWidget {
  /// Khởi tạo CustomerPagination với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerPagination({
    super.key,
    required this.page,
    required this.pages,
    required this.onPage,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int page, pages;
  final ValueChanged<int> onPage;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề, trạng thái dữ liệu và phân trang dùng chung cho khách hàng.
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      IconButton(
        // Màu này thể hiện màu chữ và nền của nút thao tác.
        style: CustomerComponentColors.paginationStyle(context),
        tooltip: 'Trang trước',
        onPressed: page > 1 ? () => onPage(page - 1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Text(
        'Trang $page / $pages',
        style: TextStyle(
          // Màu chữ của cụm chuyển trang danh sách.
          color: AppColors.resolve(
            context,
            // Màu chữ của cụm chuyển trang danh sách.
            CustomerComponentColors.paginationText,
          ),
        ),
      ),
      IconButton(
        // Màu này thể hiện màu chữ và nền của nút thao tác.
        style: CustomerComponentColors.paginationStyle(context),
        tooltip: 'Trang sau',
        onPressed: page < pages ? () => onPage(page + 1) : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}
