import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const overlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  );
  static const padding = 20.0;
  static const gap = 12.0;
  static const title = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: AppColors.text,
  );
  static const heading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.text,
  );
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.secondary,
  );
  static const card = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(20)),
    side: BorderSide(color: AppColors.border),
  );
  static OutlineInputBorder _input([Color? color]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: color == null
        ? BorderSide.none
        : BorderSide(color: color, width: 1.5),
  );

  static ThemeData create({required bool useCabinet}) {
    final theme = ThemeData(
      useMaterial3: true,
      fontFamily: useCabinet ? 'Cabinet Grotesk' : null,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.teal).copyWith(
        primary: AppColors.teal,
        onPrimary: AppColors.surface,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.secondary,
        error: AppColors.failed,
      ),
      textTheme: const TextTheme(
        bodyMedium: body,
        bodyLarge: body,
        titleLarge: title,
        titleMedium: heading,
        labelMedium: label,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        shape: card,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.neutral,
        enabledBorder: _input(),
        focusedBorder: _input(AppColors.teal),
        errorBorder: _input(AppColors.failed),
        focusedErrorBorder: _input(AppColors.failed),
        counterStyle: label,
        hintStyle: body.copyWith(color: AppColors.secondary),
      ),
    );
    final button = theme.textTheme.labelLarge!.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );
    return theme.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          shape: const StadiumBorder(),
          textStyle: button,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.teal,
        foregroundColor: AppColors.surface,
        shape: const StadiumBorder(),
        extendedTextStyle: button,
        elevation: 2,
      ),
    );
  }
}
