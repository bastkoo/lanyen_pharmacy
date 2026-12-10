// session_landing.dart — Màn hình trạng thái phiên và điểm vào theo vai trò.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/account/account_screen.dart';

// BẢNG MÀU TRANG SAU ĐĂNG NHẬP.
// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Màn hình trạng thái phiên và điểm vào theo vai trò; giữ nguyên các slot và chú thích màu hiện có.
abstract final class SessionLandingColors {
  // Màu nhấn thông tin vai trò của tài khoản đã xác thực.
  static const role = AppColors.primaryDark;
}

// Điểm đến tối thiểu, chưa triển khai trang chủ hoặc nghiệp vụ theo vai trò.
/// Thành phần SessionLanding dùng cho màn hình trạng thái phiên và điểm vào theo vai trò.
class SessionLanding extends StatelessWidget {
  /// Khởi tạo SessionLanding với các dữ liệu và phụ thuộc được truyền vào.
  const SessionLanding({super.key, required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Màn hình trạng thái phiên và điểm vào theo vai trò.
  @override
  Widget build(BuildContext context) {
    final user = controller.user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Lan Yến Pharmacy')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                user.role.label,
                key: ValueKey('shell-${user.role.name}'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.resolve(context, SessionLandingColors.role),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                header: true,
                child: Text(
                  'Xin chào, ${user.name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Bạn đã đăng nhập thành công. Trang chủ dành cho tài khoản của bạn đang được chuẩn bị.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (controller.error != null) ...[
                Semantics(liveRegion: true, child: Text(controller.error!)),
                const SizedBox(height: AppSpacing.md),
              ],
              OutlinedButton.icon(
                icon: const Icon(Icons.person_outline),
                label: const Text('Tài khoản'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => AccountScreen(auth: controller),
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: controller.busy ? null : controller.logout,
                child: Text(controller.busy ? 'Đang đăng xuất…' : 'Đăng xuất'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
