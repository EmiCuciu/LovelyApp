import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_env.dart';
import 'data/app_state.dart';
import 'data/local/database.dart';
import 'data/local/legacy_import.dart';
import 'data/remote/supabase_couple_repository.dart';
import 'data/remote/supabase_gateway.dart';
import 'ui/startup_error_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final environment = readAppEnvironment();
  if (!environment.hasConfig) {
    runApp(const StartupErrorApp());
    return;
  }
  final gateway = await SupabaseGateway.tryInitialize(environment);
  final prefs = await SharedPreferences.getInstance();
  final database = AppDatabase.open();
  final initial = await openAppData(database, prefs);
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        initialAppDataProvider.overrideWithValue(initial),
        appEnvironmentProvider.overrideWithValue(environment),
        if (gateway != null) supabaseGatewayProvider.overrideWithValue(gateway),
      ],
      child: const LovelyApp(),
    ),
  );
}
