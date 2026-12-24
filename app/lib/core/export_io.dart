import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';
import 'export_content.dart';

const exportChannel = MethodChannel('com.lovely.lovely_app/export');
const saveDocumentMethod = 'saveDocument';
final _exportName = RegExp(r'^lovely-export-\d+\.zip$');

/// Writes a portable ZIP with the raw JSON, a readable journal and local photos.
Future<String?> saveExportFile(
  String content, [
  AppData? data,
  bool? isAndroid,
  MediaLoader? loadMedia,
]) async {
  final android = isAndroid ?? Platform.isAndroid;
  final dir = android
      ? await getTemporaryDirectory()
      : await getApplicationDocumentsDirectory();
  if (android) await _deleteLeftoverExports(dir);
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final name = 'lovely-export-$stamp.zip';
  final file = File('${dir.path}/$name');
  try {
    final encoder = ZipFileEncoder()..create(file.path);
    try {
      for (final entry in buildExportFiles(content, data)) {
        encoder.addArchiveFile(entry);
      }
      if (data != null && loadMedia != null) {
        await for (final entry in buildMediaFiles(data, loadMedia)) {
          encoder.addArchiveFile(entry);
        }
      }
    } finally {
      await encoder.close();
    }
    if (!android) return file.path;
    return await exportChannel.invokeMethod<String>(saveDocumentMethod, {
      'path': file.path,
      'name': name,
    });
  } finally {
    if (android && await file.exists()) await file.delete();
  }
}

Future<void> _deleteLeftoverExports(Directory dir) async {
  await for (final item in dir.list()) {
    if (item is File && _exportName.hasMatch(item.uri.pathSegments.last)) {
      await item.delete();
    }
  }
}
