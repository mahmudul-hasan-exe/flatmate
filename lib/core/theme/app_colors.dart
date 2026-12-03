import 'package:flutter/material.dart';

/// Strict Clean Monochrome Editorial & Bento Minimal surface and text tokens.
@immutable
class FlatMatePalette extends ThemeExtension<FlatMatePalette> {
  final Color scaffold;
  final Color card;
  final Color subtle;
  final Color border;
  final Color primaryText;
  final Color secondaryText;
  final Color onPrimaryInk;
  final bool isDark;

  const FlatMatePalette({
    required this.scaffold,
    required this.card,
    required this.subtle,
    required this.border,
    required this.primaryText,
    required this.secondaryText,
    required this.onPrimaryInk,
    required this.isDark,
  });

  /// Light Mode (Default)
  static const FlatMatePalette light = FlatMatePalette(
    scaffold: Color(0xFFFAFAFA),
    card: Color(0xFFFFFFFF),
    subtle: Color(0xFFF3F4F6),
    border: Color(0xFFE5E7EB),
    primaryText: Color(0xFF111827),
    secondaryText: Color(0xFF6B7280),
    onPrimaryInk: Color(0xFFFFFFFF),
    isDark: false,
  );

  /// Dark Mode
  static const FlatMatePalette dark = FlatMatePalette(
    scaffold: Color(0xFF0F1115),
    card: Color(0xFF171A21),
    subtle: Color(0xFF212630),
    border: Color(0xFF282E3A),
    primaryText: Color(0xFFF9FAFB),
    secondaryText: Color(0xFF9CA3AF),
    onPrimaryInk: Color(0xFF0F1115),
    isDark: true,
  );

  @override
  FlatMatePalette copyWith({
    Color? scaffold,
    Color? card,
    Color? subtle,
    Color? border,
    Color? primaryText,
    Color? secondaryText,
    Color? onPrimaryInk,
    bool? isDark,
  }) {
    return FlatMatePalette(
      scaffold: scaffold ?? this.scaffold,
      card: card ?? this.card,
      subtle: subtle ?? this.subtle,
      border: border ?? this.border,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      onPrimaryInk: onPrimaryInk ?? this.onPrimaryInk,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  FlatMatePalette lerp(ThemeExtension<FlatMatePalette>? other, double t) {
    if (other is! FlatMatePalette) return this;
    return FlatMatePalette(
      scaffold: Color.lerp(scaffold, other.scaffold, t)!,
      card: Color.lerp(card, other.card, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      onPrimaryInk: Color.lerp(onPrimaryInk, other.onPrimaryInk, t)!,
      isDark: t >= 0.5 ? other.isDark : isDark,
    );
  }
}

extension FlatMateThemeX on BuildContext {
  FlatMatePalette get palette =>
      Theme.of(this).extension<FlatMatePalette>() ?? FlatMatePalette.light;
}
