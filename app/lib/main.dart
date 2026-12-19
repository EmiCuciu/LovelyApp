import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_env.dart';
import 'data/app_state.dart';
import 'ui/startup_error_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final environment = readAppEnvironment();
  if (!environment.hasConfig) {
    runApp(const StartupErrorApp());
    return;
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appEnvironmentProvider.overrideWithValue(environment),
      ],
      child: const LovelyApp(),
    ),
  );
}
