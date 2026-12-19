import 'dart:io';

import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_env.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/settings_screen.dart';
import 'package:lovely_app/ui/startup_error_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testUrl = 'https://test-ref.supabase.co';
const _testKey = 'test-anon-key';
const _prodUrl = 'https://prod-ref.supabase.co';
const _prodKey = 'prod-anon-key';

AppEnvironment _env(String url, String key, {String appEnv = 'test'}) =>
    AppEnvironment.fromDefines(url: url, anonKey: key, appEnv: appEnv);

Future<SharedPreferences> _mockPrefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

Widget _settingsApp(AppEnvironment environment, SharedPreferences prefs) =>
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appEnvironmentProvider.overrideWithValue(environment),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: SettingsScreen()),
      ),
    );

void main() {
  group('AppEnvironment', () {
    test('is missing when no defines are injected', () {
      final environment = AppEnvironment.fromDefines(url: '', anonKey: '');

      expect(environment.mode, AppEnvMode.missing);
      expect(environment.hasConfig, isFalse);
      expect(environment.isProduction, isFalse);
      expect(environment.supabaseUrl, isNull);
      expect(environment.supabaseAnonKey, isNull);
    });

    test('the default provider has no configuration without defines', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final environment = container.read(appEnvironmentProvider);

      expect(environment.mode, AppEnvMode.missing);
      expect(environment.hasConfig, isFalse);
    });

    test('treats the example placeholders as missing', () {
      final environment = AppEnvironment.fromDefines(
        url: 'https://<project-ref>.supabase.co',
        anonKey: '<anon-key>',
      );

      expect(environment.mode, AppEnvMode.missing);
      expect(environment.hasConfig, isFalse);
    });

    test('treats malformed urls and empty keys as missing', () {
      expect(_env('not-a-url', _testKey).mode, AppEnvMode.missing);
      expect(
        _env('ftp://test-ref.supabase.co', _testKey).mode,
        AppEnvMode.missing,
      );
      expect(_env(_testUrl, '   ').mode, AppEnvMode.missing);
      expect(_env(_testUrl, '<anon-key>').mode, AppEnvMode.missing);
    });

    test('reads the TEST project by default', () {
      final environment = _env(_testUrl, _testKey);

      expect(environment.mode, AppEnvMode.test);
      expect(environment.hasConfig, isTrue);
      expect(environment.isProduction, isFalse);
      expect(environment.supabaseUrl, _testUrl);
      expect(environment.supabaseAnonKey, _testKey);
    });

    test('reads the PRODUCTION project when APP_ENV says so', () {
      final environment = _env(_prodUrl, _prodKey, appEnv: 'production');

      expect(environment.mode, AppEnvMode.production);
      expect(environment.isProduction, isTrue);
      expect(environment.hasConfig, isTrue);
    });

    test('an unknown or absent APP_ENV never claims production', () {
      expect(_env(_testUrl, _testKey, appEnv: '').mode, AppEnvMode.test);
      expect(_env(_testUrl, _testKey, appEnv: 'staging').mode, AppEnvMode.test);
      expect(
        _env(_testUrl, _testKey, appEnv: 'PRODUCTION').mode,
        AppEnvMode.production,
      );
    });

    test('missing values stay missing even when APP_ENV is production', () {
      final environment = AppEnvironment.fromDefines(
        url: '',
        anonKey: '',
        appEnv: 'production',
      );

      expect(environment.mode, AppEnvMode.missing);
      expect(environment.isProduction, isFalse);
    });

    test('no app source reads the private service-role key', () {
      // Built from parts so this guard does not match itself.
      final forbidden = ['service', 'role'].join('_');
      final sources = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));

      for (final file in sources) {
        expect(
          file.readAsStringSync().toLowerCase(),
          isNot(contains(forbidden)),
          reason: '${file.path} must not reference the private service key',
        );
      }
    });
  });

  group('StartupErrorScreen', () {
    testWidgets('explains the missing configuration and how to fix it', (
      tester,
    ) async {
      await tester.pumpWidget(const StartupErrorApp());
      await tester.pumpAndSettle();

      expect(find.text('Backend configuration is missing'), findsOneWidget);
      final command = tester.widget<SelectableText>(
        find.byType(SelectableText),
      );
      expect(command.data, contains('--dart-define-from-file=env/test.json'));
    });

    testWidgets('builds without crashing inside a provider scope', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appEnvironmentProvider.overrideWithValue(
              AppEnvironment.fromDefines(url: '', anonKey: ''),
            ),
          ],
          child: const StartupErrorApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StartupErrorScreen), findsOneWidget);
    });
  });

  group('Settings About section', () {
    testWidgets('shows "Not configured" when the config is missing', (
      tester,
    ) async {
      final prefs = await _mockPrefs();
      await tester.pumpWidget(_settingsApp(_env('', ''), prefs));
      await tester.pumpAndSettle();

      expect(find.text('Not configured'), findsOneWidget);
      expect(find.text('TEST environment'), findsNothing);
      expect(find.text('PRODUCTION'), findsNothing);
    });

    testWidgets('marks a TEST build and hides the url and key', (tester) async {
      final prefs = await _mockPrefs();
      final environment = _env(_testUrl, _testKey);
      await tester.pumpWidget(_settingsApp(environment, prefs));
      await tester.pumpAndSettle();

      expect(find.text('TEST'), findsOneWidget);
      expect(find.text('TEST environment'), findsOneWidget);
      expect(find.text(_testUrl), findsNothing);
      expect(find.text(_testKey), findsNothing);
    });

    testWidgets('shows PRODUCTION without a warning chip', (tester) async {
      final prefs = await _mockPrefs();
      final environment = _env(_prodUrl, _prodKey, appEnv: 'production');
      await tester.pumpWidget(_settingsApp(environment, prefs));
      await tester.pumpAndSettle();

      expect(find.text('PRODUCTION'), findsOneWidget);
      expect(find.text('TEST environment'), findsNothing);
      expect(find.text(_prodUrl), findsNothing);
      expect(find.text(_prodKey), findsNothing);
    });
  });
}
