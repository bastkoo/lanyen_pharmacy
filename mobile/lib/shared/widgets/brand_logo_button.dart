// brand_logo_button.dart — Logo nhà thuốc Lan Yến hiển thị trên AppBar.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo Lan Yến Pharmacy hiển thị ở góc trái AppBar.
class BrandLogoButton extends StatelessWidget {
  /// Khởi tạo BrandLogoButton.
  const BrandLogoButton({
    super.key,
    this.logoKey,
  });

  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Key? logoKey;

  // ==================== GIAO DIỆN ====================
  /// build: Dựng khung logo nhận diện nhà thuốc.
  @override
  Widget build(BuildContext context) => Padding(
    key: logoKey,
    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    ),
  );
}
