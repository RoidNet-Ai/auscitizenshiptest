import 'dart:math';

import 'package:aus_citizenship_test/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _lum(Color c) {
  double f(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double ratio(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  for (final b in Brightness.values) {
    test('WCAG AA text pairs in $b', () {
      final cs = AppTheme.build(b, arabic: false).colorScheme;
      final pairs = <String, (Color, Color)>{
        'body': (cs.onSurface, cs.surface),
        'body on card': (cs.onSurface, cs.surfaceContainerLow),
        'muted on surface': (cs.onSurfaceVariant, cs.surface),
        'muted on card': (cs.onSurfaceVariant, cs.surfaceContainerLow),
        'primary text on surface': (cs.primary, cs.surface),
        'on primary': (cs.onPrimary, cs.primary),
        'on primary container': (cs.onPrimaryContainer, cs.primaryContainer),
        'on gold': (cs.onSecondaryContainer, cs.secondaryContainer),
        'secondary on surface': (cs.secondary, cs.surface),
        'error on surface': (cs.error, cs.surface),
        'on container': (cs.onSurface, cs.surfaceContainer),
      };
      pairs.forEach((name, p) {
        expect(ratio(p.$1, p.$2), greaterThanOrEqualTo(4.5), reason: name);
      });
      final good = b == Brightness.dark ? AppColors.goodDark : AppColors.goodLight;
      final bad = b == Brightness.dark ? AppColors.badDark : AppColors.badLight;
      expect(ratio(good, cs.surfaceContainer), greaterThanOrEqualTo(4.5));
      expect(ratio(bad, cs.surfaceContainer), greaterThanOrEqualTo(4.5));
    });
  }

  test('hero on teal', () {
    expect(ratio(Colors.white, AppColors.teal), greaterThanOrEqualTo(4.5));
    expect(ratio(AppColors.goldText, AppColors.teal), greaterThanOrEqualTo(4.5));
  });
}
