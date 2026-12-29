import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/core/router.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';

import 'test_support.dart';

const _smallScreen = Size(360, 640);
const _largeTextScale = 1.3;
final _referenceDate = DateTime(2026, 12, 12, 12);
const _referenceYear = 2026;
const _referenceMonth = 12;

Future<void> _pumpRomanianApp(WidgetTester tester) async {
  final data = AppData.seed().copyWith(
    locale: 'ro',
    welcomeSeen: true,
    viewYear: _referenceYear,
    viewMonth: _referenceMonth,
  );
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        clockProvider.overrideWithValue(() => _referenceDate),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Map<String, dynamic> _readArb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((key) => !key.startsWith('@')).toSet();

Set<String> _placeholders(String message) => RegExp(
  r'\{(\w+)[,}]',
).allMatches(message).map((match) => match.group(1)!).toSet();

Map<String, dynamic> _metadata(Map<String, dynamic> arb, String key) =>
    (arb['@$key'] as Map<String, dynamic>?) ?? const {};

Map<String, dynamic> _declaredPlaceholders(
  Map<String, dynamic> arb,
  String key,
) => (_metadata(arb, key)['placeholders'] as Map<String, dynamic>?) ?? const {};

void main() {
  final en = _readArb('en');
  final ro = _readArb('ro');

  group('ARB parity', () {
    test('English and Romanian declare the same message keys', () {
      final enKeys = _messageKeys(en);
      final roKeys = _messageKeys(ro);
      expect(
        enKeys.difference(roKeys),
        isEmpty,
        reason: 'keys missing from app_ro.arb',
      );
      expect(
        roKeys.difference(enKeys),
        isEmpty,
        reason: 'keys missing from app_en.arb',
      );
    });

    test('every message uses the same placeholders in both languages', () {
      for (final key in _messageKeys(en)) {
        final enNames = _placeholders(en[key] as String);
        final roNames = _placeholders(ro[key] as String);
        expect(roNames, enNames, reason: 'placeholders differ for $key');
      }
    });

    test('every message uses exactly the placeholders it declares', () {
      for (final arb in [en, ro]) {
        for (final key in _messageKeys(arb)) {
          expect(
            _placeholders(arb[key] as String),
            _declaredPlaceholders(arb, key).keys.toSet(),
            reason: 'declared placeholders differ from the text of $key',
          );
        }
      }
    });

    test('placeholder types match across languages', () {
      for (final key in _messageKeys(en)) {
        final enTypes = _declaredPlaceholders(
          en,
          key,
        ).map((name, spec) => MapEntry(name, (spec as Map)['type']));
        final roTypes = _declaredPlaceholders(
          ro,
          key,
        ).map((name, spec) => MapEntry(name, (spec as Map)['type']));
        expect(roTypes, enTypes, reason: 'placeholder types differ for $key');
      }
    });

    test('no message is empty', () {
      for (final arb in [en, ro]) {
        for (final key in _messageKeys(arb)) {
          expect((arb[key] as String).trim(), isNotEmpty, reason: key);
        }
      }
    });
  });

  group('Romanian plurals', () {
    final pluralKeys = _messageKeys(
      en,
    ).where((key) => (en[key] as String).contains(', plural,'));

    test('counted messages are ICU plurals in both languages', () {
      expect(pluralKeys, containsAll(['photoCount', 'countdownDays']));
      for (final key in pluralKeys) {
        expect(ro[key], contains(', plural,'), reason: key);
      }
    });

    test('Romanian plurals define one, few and other', () {
      for (final key in pluralKeys) {
        final message = ro[key] as String;
        expect(message, contains('=1{'), reason: key);
        expect(message, contains('few{'), reason: key);
        expect(message, contains('other{'), reason: key);
      }
    });

    test('photo and day counts pick the Romanian form', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('ro'));
      expect(l10n.photoCount(0), '0 fotografii');
      expect(l10n.photoCount(1), '1 fotografie');
      expect(l10n.photoCount(2), '2 fotografii');
      expect(l10n.photoCount(19), '19 fotografii');
      expect(l10n.photoCount(20), '20 de fotografii');
      expect(l10n.photoCount(101), '101 fotografii');
      expect(l10n.countdownDays(0), '0 zile');
      expect(l10n.countdownDays(1), '1 zi');
      expect(l10n.countdownDays(19), '19 zile');
      expect(l10n.countdownDays(3), '3 zile');
      expect(l10n.countdownDays(20), '20 de zile');
      expect(l10n.countdownDays(119), '119 zile');
      expect(l10n.countdownDays(120), '120 de zile');
    });

    test('English counts keep singular and plural', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(l10n.photoCount(1), '1 photo');
      expect(l10n.photoCount(2), '2 photos');
      expect(l10n.countdownDays(1), '1 day');
      expect(l10n.countdownDays(0), '0 days');
    });
  });

  group('layout at 1.3x text scale in Romanian', () {
    const routes = [
      '/',
      '/day/2026-12-12',
      '/memories',
      '/dates',
      '/us',
      '/trash',
      '/journal',
    ];

    for (final route in routes) {
      testWidgets('$route has no overflow on a small screen', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = _smallScreen;
        tester.platformDispatcher.textScaleFactorTestValue = _largeTextScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await _pumpRomanianApp(tester);
        ProviderScope.containerOf(
          tester.element(find.byType(LovelyApp)),
        ).read(routerProvider).go(route);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Romanian dates', () {
    testWidgets('calendar shows the Romanian month and weekdays', (
      tester,
    ) async {
      await _pumpRomanianApp(tester);

      expect(find.text('Decembrie 2026'), findsOneWidget);
      expect(find.text('Lun.'), findsOneWidget);
      expect(find.text('Dum.'), findsOneWidget);
    });
  });
}
