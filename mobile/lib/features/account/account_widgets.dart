import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AccountWidgetColors {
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

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    super.key,
    this.url,
    this.bytes,
    this.size = 64,
    this.onHeader = false,
  });
  final String? url;
  final Uint8List? bytes;
  final double size;
  final bool onHeader;
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person_rounded,
      size: size * .6,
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
            color: AppColors.resolve(
              context,
              AccountWidgetColors.avatarBackground,
            ),
            border: Border.all(
              color: onHeader
                  ? AppColors.resolve(context, AccountWidgetColors.headerBorder)
                  : AppColors.resolve(
                      context,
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

class AccountCoin extends StatelessWidget {
  const AccountCoin({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 24,
      height: 24,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.resolve(context, AccountWidgetColors.coinBackground),
        border: Border.all(
          color: AppColors.resolve(context, AccountWidgetColors.coinEdge),
          width: 1.2,
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.resolve(context, AccountWidgetColors.coinEdge),
            width: .7,
          ),
        ),
        child: Text(
          '₫',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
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
