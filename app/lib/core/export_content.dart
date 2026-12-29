import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../data/local/ids.dart';
import '../data/models.dart';
import 'app_env.dart';

const exportSchemaVersion = 1;

class ExportCancelled implements Exception {
  const ExportCancelled();
}

String buildExportData(AppData data, {String? exportedBy}) {
  final photos = {for (final entry in data.entries) ...entry.photos};
  final entryIds = {for (final entry in data.entries) entry.id};
  final covers = {
    for (final MapEntry(:key, :value) in data.covers.entries)
      if (photos.contains(value)) key: value,
  };
  final days = {
    for (final entry in data.entries) entry.day,
    for (final perspective in data.perspectives) perspective.day,
    ...covers.keys,
    ...data.moods.keys,
    ...data.locations.keys,
  }.toList()..sort();
  return jsonEncode({
    'schemaVersion': exportSchemaVersion,
    'exportedBy': ?exportedBy,
    'couple': {
      'memberIds': [for (final profile in data.profiles) profile.id],
      'anniversaryDate': data.anniversaryDate,
      'timezone': data.coupleTimezone,
    },
    'profiles': [for (final profile in data.profiles) profile.toJson()],
    'days': [
      for (final day in days)
        {
          'date': day,
          'entryIds': [
            for (final entry in data.entries)
              if (entry.day == day) entry.id,
          ],
          'cover': covers[day],
          'mood': data.moods[day],
          'location': data.locations[day],
        },
    ],
    'entries': [for (final entry in data.entries) entry.toJson()],
    'milestones': [
      for (final milestone in data.withAnniversary(
        data.entries.where((entry) => entry.kind == EntryKind.milestone),
      ))
        milestone.toJson(),
    ],
    'perspectives': [
      for (final perspective in data.perspectives) perspective.toJson(),
    ],
    'openedCapsules': data.openedCapsules.where(entryIds.contains).toList(),
    'dateIdeas': [for (final idea in data.dateIdeas) idea.toJson()],
    'comments': [
      for (final comment in data.comments)
        if (entryIds.contains(comment.entryId)) comment.toJson(),
    ],
    'reactions': [
      for (final reaction in data.reactions)
        if (entryIds.contains(reaction.entryId)) reaction.toJson(),
    ],
  });
}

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
            'media/${entry.day}/${entry.id}-${photoIndex++}.jpg',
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

class ExportMedia {
  const ExportMedia({
    required this.load,
    this.unattached = const [],
    this.onMissing,
    this.onProgress,
    this.isCancelled,
  });

  final MediaLoader load;
  final List<String> unattached;
  final void Function(int count)? onMissing;
  final void Function(int done, int total)? onProgress;
  final bool Function()? isCancelled;

  void throwIfCancelled() {
    if (isCancelled?.call() ?? false) throw const ExportCancelled();
  }
}

String withPhotoDescriptions(
  String content,
  Map<String, String> descriptions,
) => descriptions.isEmpty
    ? content
    : jsonEncode({
        ...jsonDecode(content) as Map<String, dynamic>,
        'photoDescriptions': descriptions,
      });

Stream<ArchiveFile> buildMediaFiles(AppData data, ExportMedia media) async* {
  final missing = <String>[];
  final wanted = [
    for (final entry in data.entries)
      for (final ref in entry.photos)
        if (mediaIdOf(ref) case final id?)
          (ref, 'media/${entry.day}/${entry.id}-$id'),
    for (final ref in media.unattached)
      if (mediaIdOf(ref) case final id?) (ref, 'unattached/$id'),
  ];
  for (final (index, (ref, name)) in wanted.indexed) {
    media.throwIfCancelled();
    media.onProgress?.call(index, wanted.length);
    final bytes = await media.load(ref);
    if (bytes == null) {
      missing.add(name);
    } else {
      yield ArchiveFile.bytes('$name.${_extension(bytes)}', bytes);
    }
  }
  media.throwIfCancelled();
  media.onProgress?.call(wanted.length, wanted.length);
  yield ArchiveFile.bytes(
    'manifest.json',
    utf8.encode(
      jsonEncode({
        'appVersion': appVersion,
        'schemaVersion': exportSchemaVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'missingPhotos': missing,
      }),
    ),
  );
  if (missing.isNotEmpty) media.onMissing?.call(missing.length);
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
  ExportMedia? media,
) async => _zip([
  ...buildExportFiles(content, data),
  if (data != null && media != null)
    ...await buildMediaFiles(data, media).toList(),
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
        'Photos: ${entry.photos.length} in [media/${entry.day}]'
        '(media/${entry.day}/).',
      );
    }
    for (final reaction in data.reactions) {
      if (reaction.entryId != entry.id) continue;
      buffer
        ..writeln()
        ..writeln('Heart from ${_authorName(data, reaction.authorId)}.');
    }
    for (final comment in data.comments) {
      if (comment.entryId != entry.id) continue;
      buffer
        ..writeln()
        ..writeln(
          'Comment from ${_authorName(data, comment.authorId)}: ${comment.body}',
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

  if (data.dateIdeas.isNotEmpty) {
    buffer
      ..writeln('## Date ideas')
      ..writeln();
    for (final idea in data.dateIdeas) {
      buffer
        ..writeln('### ${idea.title}')
        ..writeln()
        ..writeln('- Status: ${idea.status.name}');
      if (idea.plannedDate != null) {
        buffer.writeln('- Planned: ${idea.plannedDate}');
      }
      if (idea.details.isNotEmpty) {
        buffer
          ..writeln()
          ..writeln(idea.details);
      }
      buffer.writeln();
    }
  }

  return buffer.toString();
}
