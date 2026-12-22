import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';

double _contrast(Color a, Color b) {
  final lighter = max(a.computeLuminance(), b.computeLuminance());
  final darker = min(a.computeLuminance(), b.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('screens, forms and dialogs are white in the light theme', () {
    final colors = AppTheme.light().colorScheme;
    expect(colors.surface, Colors.white);
    expect(colors.surfaceContainerLow, Colors.white);
    expect(colors.surfaceContainerHigh, Colors.white);
  });

  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    final colors = theme.colorScheme;

    test('${theme.brightness.name} surfaces have no tint', () {
      for (final surface in [
        colors.surface,
        colors.surfaceContainerLow,
        colors.surfaceContainer,
        colors.surfaceContainerHigh,
        colors.surfaceContainerHighest,
      ]) {
        expect(surface.r, surface.g);
        expect(surface.g, surface.b);
      }
    });

    test('${theme.brightness.name} texts are readable (WCAG AA)', () {
      for (final surface in [colors.surface, colors.surfaceContainerHigh]) {
        for (final text in [
          colors.onSurface,
          colors.onSurfaceVariant,
          colors.primary,
          colors.error,
        ]) {
          expect(_contrast(text, surface), greaterThanOrEqualTo(4.5));
        }
      }
      expect(
        _contrast(colors.onSecondaryContainer, colors.secondaryContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(colors.onPrimary, colors.primary),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
