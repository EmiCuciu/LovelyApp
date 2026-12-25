import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Values injected at build time with `--dart-define-from-file=env/<name>.json`.
///
/// `String.fromEnvironment` only reads the injected values in a const context,
/// so these stay top level and are parsed at runtime.
const appVersion = '1.0.0+1';

const _supabaseUrlDefine = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKeyDefine = String.fromEnvironment('SUPABASE_ANON_KEY');
const _appEnvDefine = String.fromEnvironment('APP_ENV', defaultValue: 'test');

/// Which Supabase project a build talks to.
enum AppEnvMode {
  /// The `TEST-LovelyApp` project, used by development builds.
  test,

  /// The production project, used only by release builds.
  production,

  /// No usable configuration was injected.
  missing,
}

/// Immutable description of the backend configuration compiled into the app.
///
/// Only the public anon key is read; the secret service key never ships in the
/// app.
class AppEnvironment {
  const AppEnvironment._({
    required this.mode,
    this.supabaseUrl,
    this.supabaseAnonKey,
  });

  /// Parses raw dart-define values so the missing-config path is unit-testable.
  ///
  /// Empty, placeholder or malformed values produce [AppEnvMode.missing]
  /// instead of throwing. An unknown or absent `APP_ENV` falls back to
  /// [AppEnvMode.test], so a misconfigured build is never labelled production.
  factory AppEnvironment.fromDefines({
    required String url,
    required String anonKey,
    String appEnv = 'test',
  }) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();
    if (!_isUsableUrl(trimmedUrl) || !_isUsableKey(trimmedKey)) {
      return const AppEnvironment._(mode: AppEnvMode.missing);
    }
    return AppEnvironment._(
      mode: appEnv.trim().toLowerCase() == 'production'
          ? AppEnvMode.production
          : AppEnvMode.test,
      supabaseUrl: trimmedUrl,
      supabaseAnonKey: trimmedKey,
    );
  }

  final AppEnvMode mode;
  final String? supabaseUrl;
  final String? supabaseAnonKey;

  /// Whether the app can talk to Supabase at all.
  bool get hasConfig => mode != AppEnvMode.missing;

  bool get isProduction => mode == AppEnvMode.production;

  String get storageSuffix => isProduction ? '' : '-test';

  /// Only HTTPS is accepted: the app sends auth tokens over this origin.
  static bool _isUsableUrl(String value) {
    if (value.isEmpty || value.contains('<') || value.contains('>')) {
      return false;
    }
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  /// Accepts publishable keys and legacy `anon` JWTs, rejects secret keys.
  static bool _isUsableKey(String value) {
    if (value.isEmpty || value.contains('<') || value.contains('>')) {
      return false;
    }
    final lower = value.toLowerCase();
    if (lower.startsWith('sb_secret_')) {
      return false;
    }
    if (lower.startsWith('sb_publishable_')) {
      return value.length > 'sb_publishable_'.length;
    }
    final parts = value.split('.');
    if (parts.length == 3) {
      try {
        final payload = utf8.decode(
          base64Url.decode(base64Url.normalize(parts[1])),
        );
        final decoded = jsonDecode(payload);
        return decoded is Map && decoded['role'] == 'anon';
      } catch (_) {
        return false;
      }
    }
    return true;
  }
}

/// Reads the configuration compiled into this build.
AppEnvironment readAppEnvironment() => AppEnvironment.fromDefines(
  url: _supabaseUrlDefine,
  anonKey: _supabaseAnonKeyDefine,
  appEnv: _appEnvDefine,
);

/// Overridden in `main` with the parsed build configuration and in tests with
/// a fake, so widget tests run without backend values.
final appEnvironmentProvider = Provider<AppEnvironment>(
  (ref) => readAppEnvironment(),
);
