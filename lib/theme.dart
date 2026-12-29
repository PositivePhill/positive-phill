import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:positive_phill/models/accent_preset.dart';

class AppSpacing {
  // Spacing values
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  // Edge insets shortcuts
  static const EdgeInsets paddingXs = EdgeInsets.all(xs);
  static const EdgeInsets paddingSm = EdgeInsets.all(sm);
  static const EdgeInsets paddingMd = EdgeInsets.all(md);
  static const EdgeInsets paddingLg = EdgeInsets.all(lg);
  static const EdgeInsets paddingXl = EdgeInsets.all(xl);

  // Horizontal padding
  static const EdgeInsets horizontalXs = EdgeInsets.symmetric(horizontal: xs);
  static const EdgeInsets horizontalSm = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets horizontalMd = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets horizontalXl = EdgeInsets.symmetric(horizontal: xl);

  // Vertical padding
  static const EdgeInsets verticalXs = EdgeInsets.symmetric(vertical: xs);
  static const EdgeInsets verticalSm = EdgeInsets.symmetric(vertical: sm);
  static const EdgeInsets verticalMd = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets verticalLg = EdgeInsets.symmetric(vertical: lg);
  static const EdgeInsets verticalXl = EdgeInsets.symmetric(vertical: xl);
}

/// Centered content lane used by Home and Daily Session.
double appContentLane(double width) {
  if (width < 600) return width;
  if (width < 1024) return 560;
  return 620;
}

/// Border radius constants for consistent rounded corners
class AppRadius {
  static const double sm = 10.0;
  static const double md = 16.0;
  static const double lg = 22.0;
  static const double xl = 28.0;
}

// =============================================================================
// TEXT STYLE EXTENSIONS
// =============================================================================

/// Extension to add text style utilities to BuildContext
/// Access via context.textStyles
extension TextStyleContext on BuildContext {
  TextTheme get textStyles => Theme.of(this).textTheme;
}

/// Helper methods for common text style modifications
extension TextStyleExtensions on TextStyle {
  /// Make text bold
  TextStyle get bold => copyWith(fontWeight: FontWeight.bold);

  /// Make text semi-bold
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);

  /// Make text medium weight
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);

  /// Make text normal weight
  TextStyle get normal => copyWith(fontWeight: FontWeight.w400);

  /// Make text light
  TextStyle get light => copyWith(fontWeight: FontWeight.w300);

  /// Add custom color
  TextStyle withColor(Color color) => copyWith(color: color);

  /// Add custom size
  TextStyle withSize(double size) => copyWith(fontSize: size);
}

// =============================================================================
// COLORS
// =============================================================================

/// Bright 2027 light palette: cream surfaces, clearer lavender, mint accents.
class LightModeColors {
  static const lightPrimary = Color(0xFF6F5CFF);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFFEDE9FF);
  static const lightOnPrimaryContainer = Color(0xFF24165C);

  static const lightSecondary = Color(0xFF1FB8AE);
  static const lightOnSecondary = Color(0xFFFFFFFF);

  static const lightTertiary = Color(0xFFFF9F6B);
  static const lightOnTertiary = Color(0xFF3D2200);

  static const lightError = Color(0xFFE85D75);
  static const lightOnError = Color(0xFFFFFFFF);
  static const lightErrorContainer = Color(0xFFFFE4E8);
  static const lightOnErrorContainer = Color(0xFF5C1520);

  static const lightSurface = Color(0xFFFFFFFF);
  static const lightOnSurface = Color(0xFF1A1730);
  static const lightBackground = Color(0xFFFFF8F1);
  static const lightSurfaceVariant = Color(0xFFF6F1FF);
  static const lightOnSurfaceVariant = Color(0xFF4A4560);

  static const lightOutline = Color(0xFFD5CEE0);
  static const lightShadow = Color(0xFF000000);
  static const lightInversePrimary = Color(0xFFD4CBFF);
}

/// Lifted dark palette so night mode stays readable without looking muddy.
class DarkModeColors {
  static const darkPrimary = Color(0xFFD4CBFF);
  static const darkOnPrimary = Color(0xFF24165C);
  static const darkPrimaryContainer = Color(0xFF4C3F86);
  static const darkOnPrimaryContainer = Color(0xFFF0ECFF);

  static const darkSecondary = Color(0xFF7EE8DF);
  static const darkOnSecondary = Color(0xFF003734);

  static const darkTertiary = Color(0xFFFFC9A3);
  static const darkOnTertiary = Color(0xFF3D2200);

  static const darkError = Color(0xFFFFB4AB);
  static const darkOnError = Color(0xFF690005);
  static const darkErrorContainer = Color(0xFF93000A);
  static const darkOnErrorContainer = Color(0xFFFFDAD6);

  static const darkSurface = Color(0xFF24222C);
  static const darkOnSurface = Color(0xFFF3EEF6);
  static const darkSurfaceVariant = Color(0xFF322F3A);
  static const darkOnSurfaceVariant = Color(0xFFD4CEDA);

  static const darkOutline = Color(0xFF9A94A3);
  static const darkShadow = Color(0xFF000000);
  static const darkInversePrimary = Color(0xFF6F5CFF);
}

/// Font size constants
class FontSizes {
  static const double displayLarge = 57.0;
  static const double displayMedium = 45.0;
  static const double displaySmall = 36.0;
  static const double headlineLarge = 32.0;
  static const double headlineMedium = 28.0;
  static const double headlineSmall = 24.0;
  static const double titleLarge = 22.0;
  static const double titleMedium = 16.0;
  static const double titleSmall = 14.0;
  static const double labelLarge = 14.0;
  static const double labelMedium = 12.0;
  static const double labelSmall = 11.0;
  static const double bodyLarge = 16.0;
  static const double bodyMedium = 14.0;
  static const double bodySmall = 12.0;
}

// =============================================================================
// THEMES
// =============================================================================

/// Light theme with modern, neutral aesthetic
ThemeData get lightTheme => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.light(
        primary: LightModeColors.lightPrimary,
        onPrimary: LightModeColors.lightOnPrimary,
        primaryContainer: LightModeColors.lightPrimaryContainer,
        onPrimaryContainer: LightModeColors.lightOnPrimaryContainer,
        secondary: LightModeColors.lightSecondary,
        onSecondary: LightModeColors.lightOnSecondary,
        tertiary: LightModeColors.lightTertiary,
        onTertiary: LightModeColors.lightOnTertiary,
        error: LightModeColors.lightError,
        onError: LightModeColors.lightOnError,
        errorContainer: LightModeColors.lightErrorContainer,
        onErrorContainer: LightModeColors.lightOnErrorContainer,
        surface: LightModeColors.lightSurface,
        onSurface: LightModeColors.lightOnSurface,
        surfaceContainerHighest: LightModeColors.lightSurfaceVariant,
        onSurfaceVariant: LightModeColors.lightOnSurfaceVariant,
        outline: LightModeColors.lightOutline,
        shadow: LightModeColors.lightShadow,
        inversePrimary: LightModeColors.lightInversePrimary,
      ),
      brightness: Brightness.light,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      switchTheme: SwitchThemeData(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.focused)) {
            return LightModeColors.lightPrimary.withValues(alpha: 0.10);
          }
          return Colors.transparent;
        }),
        splashRadius: 0,
      ),
      scaffoldBackgroundColor: LightModeColors.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: LightModeColors.lightOnSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: LightModeColors.lightOutline.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      textTheme: _buildTextTheme(Brightness.light),
    );

/// Dark theme with good contrast and readability
ThemeData get darkTheme => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.dark(
        primary: DarkModeColors.darkPrimary,
        onPrimary: DarkModeColors.darkOnPrimary,
        primaryContainer: DarkModeColors.darkPrimaryContainer,
        onPrimaryContainer: DarkModeColors.darkOnPrimaryContainer,
        secondary: DarkModeColors.darkSecondary,
        onSecondary: DarkModeColors.darkOnSecondary,
        tertiary: DarkModeColors.darkTertiary,
        onTertiary: DarkModeColors.darkOnTertiary,
        error: DarkModeColors.darkError,
        onError: DarkModeColors.darkOnError,
        errorContainer: DarkModeColors.darkErrorContainer,
        onErrorContainer: DarkModeColors.darkOnErrorContainer,
        surface: DarkModeColors.darkSurface,
        onSurface: DarkModeColors.darkOnSurface,
        surfaceContainerHighest: DarkModeColors.darkSurfaceVariant,
        onSurfaceVariant: DarkModeColors.darkOnSurfaceVariant,
        outline: DarkModeColors.darkOutline,
        shadow: DarkModeColors.darkShadow,
        inversePrimary: DarkModeColors.darkInversePrimary,
      ),
      brightness: Brightness.dark,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      switchTheme: SwitchThemeData(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.focused)) {
            return DarkModeColors.darkPrimary.withValues(alpha: 0.12);
          }
          return Colors.transparent;
        }),
        splashRadius: 0,
      ),
      scaffoldBackgroundColor: DarkModeColors.darkSurface,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: DarkModeColors.darkOnSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: DarkModeColors.darkOutline.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      textTheme: _buildTextTheme(Brightness.dark),
    );

/// Hybrid accent: surfaces, error, outlines stay from v1.0 [base]; primary rails from seed.
ColorScheme colorSchemeWithAccent(
  ColorScheme base,
  AccentPreset accent,
  Brightness brightness,
) {
  if (accent == AccentPreset.lavender) return base;
  final seeded =
      ColorScheme.fromSeed(seedColor: accent.seedColor, brightness: brightness);
  return base.copyWith(
    primary: seeded.primary,
    onPrimary: seeded.onPrimary,
    primaryContainer: seeded.primaryContainer,
    onPrimaryContainer: seeded.onPrimaryContainer,
    secondary: seeded.secondary,
    onSecondary: seeded.onSecondary,
    secondaryContainer: seeded.secondaryContainer,
    onSecondaryContainer: seeded.onSecondaryContainer,
    tertiary: seeded.tertiary,
    onTertiary: seeded.onTertiary,
    tertiaryContainer: seeded.tertiaryContainer,
    onTertiaryContainer: seeded.onTertiaryContainer,
    inversePrimary: seeded.inversePrimary,
  );
}

/// Light theme for [accent]. Lavender matches v1.0 [lightTheme] exactly.
ThemeData lightThemeForAccent(AccentPreset accent) {
  final baseScheme = lightTheme.colorScheme;
  final scheme = colorSchemeWithAccent(baseScheme, accent, Brightness.light);
  return lightTheme.copyWith(colorScheme: scheme);
}

/// Dark theme for [accent]. Lavender matches v1.0 [darkTheme] exactly.
ThemeData darkThemeForAccent(AccentPreset accent) {
  final baseScheme = darkTheme.colorScheme;
  final scheme = colorSchemeWithAccent(baseScheme, accent, Brightness.dark);
  return darkTheme.copyWith(colorScheme: scheme);
}

/// Fraunces for quiet headings, Outfit for the rest — same pairing as the landing page.
TextTheme _buildTextTheme(Brightness brightness) {
  TextStyle display(double size, FontWeight weight, {double? spacing}) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: spacing,
      height: 1.15,
    );
  }

  TextStyle body(double size, FontWeight weight, {double? spacing}) {
    return GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: spacing,
    );
  }

  return TextTheme(
    displayLarge:
        display(FontSizes.displayLarge, FontWeight.w500, spacing: -0.4),
    displayMedium: display(FontSizes.displayMedium, FontWeight.w500),
    displaySmall: display(FontSizes.displaySmall, FontWeight.w500),
    headlineLarge:
        display(FontSizes.headlineLarge, FontWeight.w500, spacing: -0.3),
    headlineMedium: display(28, FontWeight.w500, spacing: -0.2),
    headlineSmall: display(FontSizes.headlineSmall, FontWeight.w500),
    titleLarge: display(FontSizes.titleLarge, FontWeight.w500),
    titleMedium: body(FontSizes.titleMedium, FontWeight.w500),
    titleSmall: body(FontSizes.titleSmall, FontWeight.w500),
    labelLarge: body(FontSizes.labelLarge, FontWeight.w500, spacing: 0.1),
    labelMedium: body(FontSizes.labelMedium, FontWeight.w500, spacing: 0.3),
    labelSmall: body(FontSizes.labelSmall, FontWeight.w500, spacing: 0.4),
    bodyLarge: body(FontSizes.bodyLarge, FontWeight.w400, spacing: 0.1),
    bodyMedium: body(FontSizes.bodyMedium, FontWeight.w400, spacing: 0.15),
    bodySmall: body(FontSizes.bodySmall, FontWeight.w400, spacing: 0.2),
  );
}
