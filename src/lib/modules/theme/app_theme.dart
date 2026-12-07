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
  /// Brand red from the app logo - the whole palette is derived from it.
  static const brandRed = Color(0xFFF22727);

  static ThemeData light() => _build(Brightness.light, AppColors.light);

  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors appColors) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: brandRed,
        brightness: brightness,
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
