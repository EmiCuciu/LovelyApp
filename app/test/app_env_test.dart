import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/app_env.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/settings_screen.dart';
import 'package:lovely_app/ui/startup_error_screen.dart';

import 'test_support.dart';

const _testUrl = 'https://test-ref.supabase.co';
const _testKey = 'test-anon-key';
const _prodUrl = 'https://prod-ref.supabase.co';
const _prodKey = 'prod-anon-key';

AppEnvironment _env(String url, String key, {String appEnv = 'test'}) =>
    AppEnvironment.fromDefines(url: url, anonKey: key, appEnv: appEnv);

String _jwt(String role) {
  String part(Map<String, Object?> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'role': role})}.sig';
}

Future<void> _pumpSettings(
  WidgetTester tester,
  AppEnvironment environment,
) async {
  final data = AppData.seed();
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
        appEnvironmentProvider.overrideWithValue(environment),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: SettingsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AppEnvironment', () {
    test('only production uses the real local data', () {
      String suffix(String appEnv) =>
          _env(_testUrl, _testKey, appEnv: appEnv).storageSuffix;

      expect(suffix('production'), '');
      expect(suffix('test'), '-test');
      expect(suffix(''), '-test');
    });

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

    test('rejects plain http urls', () {
      expect(
        _env('http://test-ref.supabase.co', _testKey).mode,
        AppEnvMode.missing,
      );
      expect(
        _env(
          'http://test-ref.supabase.co',
          _testKey,
          appEnv: 'production',
        ).mode,
        AppEnvMode.missing,
      );
    });

    test('accepts publishable keys and rejects secret keys', () {
      expect(_env(_testUrl, 'sb_publishable_abc123').mode, AppEnvMode.test);
      expect(_env(_testUrl, 'sb_publishable_').mode, AppEnvMode.missing);
      expect(_env(_testUrl, 'sb_secret_abc123').mode, AppEnvMode.missing);
    });

    test('accepts legacy anon JWTs and rejects other roles', () {
      expect(_env(_testUrl, _jwt('anon')).mode, AppEnvMode.test);
      expect(_env(_testUrl, _jwt('service_role')).mode, AppEnvMode.missing);
      expect(_env(_testUrl, _jwt('authenticated')).mode, AppEnvMode.missing);
      expect(_env(_testUrl, 'eyJ.broken.signature').mode, AppEnvMode.missing);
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
      await _pumpSettings(tester, _env('', ''));

      expect(find.text('Not configured'), findsOneWidget);
      expect(find.text('TEST environment'), findsNothing);
      expect(find.text('PRODUCTION'), findsNothing);
    });

    testWidgets('marks a TEST build and hides the url and key', (tester) async {
      await _pumpSettings(tester, _env(_testUrl, _testKey));

      expect(find.text('TEST'), findsOneWidget);
      expect(find.text('TEST environment'), findsOneWidget);
      expect(find.text(_testUrl), findsNothing);
      expect(find.text(_testKey), findsNothing);
    });

    testWidgets('shows PRODUCTION without a warning chip', (tester) async {
      await _pumpSettings(
        tester,
        _env(_prodUrl, _prodKey, appEnv: 'production'),
      );

      expect(find.text('PRODUCTION'), findsOneWidget);
      expect(find.text('TEST environment'), findsNothing);
      expect(find.text(_prodUrl), findsNothing);
      expect(find.text(_prodKey), findsNothing);
    });
  });
}
