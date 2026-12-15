import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> saveExportFile(String content) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/lovely-export-${DateTime.now().millisecondsSinceEpoch}.json');
  await file.writeAsString(content);
  return file.path;
}
