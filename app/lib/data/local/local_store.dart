import 'package:drift/drift.dart';

/// The executor for the local database plus what happened while opening it.
class LocalStore {
  const LocalStore({required this.executor, this.keyLost = false});

  final QueryExecutor executor;

  /// The encryption key was gone and the local database was recreated empty.
  final bool keyLost;
}
