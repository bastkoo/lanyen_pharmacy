// app_colors.dart — Bảng màu dùng chung và cách ánh xạ sang Theme sáng, tối.
import 'package:flutter/material.dart';

// BẢNG MÀU DÙNG CHUNG — Green 1.0 và màu chức năng đã có của Website.
// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Bảng màu dùng chung và cách ánh xạ sang Theme sáng, tối; giữ nguyên các slot và chú thích màu hiện có.
abstract final class AppColors {
  // Nền tối trung tính pha xanh, giữ nhận diện Lan Yến.
  static const darkBackground = Color(0xFF101A16);
  // Bề mặt thẻ, hộp thoại và form trong chế độ tối.
  static const darkSurface = Color(0xFF1B2922);
  // Nội dung chính trên nền tối.
  static const darkText = Color(0xFFE5F1EA);
  // Nội dung phụ trên nền tối.
  static const darkSecondary = Color(0xFFB2C5B9);
  // Hành động chính trên nền tối.
  static const darkPrimary = Color(0xFF69D6A5);
  // Chữ nhấn trên nền tối và bề mặt xanh.
  static const darkPrimaryStrong = Color(0xFF91E6BD);
  // Nền nhấn xanh trong chế độ tối.
  static const darkPrimaryContainer = Color(0xFF243F31);
  // Đường phân cách trên nền tối.
  static const darkBorder = Color(0xFF43584B);
  // Chữ cảnh báo trên nền tối.
  static const darkWarning = Color(0xFFF1CE86);
  // Bề mặt cảnh báo trên nền tối.
  static const darkWarningBackground = Color(0xFF3E321C);
  // Chữ lỗi trên nền tối.
  static const darkError = Color(0xFFFFB4BC);
  // Bề mặt lỗi trên nền tối.
  static const darkErrorBackground = Color(0xFF43272C);

  // Appbar dùng bề mặt trung tính, chữ xanh nhận diện theo độ sáng hiện tại.
  /// resolveHeader: Ánh xạ màu AppBar theo Theme hiện hành, giữ màu nhận diện đã định nghĩa.
  static Color resolveHeader(BuildContext context, Color color) {
    if (Theme.of(context).brightness != Brightness.dark) return color;
    if (color == appBarBackground) return darkSurface;
    if (color == appBarForeground) return darkPrimaryStrong;
    return resolve(context, color);
  }

  // Ánh xạ slot màu hiện có theo Theme, kể cả alpha của viền/overlay.
  // Không đổi ảnh sản phẩm, logo hay ảnh dược sĩ.
  /// resolve: Ánh xạ slot màu sang Theme tối và giữ đúng alpha của màu gốc.
  static Color resolve(BuildContext context, Color color) {
    if (Theme.of(context).brightness != Brightness.dark) return color;
    final opaque = color.withValues(alpha: 1).toARGB32();
    final mapped = <int, Color>{
      primary.toARGB32(): darkPrimary,
      primaryDark.toARGB32(): darkPrimaryStrong,
      primaryLight.toARGB32(): darkPrimaryContainer,
      background.toARGB32(): darkBackground,
      surface.toARGB32(): darkSurface,
      textPrimary.toARGB32(): darkText,
      textSecondary.toARGB32(): darkSecondary,
      border.toARGB32(): darkBorder,
      warning.toARGB32(): darkWarning,
      warningBackground.toARGB32(): darkWarningBackground,
      error.toARGB32(): darkError,
      errorBackground.toARGB32(): darkErrorBackground,
    }[opaque];
    return mapped?.withValues(alpha: color.a) ?? color;
  }

  // Bề mặt sáng, nhẹ cho Appbar.
  static const appBarBackground = surface;
  // Tiêu đề và biểu tượng xanh trên Appbar.
  static const appBarForeground = primaryDark;
  // Đường phân cách mảnh dưới Appbar sáng.
  static const appBarDivider = border;
  // Đường phân cách dưới Appbar tối.
  static const darkAppBarDivider = darkBorder;
  // Không phủ màu khác khi cuộn Appbar.
  static const appBarSurfaceTint = Color(0x00000000);
  // Màu thương hiệu cho hành động chính.
  static const primary = Color(0xFF16865B);
  // Màu xanh đậm cho chữ, focus và trạng thái nhấn.
  static const primaryDark = Color(0xFF106B48);
  // Màu nền xanh nhẹ cho vùng nhấn.
  static const primaryLight = Color(0xFFE8F5EE);
  // Màu nền toàn ứng dụng.
  static const background = Color(0xFFF5F7F6);
  // Màu bề mặt và chữ trên nút chính.
  static const surface = Color(0xFFFFFFFF);
  // Màu nội dung chính, từ token Manager hiện có.
  static const textPrimary = Color(0xFF24362F);
  // Màu nội dung phụ trên nền trắng hoặc trung tính.
  static const textSecondary = Color(0xFF586860);
  // Màu đường phân cách nhẹ, không dùng thay viền input.
  static const border = Color(0xFFDDE5E0);
  // Màu xác nhận thành công.
  static const success = primaryDark;
  // Màu chữ cảnh báo.
  static const warning = Color(0xFF785313);
  // Màu nền cảnh báo.
  static const warningBackground = Color(0xFFFFF7E5);
  // Màu chữ lỗi.
  static const error = Color(0xFFA52D35);
  // Màu nền lỗi.
  static const errorBackground = Color(0xFFFFF1F1);
  // Màu thông tin trung tính dùng chung.
  static const information = textPrimary;
}
