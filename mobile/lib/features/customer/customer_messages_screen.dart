// customer_messages_screen.dart — Lựa chọn kênh hỗ trợ AI hoặc nhắn tin với dược sĩ.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';

/// Các giá trị trạng thái hoặc lựa chọn dùng cho lựa chọn kênh hỗ trợ AI hoặc nhắn tin với dược sĩ.
enum SupportChannel { pharmacist, ai }

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Lựa chọn kênh hỗ trợ AI hoặc nhắn tin với dược sĩ; giữ nguyên các slot và chú thích màu hiện có.
class CustomerMessagesColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerMessagesColors._();
  // Nền bảng lựa chọn hỗ trợ.
  static const background = AppColors.surface;
  // Tiêu đề và nội dung lựa chọn.
  static const title = AppColors.textPrimary;
  // Mô tả mỗi kênh tư vấn.
  static const secondary = AppColors.textSecondary;
  // Biểu tượng hotline và hỗ trợ.
  static const icon = AppColors.primaryDark;
  // Nền biểu tượng từng kênh.
  static const iconBackground = AppColors.primaryLight;
}

/// showSupportOptions: Mở lựa chọn kênh tư vấn AI hoặc dược sĩ.
Future<SupportChannel?> showSupportOptions(
  BuildContext context,
) => showModalBottomSheet<SupportChannel>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  // Nền bảng lựa chọn hỗ trợ.
  backgroundColor: AppColors.resolve(
    context,
    // Nền bảng lựa chọn hỗ trợ.
    CustomerMessagesColors.background,
  ),
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      minHeight: MediaQuery.sizeOf(context).height / 3,
      maxHeight: MediaQuery.sizeOf(context).height * .8,
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Text(
              'Nhà thuốc luôn sẵn lòng hỗ trợ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                // Tiêu đề và nội dung lựa chọn.
                color: AppColors.resolve(context, CustomerMessagesColors.title),
              ),
            ),
          ),
          _SupportOption(
            icon: Icons.call_outlined,
            title: 'Liên hệ hotline: 09816335875',
            subtitle: 'Gọi trực tiếp nhà thuốc',
            onTap: () async {
              try {
                if (!await launchUrl(Uri(scheme: 'tel', path: '09816335875'))) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Bạn có thể gọi hotline 09816335875.'),
                      ),
                    );
                  }
                }
              } on Exception {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Chưa mở được ứng dụng gọi điện. Hotline: 09816335875.',
                      ),
                    ),
                  );
                }
              }
            },
          ),
          _SupportOption(
            icon: Icons.auto_awesome_outlined,
            title: 'Hỏi trợ lý AI',
            subtitle: 'Tra cứu thông tin và khám phá sản phẩm',
            onTap: () => Navigator.pop(context, SupportChannel.ai),
          ),
          _SupportOption(
            icon: Icons.support_agent_rounded,
            title: 'Hỏi dược sĩ',
            subtitle: 'Trao đổi và gửi ảnh cho dược sĩ tư vấn',
            onTap: () => Navigator.pop(context, SupportChannel.pharmacist),
          ),
        ],
      ),
    ),
  ),
);

/// Thành phần _SupportOption dùng cho lựa chọn kênh hỗ trợ AI hoặc nhắn tin với dược sĩ.
class _SupportOption extends StatelessWidget {
  /// Khởi tạo _SupportOption với các dữ liệu và phụ thuộc được truyền vào.
  const _SupportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Lựa chọn kênh hỗ trợ AI hoặc nhắn tin với dược sĩ.
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    leading: CircleAvatar(
      // Nền biểu tượng từng kênh.
      backgroundColor: AppColors.resolve(
        context,
        // Nền biểu tượng từng kênh.
        CustomerMessagesColors.iconBackground,
      ),
      child: Icon(
        icon,
        // Biểu tượng hotline và hỗ trợ.
        color: AppColors.resolve(context, CustomerMessagesColors.icon),
      ),
    ),
    title: Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        // Tiêu đề và nội dung lựa chọn.
        color: AppColors.resolve(context, CustomerMessagesColors.title),
      ),
    ),
    subtitle: Text(
      subtitle,
      style: TextStyle(
        fontSize: 12,
        // Mô tả mỗi kênh tư vấn.
        color: AppColors.resolve(context, CustomerMessagesColors.secondary),
      ),
    ),
    trailing: Icon(
      Icons.chevron_right,
      // Mô tả mỗi kênh tư vấn.
      color: AppColors.resolve(context, CustomerMessagesColors.secondary),
    ),
    onTap: onTap,
  );
}
