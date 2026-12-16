import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';
import 'export_content.dart';

/// Writes a portable ZIP with the raw JSON, a readable journal and local photos.
Future<String> saveExportFile(String content, [AppData? data]) async {
  final dir = await getApplicationDocumentsDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final file = File('${dir.path}/lovely-export-$stamp.zip');
  final encoder = ZipFileEncoder()..create(file.path);
  for (final entry in buildExportFiles(content, data)) {
    encoder.addArchiveFile(entry);
  }
  await encoder.close();
  return file.path;
}
