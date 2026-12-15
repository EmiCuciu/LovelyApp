import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';

/// Writes a portable ZIP with the raw JSON, a readable journal and photo originals.
Future<String> saveExportFile(String content, [AppData? data]) async {
  final dir = await getApplicationDocumentsDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final file = File('${dir.path}/lovely-export-$stamp.zip');

  final encoder = ZipFileEncoder();
  encoder.create(file.path);
  encoder.addArchiveFile(ArchiveFile.bytes('data.json', utf8.encode(content)));

  if (data != null) {
    encoder.addArchiveFile(
      ArchiveFile.bytes('journal.md', utf8.encode(buildJournal(data))),
    );

    var photoIndex = 0;
    for (final entry in data.entries) {
      for (final photo in entry.photos) {
        try {
          encoder.addArchiveFile(
            ArchiveFile.bytes(
              'media/${entry.day}-${entry.id}-${photoIndex++}.jpg',
              base64Decode(photo),
            ),
          );
        } on FormatException {
          continue;
        }
      }
    }
  }

  await encoder.close();
  return file.path;
}

String buildJournal(AppData data) {
  final buffer = StringBuffer()
    ..writeln('# Lovely journal')
    ..writeln()
    ..writeln('Exported ${DateTime.now().toIso8601String()}.')
    ..writeln();

  final entries = [...data.entries]..sort((a, b) => a.day.compareTo(b.day));
  for (final entry in entries) {
    buffer
      ..writeln('## ${entry.day}')
      ..writeln()
      ..writeln('- Kind: ${entry.kind.name}')
      ..writeln('- Visibility: ${entry.visibility.name}')
      ..writeln('- Author: ${entry.author}');
    if (entry.title.isNotEmpty) buffer.writeln('- Title: ${entry.title}');
    if (entry.revealDate != null) {
      buffer.writeln('- Reveal: ${entry.revealDate}');
    }
    buffer.writeln();
    if (entry.body.isNotEmpty) buffer.writeln(entry.body);
    if (entry.bodyKey != null) buffer.writeln('(${entry.bodyKey})');
    if (entry.photos.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('Photos: ${entry.photos.length} original(s) in `media/`.');
    }
    buffer.writeln();
  }

  if (data.perspectives.isNotEmpty) {
    buffer.writeln('## Perspectives');
    buffer.writeln();
    for (final p in data.perspectives) {
      buffer.writeln('### ${p.day} · ${p.author} · ready=${p.ready}');
      buffer.writeln();
      buffer.writeln(p.body);
      buffer.writeln();
    }
  }

  return buffer.toString();
}
