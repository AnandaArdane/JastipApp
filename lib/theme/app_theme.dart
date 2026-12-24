import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Tema Material yang dikunci ke token mockup v1, supaya tampilan sama
/// persis di Android dan iOS (tanpa efek ripple/overscroll khas platform).
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.ink,
    onPrimary: Colors.white,
    secondary: AppColors.brand,
    onSecondary: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    outline: AppColors.line,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.surface,
    fontFamily: AppFonts.ui,
    platform: TargetPlatform.iOS,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dividerColor: AppColors.line,
    textTheme: TextTheme(
      titleMedium: AppText.title,
      bodyMedium: AppText.body,
      bodySmall: AppText.bodySecondary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.tag,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x6,
        vertical: 10,
      ),
      hintStyle: ui(14.5, color: AppColors.hint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: const BorderSide(color: AppColors.ink, width: 1.5),
      ),
    ),
  );
}
