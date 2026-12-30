import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_env.dart';
import 'core/invite_links.dart';
import 'core/photo_picker.dart';
import 'core/privacy/app_lock.dart';
import 'core/push_notifications.dart';
import 'data/app_state.dart';
import 'data/auth/auth_controller.dart';
import 'data/local/bootstrap.dart';
import 'data/local/database.dart';
import 'data/local/encryption/cipher_engine.dart';
import 'data/local/legacy_import.dart';
import 'data/local/local_store.dart';
import 'data/local/open_local_store.dart';
import 'data/media/media_library.dart';
import 'data/models.dart';
import 'data/remote/supabase_auth_repository.dart';
import 'data/remote/supabase_couple_repository.dart';
import 'data/remote/supabase_gateway.dart';
import 'data/remote/supabase_push_token_repository.dart';
import 'data/remote/supabase_sync_remote.dart';
import 'data/sync/sync_providers.dart';
import 'ui/startup_error_screen.dart';
import 'ui/us_cards.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  useSystemPhotoPicker();
  final environment = readAppEnvironment();
  if (!environment.hasConfig) {
    runApp(const StartupErrorApp());
    return;
  }
  final gateway = await SupabaseGateway.tryInitialize(environment);
  final prefs = await SharedPreferences.getInstance();
  final LocalStore store;
  try {
    store = await openLocalStore(suffix: environment.storageSuffix);
  } on LocalEncryptionUnavailableException {
    runApp(const StartupErrorApp(home: EncryptionUnavailableScreen()));
    return;
  }
  final database = AppDatabase(store.executor);
  final firstStart = AppData.firstStart(
    production: environment.isProduction,
    now: DateTime.now(),
  );
  final initial = environment.isProduction
      ? await openAppData(database, prefs, firstStart)
      : await ensureAppData(database, firstStart);
  await MediaLibrary(database).prune();
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        localKeyLostProvider.overrideWithValue(store.keyLost),
        initialAppDataProvider.overrideWithValue(initial),
        appEnvironmentProvider.overrideWithValue(environment),
        initialAppLockProvider.overrideWithValue(readAppLockTimeout(prefs)),
        initialAccentProvider.overrideWithValue(readAccent(prefs)),
        if (!kIsWeb) incomingLinksProvider.overrideWithValue(appLinks()),
        if (gateway != null) ...[
          supabaseGatewayProvider.overrideWithValue(gateway),
          syncRemoteProvider.overrideWithValue(SupabaseSyncRemote(gateway)),
          authRepositoryProvider.overrideWithValue(
            SupabaseAuthRepository(gateway),
          ),
          pushTokenRepositoryProvider.overrideWithValue(
            SupabasePushTokenRepository(gateway),
          ),
        ],
      ],
      child: const LovelyApp(),
    ),
  );
}
