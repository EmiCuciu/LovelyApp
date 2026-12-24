import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../data/models.dart';
import 'export_content.dart';

Future<String?> saveExportFile(
  String content, [
  AppData? data,
  bool? isAndroid,
  MediaLoader? loadMedia,
]) async {
  final filename = 'lovely-export-${DateTime.now().millisecondsSinceEpoch}.zip';
  final bytes = await buildExportArchiveWithMedia(content, data, loadMedia);
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/zip'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;

  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return filename;
}
