import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lovely_app/core/app_update.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/l10n/app_localizations_en.dart';
import 'package:lovely_app/l10n/app_localizations_ro.dart';
import 'package:lovely_app/ui/update_notice.dart';
import 'package:lovely_app/ui/us_cards.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _l10n = AppLocalizationsEn();
final _page = Uri.parse('https://example.com/releases');

class _Harness {
  var now = DateTime(2027, 1, 1, 12);
  var tag = 'v1.1.0';
  var body = '';
  var status = 200;
  var requests = 0;
  var opens = true;
  var throwsOnOpen = false;
  var releaseVersion = '';
  var pubspecVersion = '1.0.0+1';
  var enabled = true;
  Locale locale = const Locale('en');
  final opened = <Uri>[];

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          clockProvider.overrideWithValue(() => now),
          appVersionProvider.overrideWith((ref) => pubspecVersion),
          updateConfigProvider.overrideWithValue(
            enabled
                ? UpdateConfig(
                    feedUrl: Uri.parse('https://api.example.com/latest'),
                    pageUrl: _page,
                    releaseVersion: releaseVersion,
                  )
                : null,
          ),
          updateClientProvider.overrideWithValue(
            MockClient((_) async {
              requests++;
              return http.Response(
                jsonEncode({'tag_name': tag, 'body': body}),
                status,
              );
            }),
          ),
          updateLauncherProvider.overrideWithValue((uri) async {
            if (throwsOnOpen) throw PlatformException(code: 'no-browser');
            opened.add(uri);
            return opens;
          }),
        ],
        child: MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => UpdateNotice(child: child!),
          home: const Scaffold(body: Text('home')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _resume(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final notice = find.text(_l10n.updateAvailable('1.1.0'));

  testWidgets('a newer release is announced and opens the official page', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);

    expect(notice, findsOneWidget);
    expect(find.text('home'), findsOneWidget);
    expect(harness.opened, isEmpty);
    await tester.tap(find.text(_l10n.updateDownload));
    await tester.pumpAndSettle();
    expect(harness.opened, [_page]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a browser that cannot open shows the address', (tester) async {
    for (final throws in [false, true]) {
      SharedPreferences.setMockInitialValues({});
      final harness = _Harness()
        ..opens = false
        ..throwsOnOpen = throws;
      await harness.pump(tester);
      await tester.tap(find.text(_l10n.updateDownload));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.updateOpenFailed('$_page')), findsOneWidget);
    }
  });

  testWidgets('nothing is shown for the running or an older version', (
    tester,
  ) async {
    for (final tag in ['v1.0.0', 'v0.9.0']) {
      SharedPreferences.setMockInitialValues({});
      await (_Harness()..tag = tag).pump(tester);
      expect(find.byType(MaterialBanner), findsNothing, reason: tag);
    }
  });

  testWidgets('the release version of the build wins over the pubspec', (
    tester,
  ) async {
    final harness = _Harness()
      ..tag = 'v1.0.0'
      ..releaseVersion = '1.0.0-rc.1';
    await harness.pump(tester);
    expect(find.text(_l10n.updateAvailable('1.0.0')), findsOneWidget);
  });

  testWidgets('an unknown running version never checks', (tester) async {
    final harness = _Harness()..pubspecVersion = '';
    await harness.pump(tester);
    expect(harness.requests, 0);
    expect(find.byType(MaterialBanner), findsNothing);
  });

  testWidgets('store, web and local builds never check', (tester) async {
    final harness = _Harness()..enabled = false;
    await harness.pump(tester);
    expect(harness.requests, 0);
    expect(find.byType(MaterialBanner), findsNothing);
  });

  testWidgets('checks at most once a day and keeps the last answer', (
    tester,
  ) async {
    final harness = _Harness()..status = 500;
    await harness.pump(tester);
    expect(harness.requests, 1);
    expect(find.byType(MaterialBanner), findsNothing);

    harness
      ..status = 200
      ..now = harness.now.add(const Duration(hours: 23));
    await _resume(tester);
    expect(harness.requests, 1);

    harness.now = harness.now.add(const Duration(hours: 1));
    await _resume(tester);
    expect(harness.requests, 2);
    expect(notice, findsOneWidget);

    await harness.pump(tester);
    expect(harness.requests, 2);
    expect(notice, findsOneWidget);
  });

  testWidgets('a clock set far back does not stop the checks', (tester) async {
    final harness = _Harness();
    await harness.pump(tester);
    harness.now = harness.now.subtract(const Duration(days: 30));
    await _resume(tester);
    expect(harness.requests, 2);
  });

  testWidgets('a dismissed version stays quiet until a newer one', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    await tester.tap(find.text(_l10n.dismiss));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialBanner), findsNothing);

    await harness.pump(tester);
    expect(find.byType(MaterialBanner), findsNothing);

    harness
      ..tag = 'v1.2.0'
      ..now = harness.now.add(const Duration(days: 1));
    await _resume(tester);
    expect(find.text(_l10n.updateAvailable('1.2.0')), findsOneWidget);
  });

  testWidgets('an unsupported version cannot dismiss the notice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({updateDismissedKey: '1.1.0'});
    final harness = _Harness()..body = 'min-supported-version: 1.0.1';
    await harness.pump(tester);
    expect(find.text(_l10n.updateRequired('1.1.0')), findsOneWidget);
    expect(find.text(_l10n.dismiss), findsNothing);
    expect(find.text('home'), findsOneWidget);

    harness
      ..body = ''
      ..now = harness.now.add(const Duration(days: 1));
    await _resume(tester);
    expect(find.byType(MaterialBanner), findsNothing);
  });

  testWidgets('a minimum that no release satisfies is not enforced', (
    tester,
  ) async {
    for (final minimum in ['9.0.0', '1.0.0']) {
      SharedPreferences.setMockInitialValues({});
      await (_Harness()..body = 'min-supported-version: $minimum').pump(tester);
      expect(notice, findsOneWidget, reason: minimum);
      expect(find.text(_l10n.dismiss), findsOneWidget, reason: minimum);
    }
  });

  testWidgets('the notice is translated to Romanian', (tester) async {
    final ro = AppLocalizationsRo();
    await (_Harness()..locale = const Locale('ro')).pump(tester);
    expect(find.text(ro.updateAvailable('1.1.0')), findsOneWidget);
    expect(find.text(ro.updateDownload), findsOneWidget);
  });
}
