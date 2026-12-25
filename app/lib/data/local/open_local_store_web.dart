import 'package:drift/wasm.dart';
import 'package:flutter/foundation.dart';

import 'local_store.dart';

/// Opens the browser database.
///
/// The web build reads `web/sqlite3.wasm` and `web/drift_worker.js` (see
/// `docs/DECISIONS.md`). It is not encrypted: the browser sandbox is the
/// boundary and the web target is only a smoke-test and export surface.
Future<LocalStore> openLocalStore({String suffix = ''}) async {
  final result = await WasmDatabase.open(
    databaseName: 'lovely$suffix',
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
  );
  if (result.missingFeatures.isNotEmpty) {
    debugPrint(
      'Using ${result.chosenImplementation} due to missing browser '
      'features: ${result.missingFeatures}',
    );
  }
  return LocalStore(executor: result.resolvedExecutor);
}
