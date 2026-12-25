import 'local_store.dart';

Future<LocalStore> openLocalStore({String suffix = ''}) =>
    throw UnsupportedError('No local database on this platform');
