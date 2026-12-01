import 'package:flutter/material.dart';

import '../../core/theme/app_preferences.dart';

class AppSettingsColors {
  AppSettingsColors._();
  // Nội dung chính theo chế độ sáng/tối hiện tại.
  static Color text(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;
  // Lỗi lưu cài đặt trên thiết bị.
  static Color error(BuildContext context) =>
      Theme.of(context).colorScheme.error;
}

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferencesScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt ứng dụng')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Cỡ chữ', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Áp dụng cho toàn bộ ứng dụng, kết hợp cỡ chữ của thiết bị.',
          ),
          RadioGroup<AppTextSize>(
            groupValue: preferences.textSize,
            onChanged: (size) {
              if (!preferences.saving && size != null) {
                preferences.update(size: size);
              }
            },
            child: Column(
              children: [
                for (final size in AppTextSize.values)
                  RadioListTile<AppTextSize>(
                    value: size,
                    enabled: !preferences.saving,
                    title: Text(size.label),
                    subtitle: Text(switch (size) {
                      AppTextSize.small => 'Gọn hơn',
                      AppTextSize.medium => 'Mặc định',
                      AppTextSize.large => 'Dễ đọc hơn',
                    }),
                  ),
              ],
            ),
          ),
          const Divider(height: 40),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Giao diện tối'),
            subtitle: const Text('Áp dụng màu tối cho toàn bộ ứng dụng.'),
            value: preferences.dark,
            onChanged: preferences.saving
                ? null
                : (value) => preferences.update(darkMode: value),
          ),
          const SizedBox(height: 24),
          const Text('Xem trước'),
          const SizedBox(height: 8),
          Text(
            'Sự quan tâm bắt đầu từ những điều nhỏ nhất.',
            style: TextStyle(color: AppSettingsColors.text(context)),
          ),
          if (preferences.error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                preferences.error!,
                style: TextStyle(color: AppSettingsColors.error(context)),
              ),
            ),
        ],
      ),
    );
  }
}
