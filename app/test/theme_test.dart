import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/theme.dart';

void main() {
  test('switching between light and dark can be animated', () {
    for (final step in [0.25, 0.5, 0.75]) {
      expect(
        () => ThemeData.lerp(AppTheme.light(), AppTheme.dark(), step),
        returnsNormally,
      );
      expect(
        () => ThemeData.lerp(AppTheme.dark(), AppTheme.light(), step),
        returnsNormally,
      );
    }
  });
}
