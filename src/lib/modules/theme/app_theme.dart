import 'package:material_ui/material_ui.dart';

/// Colors the Material color scheme has no role for.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brand,
    required this.onBrand,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.onSuccess,
  });

  /// Brand red from the logo - main "add" actions.
  final Color brand;
  final Color onBrand;

  /// Secondary quick actions (quick search).
  final Color accent;
  final Color onAccent;

  /// Confirmations (saved, downloaded, server can be started).
  final Color success;
  final Color onSuccess;

  static const light = AppColors(
    brand: AppTheme.brandRed,
    onBrand: Colors.white,
    accent: Color(0xFFEF6C00),
    onAccent: Colors.white,
    success: Color(0xFF2E7D32),
    onSuccess: Colors.white,
  );

  static const dark = AppColors(
    brand: AppTheme.brandRed,
    onBrand: Colors.white,
    accent: Color(0xFFFFA726),
    onAccent: Colors.black,
    success: Color(0xFF66BB6A),
    onSuccess: Colors.black,
  );

  /// The app colors of the current theme. Falls back to the defaults for a
  /// theme built without [AppTheme] (e.g. in widget tests).
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppColors copyWith({
    Color? brand,
    Color? onBrand,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? onSuccess,
  }) {
    return AppColors(
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      brand: Color.lerp(brand, other.brand, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
    );
  }
}

abstract final class AppTheme {
  /// Brand red from the app logo - the accents come from it, the surfaces
  /// stay neutral (see [_lightScheme] and [_darkScheme]).
  static const brandRed = Color(0xFFF22727);

  static ThemeData light() => _build(_lightScheme, AppColors.light);

  static ThemeData dark() => _build(_darkScheme, AppColors.dark);

  /// White and red. A scheme taken from the seed alone tints every surface,
  /// which turned forms and dialogs cream.
  static final _lightScheme =
      ColorScheme.fromSeed(
        seedColor: brandRed,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        // The logo red a shade darker - readable as small text on white.
        primary: const Color(0xFFD71920),
        onPrimary: Colors.white,
        secondaryContainer: const Color(0xFFFFE1DF),
        onSecondaryContainer: const Color(0xFF8C0F14),
        surface: Colors.white,
        surfaceDim: const Color(0xFFE0E0E0),
        surfaceBright: Colors.white,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: const Color(0xFFF5F5F5),
        surfaceContainerHigh: Colors.white,
        surfaceContainerHighest: const Color(0xFFEEEEEE),
        onSurface: const Color(0xFF1B1B1B),
        onSurfaceVariant: const Color(0xFF4A4A4A),
        outline: const Color(0xFF757575),
        outlineVariant: const Color(0xFFD6D6D6),
        surfaceTint: Colors.transparent,
      );

  static final _darkScheme =
      ColorScheme.fromSeed(
        seedColor: brandRed,
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        // The logo red lightened - readable as small text on dark gray.
        primary: const Color(0xFFFF6B66),
        onPrimary: Colors.black,
        secondaryContainer: const Color(0xFF5C1A1C),
        onSecondaryContainer: const Color(0xFFFFDAD7),
        surface: const Color(0xFF121212),
        surfaceDim: const Color(0xFF121212),
        surfaceBright: const Color(0xFF383838),
        surfaceContainerLowest: const Color(0xFF0D0D0D),
        surfaceContainerLow: const Color(0xFF1B1B1B),
        surfaceContainer: const Color(0xFF202020),
        surfaceContainerHigh: const Color(0xFF272727),
        surfaceContainerHighest: const Color(0xFF323232),
        onSurface: const Color(0xFFECECEC),
        onSurfaceVariant: const Color(0xFFC6C6C6),
        outline: const Color(0xFF8E8E8E),
        outlineVariant: const Color(0xFF424242),
        surfaceTint: Colors.transparent,
      );

  static ThemeData _build(ColorScheme colorScheme, AppColors appColors) {
    return ThemeData(
      colorScheme: colorScheme,
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerHigh,
      ),
      textTheme: _textTheme,
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: appColors.brand,
        foregroundColor: appColors.onBrand,
      ),
      extensions: [appColors],
    );
  }

  static const _textTheme = TextTheme(
    headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w400),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
    bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
  );
}
