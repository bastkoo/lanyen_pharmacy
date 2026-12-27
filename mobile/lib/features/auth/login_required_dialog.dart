// login_required_dialog.dart — Hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu; giữ nguyên các slot và chú thích màu hiện có.
class LoginRequiredColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  LoginRequiredColors._();
  // Nền hộp thoại yêu cầu đăng nhập.
  static const background = AppColors.surface;
  // Chữ tiêu đề Thông báo.
  static const title = AppColors.textPrimary;
  // Đoạn giải thích dành cho khách chưa đăng nhập.
  static const description = AppColors.textSecondary;
  // Hình minh họa đăng nhập.
  static const illustration = AppColors.primaryDark;
  // Nền tròn phía sau hình minh họa.
  static const illustrationBackground = AppColors.background;
  // Icon các mục Điểm thưởng, Tư vấn, Đơn hàng phía dưới lời mời.
  static const featureIcon = AppColors.primaryDark;
  // Nhãn các mục dành cho tài khoản bên dưới từng icon.
  static const featureLabel = AppColors.textPrimary;
  // Biểu tượng đóng góc trên phải.
  static const closeIcon = AppColors.textPrimary;
  // Chữ nút Trở lại.
  static const backText = AppColors.primaryDark;
  // Nền nút Trở lại.
  static const backBackground = AppColors.background;
  // Chữ nút Đăng nhập.
  static const loginText = AppColors.surface;
  // Nền nút Đăng nhập.
  static const loginBackground = AppColors.primaryDark;
  // Lớp phủ phía sau hộp thoại; null giữ mặc định Theme.
  static const Color? barrier = null;
}

// Một hộp thoại dùng chung cho các chức năng cần tài khoản.
/// showLoginRequired: Mở hộp thoại yêu cầu đăng nhập và trả lựa chọn tiếp tục của người dùng.
Future<bool> showLoginRequired(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      // Màu này thể hiện lớp phủ phía sau hộp thoại.
      barrierColor: LoginRequiredColors.barrier,
      builder: (_) => const LoginRequiredDialog(),
    ) ??
    false;

/// Thành phần LoginRequiredDialog dùng cho hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
class LoginRequiredDialog extends StatelessWidget {
  /// Khởi tạo LoginRequiredDialog với các dữ liệu và phụ thuộc được truyền vào.
  const LoginRequiredDialog({super.key});
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
  @override
  Widget build(BuildContext context) => Dialog(
    key: const ValueKey('login-required-dialog'),
    // Nền hộp thoại yêu cầu đăng nhập.
    backgroundColor: AppColors.resolve(context, LoginRequiredColors.background),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    insetPadding: const EdgeInsets.all(20),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(context, false),
                  icon: Icon(
                    Icons.close,
                    // Biểu tượng đóng góc trên phải.
                    color: AppColors.resolve(
                      context,
                      // Biểu tượng đóng góc trên phải.
                      LoginRequiredColors.closeIcon,
                    ),
                  ),
                ),
              ),
              const _LoginIllustration(),
              const SizedBox(height: 20),
              Text(
                'Thông báo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  // Chữ tiêu đề Thông báo.
                  color: AppColors.resolve(context, LoginRequiredColors.title),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Đăng nhập để sử dụng điểm thưởng, tư vấn và quản lý tài khoản, đơn hàng của bạn.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  // Đoạn giải thích dành cho khách chưa đăng nhập.
                  color: AppColors.resolve(
                    context,
                    // Đoạn giải thích dành cho khách chưa đăng nhập.
                    LoginRequiredColors.description,
                  ),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              const _MemberFeatures(),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: TextButton.styleFrom(
                      // Chữ nút Trở lại.
                      foregroundColor: AppColors.resolve(
                        context,
                        // Chữ nút Trở lại.
                        LoginRequiredColors.backText,
                      ),
                      // Nền nút Trở lại.
                      backgroundColor: AppColors.resolve(
                        context,
                        // Nền nút Trở lại.
                        LoginRequiredColors.backBackground,
                      ),
                      minimumSize: const Size(120, 48),
                    ),
                    child: const Text('Trở lại'),
                  ),
                  FilledButton(
                    key: const ValueKey('login-required-submit'),
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      // Chữ nút Đăng nhập.
                      foregroundColor: AppColors.resolve(
                        context,
                        // Chữ nút Đăng nhập.
                        LoginRequiredColors.loginText,
                      ),
                      // Nền nút Đăng nhập.
                      backgroundColor: AppColors.resolve(
                        context,
                        // Nền nút Đăng nhập.
                        LoginRequiredColors.loginBackground,
                      ),
                      minimumSize: const Size(120, 48),
                    ),
                    child: const Text('Đăng nhập'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// Ba nhóm chức năng dành cho thành viên, không đưa các cam kết thương mại chưa có.
/// Thành phần _MemberFeatures dùng cho hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
class _MemberFeatures extends StatelessWidget {
  /// Khởi tạo _MemberFeatures với các dữ liệu và phụ thuộc được truyền vào.
  const _MemberFeatures();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 12,
    children: [
      for (final item in [
        (Icons.stars_outlined, 'Điểm thưởng'),
        (Icons.support_agent, 'Tư vấn'),
        (Icons.receipt_long_outlined, 'Đơn hàng'),
      ])
        SizedBox(
          width: 80,
          child: Column(
            children: [
              Icon(
                item.$1,
                // Icon các mục Điểm thưởng, Tư vấn, Đơn hàng phía dưới lời mời.
                color: AppColors.resolve(
                  context,
                  // Icon các mục Điểm thưởng, Tư vấn, Đơn hàng phía dưới lời mời.
                  LoginRequiredColors.featureIcon,
                ),
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                item.$2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  // Nhãn các mục dành cho tài khoản bên dưới từng icon.
                  color: AppColors.resolve(
                    context,
                    // Nhãn các mục dành cho tài khoản bên dưới từng icon.
                    LoginRequiredColors.featureLabel,
                  ),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

// Minh họa đăng nhập bằng icon cục bộ, không phụ thuộc mạng.
/// Thành phần _LoginIllustration dùng cho hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
class _LoginIllustration extends StatelessWidget {
  /// Khởi tạo _LoginIllustration với các dữ liệu và phụ thuộc được truyền vào.
  const _LoginIllustration();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hộp thoại giải thích quyền lợi và mở đăng nhập khi tính năng yêu cầu.
  @override
  Widget build(BuildContext context) => Container(
    width: 128,
    height: 128,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      // Nền tròn phía sau hình minh họa.
      color: AppColors.resolve(
        context,
        // Nền tròn phía sau hình minh họa.
        LoginRequiredColors.illustrationBackground,
      ),
    ),
    child: Icon(
      Icons.login_rounded,
      size: 72,
      // Hình minh họa đăng nhập.
      color: AppColors.resolve(context, LoginRequiredColors.illustration),
    ),
  );
}
