import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';

enum SupportChannel { pharmacist, ai }

class CustomerMessagesColors {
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

Future<SupportChannel?> showSupportOptions(
  BuildContext context,
) => showModalBottomSheet<SupportChannel>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.resolve(
    context,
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

class _SupportOption extends StatelessWidget {
  const _SupportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    leading: CircleAvatar(
      backgroundColor: AppColors.resolve(
        context,
        CustomerMessagesColors.iconBackground,
      ),
      child: Icon(
        icon,
        color: AppColors.resolve(context, CustomerMessagesColors.icon),
      ),
    ),
    title: Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.resolve(context, CustomerMessagesColors.title),
      ),
    ),
    subtitle: Text(
      subtitle,
      style: TextStyle(
        fontSize: 12,
        color: AppColors.resolve(context, CustomerMessagesColors.secondary),
      ),
    ),
    trailing: Icon(
      Icons.chevron_right,
      color: AppColors.resolve(context, CustomerMessagesColors.secondary),
    ),
    onTap: onTap,
  );
}
