// app_theme.dart — Cấu hình ThemeData sáng, tối và kiểu dáng điều khiển.
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

// Một Theme chung cho cả ba vai trò, không sinh palette cạnh tranh.
/// Lớp AppTheme phục vụ cấu hình ThemeData sáng, tối và kiểu dáng điều khiển.
abstract final class AppTheme {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  static const appBarShape = Border(
    bottom: BorderSide(color: AppColors.appBarDivider),
  );

  /// dark: Tạo ThemeData tối từ token màu, kiểu chữ và điều khiển hiện có.
  static ThemeData get dark {
    final base = light;
    const scheme = ColorScheme.dark(
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkBackground,
      primaryContainer: AppColors.darkPrimaryContainer,
      onPrimaryContainer: AppColors.darkPrimaryStrong,
      secondary: AppColors.darkPrimaryStrong,
      onSecondary: AppColors.darkBackground,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      onSurfaceVariant: AppColors.darkSecondary,
      error: AppColors.darkError,
      onError: AppColors.darkBackground,
      errorContainer: AppColors.darkErrorBackground,
      onErrorContainer: AppColors.darkError,
      outline: AppColors.darkSecondary,
      outlineVariant: AppColors.darkBorder,
      surfaceContainerHighest: AppColors.darkPrimaryContainer,
    );
    return base.copyWith(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      canvasColor: AppColors.darkSurface,
      cardColor: AppColors.darkSurface,
      iconTheme: base.iconTheme.copyWith(color: AppColors.darkSecondary),
      primaryIconTheme: base.primaryIconTheme.copyWith(
        color: AppColors.darkText,
      ),
      hintColor: AppColors.darkSecondary,
      unselectedWidgetColor: AppColors.darkSecondary,
      disabledColor: AppColors.darkSecondary.withValues(alpha: .38),
      textTheme: base.textTheme
          .apply(
            bodyColor: AppColors.darkText,
            displayColor: AppColors.darkText,
          )
          .copyWith(
            bodySmall: base.textTheme.bodySmall?.copyWith(
              color: AppColors.darkSecondary,
            ),
          ),
      focusColor: AppColors.darkPrimaryContainer,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkPrimaryStrong,
        shape: const Border(
          bottom: BorderSide(color: AppColors.darkAppBarDivider),
        ),
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
          color: AppColors.darkPrimaryStrong,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: base.textButtonTheme.style?.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? AppColors.darkSecondary.withValues(alpha: .38)
                : AppColors.darkPrimaryStrong,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? AppColors.darkSecondary.withValues(alpha: .38)
                : AppColors.darkPrimaryStrong,
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.darkPrimaryStrong),
          ),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        fillColor: AppColors.darkSurface,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.darkSecondary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(
            color: AppColors.darkPrimaryStrong,
            width: 2,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.darkBorder),
    );
  }

  /// light: Tạo ThemeData sáng từ token màu, kiểu chữ và điều khiển hiện có.
  static ThemeData get light {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    return ThemeData(
      useMaterial3: true,
      // Android dùng transition không reparent hai nhánh delegated/predictive:
      // tránh subtree inactive khi pop hoặc mở giỏ từ trang đang che shell.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          ...const PageTransitionsTheme().builders,
          if (!kIsWeb)
            TargetPlatform.android: const FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      fontFamily: 'BeVietnamPro',
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.surface,
        primaryContainer: AppColors.primaryLight,
        onPrimaryContainer: AppColors.primaryDark,
        secondary: AppColors.primaryDark,
        onSecondary: AppColors.surface,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textSecondary,
        error: AppColors.error,
        onError: AppColors.surface,
        outline: AppColors.textSecondary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: AppTypography.textTheme,
      focusColor: AppColors.primaryLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.appBarBackground,
        foregroundColor: AppColors.appBarForeground,
        surfaceTintColor: AppColors.appBarSurfaceTint,
        scrolledUnderElevation: 0,
        elevation: 0,
        shape: appBarShape,
        toolbarHeight: 72,
        centerTitle: false,
        titleSpacing: 20,
        actionsPadding: EdgeInsets.only(right: 8),
        titleTextStyle: TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 20,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: AppColors.appBarForeground,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.touchTarget,
            AppSpacing.touchTarget,
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          shape: shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          minimumSize: const Size(
            AppSpacing.touchTarget,
            AppSpacing.touchTarget,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.touchTarget,
            AppSpacing.touchTarget,
          ),
          foregroundColor: AppColors.primaryDark,
          side: const BorderSide(color: AppColors.primaryDark),
          padding: const EdgeInsets.all(AppSpacing.md),
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.textSecondary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.primaryDark, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border),
    );
  }
}
