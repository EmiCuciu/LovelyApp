import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthConfig {
  const AuthConfig({
    this.minPasswordLength = 10,
    this.codeLength = 8,
    this.redirectScheme = 'com.lovely.lovelyapp',
    this.redirectHost = 'auth-callback',
    this.requestTimeout = const Duration(seconds: 15),
  });

  final int minPasswordLength;
  final int codeLength;
  final String redirectScheme;
  final String redirectHost;
  final Duration requestTimeout;

  String get redirectUrl => '$redirectScheme://$redirectHost';

  bool isAuthCallback(Uri uri) {
    if (uri.scheme != redirectScheme || uri.host != redirectHost) return false;
    final parameters = {
      ...uri.queryParameters,
      ...Uri.splitQueryString(uri.fragment),
    };
    if (parameters.containsKey('access_token') ||
        parameters.containsKey('refresh_token')) {
      return false;
    }
    return parameters.containsKey('code') ||
        parameters.containsKey('error') ||
        parameters.containsKey('error_code') ||
        parameters.containsKey('error_description');
  }
}

final authConfigProvider = Provider<AuthConfig>((ref) => const AuthConfig());
