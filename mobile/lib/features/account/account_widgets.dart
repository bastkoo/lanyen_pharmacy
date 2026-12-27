// account_widgets.dart — Widget ảnh đại diện và biểu tượng xu dùng trong trang tài khoản.
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Widget ảnh đại diện và biểu tượng xu dùng trong trang tài khoản; giữ nguyên các slot và chú thích màu hiện có.
class AccountWidgetColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  AccountWidgetColors._();
  // Nền avatar mặc định.
  static const avatarBackground = AppColors.primaryLight;
  // Biểu tượng người dùng mặc định.
  static const avatarIcon = AppColors.primaryDark;
  // Viền ảnh trên nền Appbar.
  static const headerBorder = AppColors.surface;
  // Viền ảnh trên nền sáng.
  static const avatarBorder = AppColors.border;
  // Nền vàng và viền đồng xu theo giỏ hàng.
  static const coinBackground = Color(0xFFFFC107);
  // Viền và ký hiệu xu.
  static const coinEdge = Color(0xFF9B6800);
}

/// Ảnh đại diện với ký tự thay thế khi URL trống hoặc tải ảnh lỗi.
class AccountAvatar extends StatelessWidget {
  /// Khởi tạo AccountAvatar với các dữ liệu và phụ thuộc được truyền vào.
  const AccountAvatar({
    super.key,
    this.url,
    this.bytes,
    this.size = 64,
    this.onHeader = false,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String? url;
  final Uint8List? bytes;
  final double size;
  final bool onHeader;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ảnh đại diện với ký tự thay thế khi URL trống hoặc tải ảnh lỗi.
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person_rounded,
      size: size * .6,
      // Biểu tượng người dùng mặc định.
      color: AppColors.resolve(context, AccountWidgetColors.avatarIcon),
    );
    final uri = Uri.tryParse(url ?? '');
    return Semantics(
      label: 'Ảnh đại diện',
      image: true,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Nền avatar mặc định.
            color: AppColors.resolve(
              context,
              // Nền avatar mặc định.
              AccountWidgetColors.avatarBackground,
            ),
            border: Border.all(
              color: onHeader
                  // Viền ảnh trên nền Appbar.
                  ? AppColors.resolve(context, AccountWidgetColors.headerBorder)
                  // Viền ảnh trên nền sáng.
                  : AppColors.resolve(
                      context,
                      // Viền ảnh trên nền sáng.
                      AccountWidgetColors.avatarBorder,
                    ),
              width: 2,
            ),
          ),
          child: bytes != null
              ? Image.memory(
                  bytes!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )
              : uri?.scheme == 'https' && uri!.host.isNotEmpty
              ? Image.network(
                  url!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }
}

/// Biểu tượng xu dùng chung trong khu vực tài khoản.
class AccountCoin extends StatelessWidget {
  /// Khởi tạo AccountCoin với các dữ liệu và phụ thuộc được truyền vào.
  const AccountCoin({super.key});
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Biểu tượng xu dùng chung trong khu vực tài khoản.
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 24,
      height: 24,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Nền vàng và viền đồng xu theo giỏ hàng.
        color: AppColors.resolve(context, AccountWidgetColors.coinBackground),
        border: Border.all(
          // Viền và ký hiệu xu.
          color: AppColors.resolve(context, AccountWidgetColors.coinEdge),
          width: 1.2,
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            // Viền và ký hiệu xu.
            color: AppColors.resolve(context, AccountWidgetColors.coinEdge),
            width: .7,
          ),
        ),
        child: Text(
          '₫',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            // Viền và ký hiệu xu.
            color: AppColors.resolve(context, AccountWidgetColors.coinEdge),
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
      ),
    ),
  );
}
