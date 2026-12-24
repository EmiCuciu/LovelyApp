import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';
import 'export_content.dart';

/// Writes a portable ZIP with the raw JSON, a readable journal and local photos.
const exportChannel = MethodChannel('com.lovely.lovely_app/export');
const saveDocumentMethod = 'saveDocument';

Future<String?> saveExportFile(
  String content, [
  AppData? data,
  bool? isAndroid,
]) async {
  final android = isAndroid ?? Platform.isAndroid;
  final dir = android
      ? await getTemporaryDirectory()
      : await getApplicationDocumentsDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final name = 'lovely-export-$stamp.zip';
  final file = File('${dir.path}/$name');
  final encoder = ZipFileEncoder()..create(file.path);
  for (final entry in buildExportFiles(content, data)) {
    encoder.addArchiveFile(entry);
  }
  await encoder.close();
  if (!android) return file.path;
  try {
    return await exportChannel.invokeMethod<String>(saveDocumentMethod, {
      'path': file.path,
      'name': name,
    });
  } finally {
    await file.delete();
  }
}
