import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/theme.dart';
import 'package:lovely_app/data/app_state.dart';

import 'test_support.dart';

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

  double contrast(Color a, Color b) {
    final high = max(a.computeLuminance(), b.computeLuminance());
    final low = min(a.computeLuminance(), b.computeLuminance());
    return (high + 0.05) / (low + 0.05);
  }

  for (final accent in AccentColor.values) {
    test('the ${accent.name} accent keeps text readable', () {
      for (final theme in [AppTheme.light(accent), AppTheme.dark(accent)]) {
        final scheme = theme.colorScheme;
        for (final (text, background) in [
          (scheme.onPrimary, scheme.primary),
          (scheme.onPrimaryContainer, scheme.primaryContainer),
          (scheme.primary, scheme.surface),
          (scheme.primary, theme.scaffoldBackgroundColor),
        ]) {
          expect(contrast(text, background), greaterThanOrEqualTo(4.5));
        }
      }
    });
  }

  test('an unknown saved accent falls back to rose', () async {
    expect(
      readAccent(await mockPreferences({accentKey: 'teal'})),
      AccentColor.rose,
    );
  });

  test('the chosen accent is saved for the next start', () async {
    final preferences = await mockPreferences();
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(accentProvider.notifier).set(AccentColor.forest);

    expect(container.read(accentProvider), AccentColor.forest);
    expect(readAccent(preferences), AccentColor.forest);
  });
}
