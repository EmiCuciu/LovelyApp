import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_content.dart';
import 'package:lovely_app/core/export_io.dart';
import 'package:lovely_app/data/models.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Paths extends PathProviderPlatform {
  _Paths(this.directory);

  final Directory directory;

  @override
  Future<String?> getApplicationDocumentsPath() async => directory.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a desktop export that fails leaves no file behind', () async {
    final temp = Directory.systemTemp.createTempSync('lovely-export');
    addTearDown(() => temp.deleteSync(recursive: true));
    final original = PathProviderPlatform.instance;
    addTearDown(() => PathProviderPlatform.instance = original);
    PathProviderPlatform.instance = _Paths(temp);
    final data = AppData(
      entries: [
        MemoryEntry(
          id: 'note',
          day: '2026-12-12',
          photos: const ['media:one'],
          createdAt: DateTime.utc(2026, 12, 12),
        ),
      ],
    );

    await expectLater(
      saveExportFile(
        '{}',
        data,
        false,
        ExportMedia(load: (_) async => throw StateError('disk')),
      ),
      throwsStateError,
    );

    expect(temp.listSync(), isEmpty);
  });
}
