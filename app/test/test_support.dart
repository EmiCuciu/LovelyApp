import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/local/bootstrap.dart';
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens an in-memory Drift database for one test and closes it afterwards.
Future<AppDatabase> openMemoryDatabase({AppData? seed}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  if (seed != null) {
    await replaceAll(db, seed);
  }
  return db;
}

Future<SharedPreferences> mockPreferences([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}
