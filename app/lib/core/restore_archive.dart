import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:uuid/uuid.dart';

import '../data/models.dart';
import 'export_content.dart';

class RestoreLimits {
  const RestoreLimits({
    this.maxArchiveBytes = 512 * 1024 * 1024,
    this.maxDataBytes = 32 * 1024 * 1024,
    this.maxPhotoBytes = 40 * 1024 * 1024,
    this.maxTotalBytes = 1024 * 1024 * 1024,
    this.maxFiles = 50000,
  });

  final int maxArchiveBytes;
  final int maxDataBytes;
  final int maxPhotoBytes;
  final int maxTotalBytes;
  final int maxFiles;
}

enum RestoreFailure { invalid, tooLarge, newerVersion, notSynced }

class RestoreException implements Exception {
  const RestoreException(this.failure);

  final RestoreFailure failure;

  @override
  String toString() => 'RestoreException(${failure.name})';
}

const _invalid = RestoreException(RestoreFailure.invalid);
const _tooLarge = RestoreException(RestoreFailure.tooLarge);
const _maxIdLength = 200;
const _recurrences = {'none', 'monthly', 'yearly'};
const _photoExtensions = {'jpg', 'png', 'webp', 'heic'};

/// A validated export ZIP. Nothing is written to disk and photos are only
/// decompressed when asked for, within [RestoreLimits].
class RestoreArchive {
  RestoreArchive._(this._files, this._limits);

  final Map<String, ZipFileHeader> _files;
  final RestoreLimits _limits;
  var _read = 0;

  String? exportedBy;
  String? anniversaryDate;
  String? timezone;
  List<MemoryEntry> entries = const [];
  List<Perspective> perspectives = const [];
  List<Profile> profiles = const [];
  List<String> openedCapsules = const [];
  List<Comment> comments = const [];
  List<DateIdea> dateIdeas = const [];
  List<Reaction> reactions = const [];
  Map<String, String> covers = const {};
  Map<DayField, Map<String, String>> details = const {};
  Map<String, String> descriptions = const {};

  static RestoreArchive parse(
    InputStream input, {
    RestoreLimits limits = const RestoreLimits(),
  }) {
    if (input.length > limits.maxArchiveBytes) throw _tooLarge;
    try {
      final archive = RestoreArchive._(_index(input, limits), limits);
      archive._readManifest();
      archive._readData();
      return archive;
    } on RestoreException {
      rethrow;
    } catch (_) {
      throw _invalid;
    }
  }

  static Map<String, ZipFileHeader> _index(
    InputStream input,
    RestoreLimits limits,
  ) {
    final directory = ZipDirectory()..read(input, verify: true);
    if (directory.filePosition < 0) throw _invalid;
    if (directory.fileHeaders.length > limits.maxFiles) throw _tooLarge;
    final files = <String, ZipFileHeader>{};
    for (final header in directory.fileHeaders) {
      final name = header.filename;
      if (name.startsWith('/') ||
          name.contains(r'\') ||
          name.contains(':') ||
          name.split('/').contains('..') ||
          files.containsKey(name)) {
        throw _invalid;
      }
      files[name] = header;
    }
    return files;
  }

  Uint8List? _file(String name, int maxBytes) {
    final header = _files[name];
    if (header == null) return null;
    final size = header.uncompressedSize;
    if (size < 0 || size > maxBytes) throw _tooLarge;
    _read += size;
    if (_read > _limits.maxTotalBytes) throw _tooLarge;
    try {
      final file = header.file!
        ..verify = true
        ..throwOnError = true;
      if (file.compressionMethod != CompressionType.none &&
          file.compressionMethod != CompressionType.deflate) {
        throw _invalid;
      }
      final content = file.getStream().toUint8List();
      if (content.length != size) throw _invalid;
      return content;
    } on RestoreException {
      rethrow;
    } catch (_) {
      throw _invalid;
    }
  }

  Uint8List? photo(String path) {
    for (final extension in _photoExtensions) {
      final found = _file('$path.$extension', _limits.maxPhotoBytes);
      if (found != null) return isImage(found) ? found : null;
    }
    return null;
  }

  Uint8List? inlinePhoto(String encoded) {
    if (encoded.length > _limits.maxPhotoBytes * 4 ~/ 3 + 4) throw _tooLarge;
    try {
      final bytes = base64Decode(encoded);
      return isImage(bytes) ? bytes : null;
    } on FormatException {
      return null;
    }
  }

  Iterable<({String id, String path})> get unattached sync* {
    for (final name in _files.keys) {
      final parts = name.split('/');
      if (parts.length != 2 || parts.first != 'unattached') continue;
      final id = parts.last.split('.').first;
      if (Uuid.isValidUUID(fromString: id)) {
        yield (id: id, path: 'unattached/$id');
      }
    }
  }

  void _readManifest() {
    final bytes = _file('manifest.json', _limits.maxDataBytes);
    if (bytes != null) _checkVersion(_object(jsonDecode(utf8.decode(bytes))));
  }

  void _readData() {
    final bytes = _file('data.json', _limits.maxDataBytes);
    if (bytes == null) throw _invalid;
    final json = _object(jsonDecode(utf8.decode(bytes)));
    _checkVersion(json);
    final couple = _object(json['couple']);
    exportedBy = json['exportedBy'] == null ? null : _id(json['exportedBy']);
    anniversaryDate = _optionalDay(couple['anniversaryDate']);
    timezone = couple['timezone'] as String?;
    entries = [for (final item in json['entries'] as List) _entry(item)];
    perspectives = [
      for (final item in json['perspectives'] as List) _perspective(item),
    ];
    profiles = [
      for (final item in json['profiles'] as List)
        Profile.fromJson(_object(item)),
    ];
    openedCapsules = [for (final id in json['openedCapsules'] as List) _id(id)];
    dateIdeas = [
      for (final item in json['dateIdeas'] as List? ?? const [])
        _dateIdea(item),
    ];
    comments = [
      for (final item in json['comments'] as List? ?? const []) _comment(item),
    ];
    reactions = [
      for (final item in json['reactions'] as List? ?? const [])
        _reaction(item),
    ];
    covers = {
      for (final item in json['days'] as List)
        if (_object(item)['cover'] case final String cover)
          _day(_object(item)['date']): cover,
    };
    details = {
      for (final field in DayField.values)
        field: {
          for (final item in json['days'] as List)
            if (_object(item)[field.name] case final String value)
              _day(_object(item)['date']): value,
        },
    };
    descriptions = Map<String, String>.from(
      json['photoDescriptions'] as Map? ?? const <String, String>{},
    );
  }

  static void _checkVersion(Map<String, dynamic> json) {
    final version = json['schemaVersion'];
    if (version is! int || version < 1) throw _invalid;
    if (version > exportSchemaVersion) {
      throw const RestoreException(RestoreFailure.newerVersion);
    }
  }

  static Map<String, dynamic> _object(Object? value) =>
      Map<String, dynamic>.from(value as Map);

  static String _id(Object? value) {
    if (value is! String || value.length > _maxIdLength) throw _invalid;
    if (value.contains('/') || value.contains(r'\')) throw _invalid;
    return value;
  }

  static String _day(Object? value) {
    if (value is! String ||
        DateTime.parse(value).toIso8601String().substring(0, 10) != value) {
      throw _invalid;
    }
    return value;
  }

  static String? _optionalDay(Object? value) =>
      value == null ? null : _day(value);

  static MemoryEntry _entry(Object? value) {
    final json = _object(value);
    if (_id(json['id']).isEmpty ||
        !EntryKind.values.any((kind) => kind.name == json['kind']) ||
        !Visibility.values.any((v) => v.name == json['visibility']) ||
        !_recurrences.contains(json['recurrence'])) {
      throw _invalid;
    }
    _id(json['authorId']);
    _day(json['day']);
    _optionalDay(json['revealDate']);
    DateTime.parse(json['createdAt'] as String);
    if (json['deletedAt'] case final Object deletedAt) {
      DateTime.parse(deletedAt as String);
    }
    for (final photo in [
      ...json['photos'] as List,
      ...json['photoUrls'] as List,
    ]) {
      if (photo is! String) throw _invalid;
      final id = mediaIdOf(photo);
      if (id != null && !Uuid.isValidUUID(fromString: id)) throw _invalid;
    }
    return MemoryEntry.fromJson(json);
  }

  static DateIdea _dateIdea(Object? value) {
    final json = _object(value);
    _optionalDay(json['plannedDate']);
    final idea = DateIdea.fromJson(json);
    if (!Uuid.isValidUUID(fromString: idea.id) ||
        idea.title.trim().isEmpty ||
        idea.title.runes.length > maxDateIdeaTitleLength ||
        idea.details.runes.length > maxDateIdeaDetailsLength) {
      throw _invalid;
    }
    return idea;
  }

  static Comment _comment(Object? value) {
    final json = _object(value);
    _id(json['authorId']);
    _id(json['entryId']);
    final comment = Comment.fromJson(json);
    if (_id(comment.id).isEmpty ||
        comment.body.trim().isEmpty ||
        comment.body.runes.length > maxCommentLength) {
      throw _invalid;
    }
    return comment;
  }

  static Reaction _reaction(Object? value) {
    final json = _object(value);
    _id(json['authorId']);
    _id(json['entryId']);
    return Reaction.fromJson(json);
  }

  static Perspective _perspective(Object? value) {
    final json = _object(value);
    _id(json['authorId']);
    _day(json['day']);
    return Perspective.fromJson(json);
  }
}

bool isImage(Uint8List bytes) {
  bool at(int offset, List<int> magic) =>
      bytes.length >= offset + magic.length &&
      Iterable<int>.generate(
        magic.length,
      ).every((i) => bytes[offset + i] == magic[i]);
  return at(0, const [0xff, 0xd8, 0xff]) ||
      at(0, const [0x89, 0x50, 0x4e, 0x47]) ||
      at(8, 'WEBP'.codeUnits) ||
      at(4, 'ftyp'.codeUnits);
}
