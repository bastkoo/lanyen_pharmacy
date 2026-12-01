import 'package:flutter/material.dart';

import '../../core/theme/app_preferences.dart';
import '../../core/theme/app_colors.dart';

class AppSettingsColors {
  AppSettingsColors._();
  // Nền trang cài đặt.
  static const background = AppColors.background;
  // Nền thanh tiêu đề.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ và nút trở về của thanh tiêu đề.
  static const headerForeground = AppColors.appBarForeground;
  // Tiêu đề lời dẫn đầu trang.
  static const introTitle = AppColors.textPrimary;
  // Mô tả ngắn đầu trang.
  static const introBody = AppColors.textSecondary;
  // Biểu tượng hiển thị phía trên lời dẫn.
  static const introIcon = AppColors.primaryDark;
  // Nền biểu tượng hiển thị.
  static const introIconBackground = AppColors.primaryLight;
  // Tiêu đề từng nhóm lựa chọn.
  static const sectionTitle = AppColors.textPrimary;
  // Hướng dẫn chọn cỡ chữ.
  static const sectionBody = AppColors.textSecondary;
  // Nền ô cỡ chữ chưa chọn.
  static const choiceBackground = AppColors.surface;
  // Nền ô cỡ chữ đang chọn.
  static const choiceSelectedBackground = AppColors.primaryLight;
  // Viền ô cỡ chữ chưa chọn.
  static const choiceBorder = AppColors.textSecondary;
  // Viền và dấu xác nhận cỡ chữ đang chọn.
  static const choiceSelectedBorder = AppColors.primaryDark;
  // Nhãn cỡ chữ chưa chọn.
  static const choiceText = AppColors.textPrimary;
  // Nhãn cỡ chữ đang chọn.
  static const choiceSelectedText = AppColors.primaryDark;
  // Mẫu Aa trong từng ô cỡ chữ.
  static const choiceExample = AppColors.primaryDark;
  // Nền nhóm chọn chế độ tối.
  static const modeBackground = AppColors.surface;
  // Viền nhóm chọn chế độ tối.
  static const modeBorder = AppColors.border;
  // Nền biểu tượng mặt trăng hoặc mặt trời.
  static const modeIconBackground = AppColors.primaryLight;
  // Biểu tượng chế độ hiển thị.
  static const modeIcon = AppColors.primaryDark;
  // Tên chế độ tối.
  static const modeTitle = AppColors.textPrimary;
  // Trạng thái hiện tại của chế độ tối.
  static const modeBody = AppColors.textSecondary;
  // Nền mẫu xem trước.
  static const previewBackground = AppColors.primaryLight;
  // Viền mẫu xem trước.
  static const previewBorder = AppColors.border;
  // Tên nhà thuốc trên mẫu xem trước.
  static const previewBrand = AppColors.primaryDark;
  // Thông điệp chính trên mẫu xem trước.
  static const previewTitle = AppColors.textPrimary;
  // Nội dung đọc thử trên mẫu xem trước.
  static const previewBody = AppColors.textSecondary;
  // Biểu tượng lưu cài đặt trên thiết bị.
  static const footerIcon = AppColors.textSecondary;
  // Ghi chú phạm vi áp dụng cài đặt.
  static const footerText = AppColors.textSecondary;
  // Thông báo lỗi lưu cài đặt.
  static const error = AppColors.error;
  // Màu trạng thái khi đang lưu, giữ màu SDK của Theme hiện tại.
  static Color disabled(BuildContext context) =>
      Theme.of(context).disabledColor;
  // Màu nút công tắc do Theme/SDK xử lý đủ các trạng thái tương tác.
  static WidgetStateProperty<Color?>? switchThumb(BuildContext context) =>
      Theme.of(context).switchTheme.thumbColor;
  // Màu rãnh công tắc theo trạng thái Theme/SDK.
  static WidgetStateProperty<Color?>? switchTrack(BuildContext context) =>
      Theme.of(context).switchTheme.trackColor;
}

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferencesScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.resolve(context, AppSettingsColors.background),
      appBar: AppBar(
        title: const Text('Cài đặt ứng dụng'),
        backgroundColor: AppColors.resolveHeader(
          context,
          AppSettingsColors.headerBackground,
        ),
        foregroundColor: AppColors.resolveHeader(
          context,
          AppSettingsColors.headerForeground,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SettingsIntroduction(),
                  const SizedBox(height: 32),
                  const _SettingsHeading('Cỡ chữ'),
                  const SizedBox(height: 6),
                  Text(
                    'Chọn mức chữ dễ đọc với bạn.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.resolve(
                        context,
                        AppSettingsColors.sectionBody,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _TextSizeChoices(preferences: preferences),
                  const SizedBox(height: 10),
                  Text(
                    'Vừa là cỡ chữ mặc định của ứng dụng.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.resolve(
                        context,
                        AppSettingsColors.sectionBody,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const _SettingsHeading('Màu sắc'),
                  const SizedBox(height: 12),
                  _DarkModeChoice(preferences: preferences),
                  const SizedBox(height: 28),
                  const _SettingsHeading('Xem trước'),
                  const SizedBox(height: 12),
                  const _AppearancePreview(),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.devices_outlined,
                        size: 18,
                        color: AppColors.resolve(
                          context,
                          AppSettingsColors.footerIcon,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Áp dụng cho toàn bộ ứng dụng. Tự động lưu trên thiết bị.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: AppColors.resolve(
                              context,
                              AppSettingsColors.footerText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (preferences.saving)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          'Đang lưu lựa chọn…',
                          style: TextStyle(
                            color: AppColors.resolve(
                              context,
                              AppSettingsColors.footerText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (preferences.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          preferences.error!,
                          style: TextStyle(
                            color: AppColors.resolve(
                              context,
                              AppSettingsColors.error,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsIntroduction extends StatelessWidget {
  const _SettingsIntroduction();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.resolve(
            context,
            AppSettingsColors.introIconBackground,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.tune_rounded,
          size: 24,
          color: AppColors.resolve(context, AppSettingsColors.introIcon),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Vừa mắt, theo ý bạn.',
        style: TextStyle(
          fontSize: 24,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: AppColors.resolve(context, AppSettingsColors.introTitle),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Một vài điều chỉnh nhỏ, để mỗi lần ghé Lan Yến đều dễ chịu hơn.',
        style: TextStyle(
          fontSize: 14,
          height: 1.6,
          color: AppColors.resolve(context, AppSettingsColors.introBody),
        ),
      ),
    ],
  );
}

class _SettingsHeading extends StatelessWidget {
  const _SettingsHeading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.resolve(context, AppSettingsColors.sectionTitle),
      ),
    ),
  );
}

class _TextSizeChoices extends StatelessWidget {
  const _TextSizeChoices({required this.preferences});
  final AppPreferences preferences;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final vertical =
          constraints.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(16) > 20;
      final width = vertical
          ? constraints.maxWidth
          : (constraints.maxWidth - 16) / 3;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final size in AppTextSize.values)
            _TextSizeOption(
              size: size,
              width: width,
              vertical: vertical,
              selected: preferences.textSize == size,
              enabled: !preferences.saving,
              onSelected: () => preferences.update(size: size),
            ),
        ],
      );
    },
  );
}

class _TextSizeOption extends StatelessWidget {
  const _TextSizeOption({
    required this.size,
    required this.width,
    required this.vertical,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });
  final AppTextSize size;
  final double width;
  final bool vertical, selected, enabled;
  final VoidCallback onSelected;
  @override
  Widget build(BuildContext context) {
    final example = ExcludeSemantics(
      child: Text(
        'Aa',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 24 * size.factor,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: enabled
              ? AppColors.resolve(context, AppSettingsColors.choiceExample)
              : AppSettingsColors.disabled(context),
        ),
      ),
    );
    final label = Text(
      size.label,
      textAlign: vertical ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: enabled
            ? AppColors.resolve(
                context,
                selected
                    ? AppSettingsColors.choiceSelectedText
                    : AppSettingsColors.choiceText,
              )
            : AppSettingsColors.disabled(context),
      ),
    );
    return SizedBox(
      width: width,
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        onSelected: enabled ? (_) => onSelected() : null,
        backgroundColor: AppColors.resolve(
          context,
          AppSettingsColors.choiceBackground,
        ),
        selectedColor: AppColors.resolve(
          context,
          AppSettingsColors.choiceSelectedBackground,
        ),
        side: BorderSide(
          width: selected ? 1.5 : 1,
          color: AppColors.resolve(
            context,
            selected
                ? AppSettingsColors.choiceSelectedBorder
                : AppSettingsColors.choiceBorder,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(12),
        labelPadding: EdgeInsets.zero,
        label: SizedBox(
          width: width - 28,
          child: vertical
              ? Row(
                  children: [
                    SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(40),
                      child: example,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: label),
                    if (selected)
                      ExcludeSemantics(
                        child: Icon(
                          Icons.check_circle_outline,
                          size: 22,
                          color: AppColors.resolve(
                            context,
                            AppSettingsColors.choiceSelectedBorder,
                          ),
                        ),
                      ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(40),
                      child: Center(child: example),
                    ),
                    const SizedBox(height: 8),
                    label,
                  ],
                ),
        ),
      ),
    );
  }
}

class _DarkModeChoice extends StatelessWidget {
  const _DarkModeChoice({required this.preferences});
  final AppPreferences preferences;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.resolve(context, AppSettingsColors.modeBackground),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: AppColors.resolve(context, AppSettingsColors.modeBorder),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      secondary: MediaQuery.textScalerOf(context).scale(16) > 24
          ? null
          : Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.resolve(
                  context,
                  AppSettingsColors.modeIconBackground,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                preferences.dark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                color: AppColors.resolve(context, AppSettingsColors.modeIcon),
              ),
            ),
      title: Text(
        'Giao diện tối',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: AppColors.resolve(context, AppSettingsColors.modeTitle),
        ),
      ),
      subtitle: Text(
        preferences.dark
            ? 'Đang bật · nền tối dịu mắt'
            : 'Đang tắt · nền sáng quen thuộc',
        style: TextStyle(
          fontSize: 12,
          height: 1.6,
          color: AppColors.resolve(context, AppSettingsColors.modeBody),
        ),
      ),
      thumbColor: AppSettingsColors.switchThumb(context),
      trackColor: AppSettingsColors.switchTrack(context),
      value: preferences.dark,
      onChanged: preferences.saving
          ? null
          : (value) => preferences.update(darkMode: value),
    ),
  );
}

class _AppearancePreview extends StatelessWidget {
  const _AppearancePreview();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.resolve(context, AppSettingsColors.previewBackground),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: AppColors.resolve(context, AppSettingsColors.previewBorder),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LAN YẾN PHARMACY',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
            color: AppColors.resolve(context, AppSettingsColors.previewBrand),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Chút quan tâm. Thêm an tâm.',
          style: TextStyle(
            fontSize: 20,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: AppColors.resolve(context, AppSettingsColors.previewTitle),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Đây là cách nội dung hiển thị với lựa chọn của bạn.',
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            color: AppColors.resolve(context, AppSettingsColors.previewBody),
          ),
        ),
      ],
    ),
  );
}
