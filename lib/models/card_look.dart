import 'package:flutter/material.dart';

/// Named card fills. [theme] keeps the current accent glass.
enum CardTint {
  theme,
  mist,
  cream,
  dusk;

  String get storageName => name;

  String get displayName => switch (this) {
        CardTint.theme => 'Theme',
        CardTint.mist => 'Mist',
        CardTint.cream => 'Cream',
        CardTint.dusk => 'Dusk',
      };

  /// Swatch shown in Settings. Theme uses the live primary color.
  Color swatch(ColorScheme scheme) => switch (this) {
        CardTint.theme => scheme.primary,
        CardTint.mist => const Color(0xFFD5E4EA),
        CardTint.cream => const Color(0xFFFFF8F1),
        CardTint.dusk => const Color(0xFF1A1730),
      };

  Color ink(ColorScheme scheme) => switch (this) {
        CardTint.theme => scheme.onPrimaryContainer,
        CardTint.mist || CardTint.cream => const Color(0xFF1A1730),
        CardTint.dusk => const Color(0xFFFFF8F1),
      };

  Color labelInk(ColorScheme scheme) => switch (this) {
        CardTint.theme => scheme.onSurface,
        CardTint.mist || CardTint.cream => const Color(0xFF1A1730),
        CardTint.dusk => const Color(0xFFFFF8F1),
      };

  /// Opaque paper for the share image. Theme keeps the existing cream card.
  Color get sharePaper => switch (this) {
        CardTint.theme || CardTint.cream => const Color(0xFFFFF8F1),
        CardTint.mist => const Color(0xFFE7F1F4),
        CardTint.dusk => const Color(0xFF1A1730),
      };

  Color get shareInk => switch (this) {
        CardTint.dusk => const Color(0xFFFFF8F1),
        _ => const Color(0xFF1A1730),
      };

  Color get shareMuted => switch (this) {
        CardTint.dusk => const Color(0xFFC8C2D6),
        _ => const Color(0xFF5C5670),
      };

  LinearGradient cardGradient(ColorScheme scheme, double fill) {
    final alpha = fill.clamp(0.18, 1.0);
    return switch (this) {
      CardTint.theme => LinearGradient(
          colors: [
            scheme.surface.withValues(alpha: alpha),
            scheme.primaryContainer.withValues(
              alpha: (alpha * 0.92).clamp(0.18, 1.0),
            ),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      CardTint.mist => LinearGradient(
          colors: [
            const Color(0xFFE7F1F4).withValues(alpha: alpha),
            const Color(0xFFD5E4EA).withValues(alpha: alpha),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      CardTint.cream => LinearGradient(
          colors: [
            const Color(0xFFFFF8F1).withValues(alpha: alpha),
            const Color(0xFFF3E6D4).withValues(alpha: alpha),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      CardTint.dusk => LinearGradient(
          colors: [
            const Color(0xFF2A2540).withValues(alpha: alpha),
            const Color(0xFF1A1730).withValues(alpha: alpha),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
    };
  }

  static CardTint fromStorage(String? raw) {
    if (raw == null || raw.isEmpty) return CardTint.theme;
    for (final value in CardTint.values) {
      if (value.name == raw) return value;
    }
    return CardTint.theme;
  }
}

/// Preferred affirmation size. The card still shrinks to fit.
enum CardTextSize {
  small,
  standard,
  large;

  String get storageName => name;

  String get displayName => switch (this) {
        CardTextSize.small => 'Small',
        CardTextSize.standard => 'Default',
        CardTextSize.large => 'Large',
      };

  double get maxFontSize => switch (this) {
        CardTextSize.small => 20,
        CardTextSize.standard => 24,
        CardTextSize.large => 28,
      };

  static CardTextSize fromStorage(String? raw) {
    if (raw == null || raw.isEmpty) return CardTextSize.standard;
    for (final value in CardTextSize.values) {
      if (value.name == raw) return value;
    }
    return CardTextSize.standard;
  }
}
