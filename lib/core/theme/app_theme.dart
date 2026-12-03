import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData build({
    required FlatMatePalette palette,
    required bool isBangla,
  }) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;

    final baseTextTheme = Typography.material2021(
      platform: TargetPlatform.android,
    ).black;

    final fallbackFamilies = isBangla
        ? const <String>['Anek Bangla', 'Plus Jakarta Sans', 'Noto Sans Bengali', 'sans-serif']
        : const <String>['Anek Bangla', 'Noto Sans Bengali', 'sans-serif'];

    TextStyle styleWithFont({
      required double fontSize,
      required FontWeight fontWeight,
      required Color color,
      double? height,
      double? letterSpacing,
    }) {
      final raw = isBangla
          ? GoogleFonts.anekBangla(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: color,
              height: height,
              letterSpacing: letterSpacing,
            )
          : GoogleFonts.plusJakartaSans(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: color,
              height: height,
              letterSpacing: letterSpacing,
            );
      return raw.copyWith(fontFamilyFallback: fallbackFamilies);
    }

    final textTheme = baseTextTheme.copyWith(
      displaySmall: styleWithFont(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: palette.primaryText,
        height: 1.2,
        letterSpacing: isBangla ? 0 : -0.6,
      ),
      headlineMedium: styleWithFont(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: palette.primaryText,
        height: 1.25,
        letterSpacing: isBangla ? 0 : -0.4,
      ),
      titleLarge: styleWithFont(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: palette.primaryText,
        height: 1.3,
      ),
      titleMedium: styleWithFont(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: palette.primaryText,
        height: 1.35,
      ),
      titleSmall: styleWithFont(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: palette.primaryText,
        height: 1.35,
      ),
      bodyLarge: styleWithFont(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: palette.primaryText,
        height: 1.45,
      ),
      bodyMedium: styleWithFont(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: palette.primaryText,
        height: 1.45,
      ),
      bodySmall: styleWithFont(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: palette.secondaryText,
        height: 1.4,
      ),
      labelLarge: styleWithFont(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: palette.primaryText,
        height: 1.25,
      ),
      labelMedium: styleWithFont(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: palette.secondaryText,
        height: 1.25,
      ),
      labelSmall: styleWithFont(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: palette.secondaryText,
        height: 1.2,
      ),
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.primaryText,
      onPrimary: palette.onPrimaryInk,
      secondary: palette.secondaryText,
      onSecondary: palette.card,
      error: palette.primaryText,
      onError: palette.onPrimaryInk,
      surface: palette.card,
      onSurface: palette.primaryText,
      surfaceContainerHighest: palette.subtle,
      outline: palette.border,
      outlineVariant: palette.border,
      shadow: Colors.transparent,
      scrim: Colors.black54,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.scaffold,
      canvasColor: palette.scaffold,
      dividerColor: palette.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[palette],
      iconTheme: IconThemeData(
        color: palette.primaryText,
        size: 20,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.scaffold,
        foregroundColor: palette.primaryText,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: styleWithFont(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: palette.primaryText,
          letterSpacing: isBangla ? 0 : -0.4,
        ),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              palette.isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: palette.card,
          systemNavigationBarIconBrightness:
              palette.isDark ? Brightness.light : Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: palette.primaryText,
          foregroundColor: palette.onPrimaryInk,
          disabledBackgroundColor: palette.subtle,
          disabledForegroundColor: palette.secondaryText,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: styleWithFont(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: palette.onPrimaryInk,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.transparent,
          foregroundColor: palette.primaryText,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          minimumSize: const Size(48, 48),
          side: BorderSide(color: palette.border, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: styleWithFont(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: palette.primaryText,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.subtle,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: styleWithFont(
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: palette.secondaryText,
        ),
        labelStyle: styleWithFont(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: palette.secondaryText,
        ),
        errorStyle: styleWithFont(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: palette.primaryText,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.primaryText, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.primaryText, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.primaryText, width: 1.2),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.card,
        modalBackgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.primaryText,
        contentTextStyle: styleWithFont(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: palette.onPrimaryInk,
        ),
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimaryInk;
          }
          return palette.secondaryText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primaryText;
          }
          return palette.subtle;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return palette.border;
        }),
      ),
    );
  }
}
