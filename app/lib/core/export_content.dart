import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../data/local/ids.dart';
import 'app_error.dart';
import '../data/models.dart';

String _authorName(AppData data, String authorId) {
  for (final profile in data.profiles) {
    if (profile.id == authorId && profile.displayName.trim().isNotEmpty) {
      return profile.displayName;
    }
  }
  if (authorId == localProfileId) return 'You';
  if (authorId == localPartnerProfileId) return 'Partner';
  return 'Unknown';
}

Iterable<ArchiveFile> buildExportFiles(String content, [AppData? data]) sync* {
  yield ArchiveFile.bytes('data.json', utf8.encode(content));

  if (data != null) {
    yield ArchiveFile.bytes('journal.md', utf8.encode(buildJournal(data)));

    var photoIndex = 0;
    for (final entry in data.entries) {
      for (final photo in entry.photos) {
        try {
          yield ArchiveFile.bytes(
            'media/${entry.day}-${entry.id}-${photoIndex++}.jpg',
            base64Decode(photo),
          );
        } on FormatException {
          continue;
        }
      }
    }
  }
}

typedef MediaLoader = Future<Uint8List?> Function(String ref);

Stream<ArchiveFile> buildMediaFiles(AppData data, MediaLoader load) async* {
  for (final entry in data.entries) {
    for (final ref in entry.photos) {
      final id = mediaIdOf(ref);
      if (id == null) continue;
      final bytes = await load(ref);
      if (bytes == null) throw const AppException(AppErrorCode.unknown);
      yield ArchiveFile.bytes(
        'media/${entry.day}-${entry.id}-$id.${_extension(bytes)}',
        bytes,
      );
    }
  }
}

String _extension(Uint8List bytes) {
  if (bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50) return 'png';
  if (bytes.length > 12 &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'webp';
  }
  if (bytes.length > 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    return 'heic';
  }
  return 'jpg';
}

Uint8List buildExportArchive(String content, [AppData? data]) =>
    _zip(buildExportFiles(content, data));

Future<Uint8List> buildExportArchiveWithMedia(
  String content,
  AppData? data,
  MediaLoader? loadMedia,
) async => _zip([
  ...buildExportFiles(content, data),
  if (data != null && loadMedia != null)
    ...await buildMediaFiles(data, loadMedia).toList(),
]);

Uint8List _zip(Iterable<ArchiveFile> files) {
  final archive = Archive();
  for (final file in files) {
    archive.addFile(file);
  }
  return ZipEncoder().encodeBytes(archive);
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
      ..writeln('- Author: ${_authorName(data, entry.authorId)}');
    if (entry.title.isNotEmpty) buffer.writeln('- Title: ${entry.title}');
    if (entry.revealDate != null) {
      buffer.writeln('- Reveal: ${entry.revealDate}');
    }
    buffer.writeln();
    if (entry.body.isNotEmpty) buffer.writeln(entry.body);
    if (entry.bodyKey != null) buffer.writeln('(${entry.bodyKey})');
    if (entry.photos.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(
        'Photos: ${entry.photos.length} local file(s) in `media/`.',
      );
    }
    buffer.writeln();
  }

  if (data.perspectives.isNotEmpty) {
    buffer.writeln('## Perspectives');
    buffer.writeln();
    for (final p in data.perspectives) {
      buffer.writeln(
        '### ${p.day} · ${_authorName(data, p.authorId)} · ready=${p.ready}',
      );
      buffer.writeln();
      buffer.writeln(p.body);
      buffer.writeln();
    }
  }

  return buffer.toString();
}
