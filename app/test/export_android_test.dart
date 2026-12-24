import 'dart:collection';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_io.dart';
import 'package:lovely_app/data/models.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('lovely-android-export');
    final originalProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _TemporaryPathProvider(temp.path);
    addTearDown(() {
      PathProviderPlatform.instance = originalProvider;
      messenger.setMockMethodCallHandler(exportChannel, null);
      temp.deleteSync(recursive: true);
    });
  });

  test(
    'Android hands the ZIP to the save dialog and removes its copy',
    () async {
      late List<String> names;
      messenger.setMockMethodCallHandler(exportChannel, (call) async {
        expect(call.method, saveDocumentMethod);
        final arguments = call.arguments as Map<Object?, Object?>;
        final bytes = File(arguments['path']! as String).readAsBytesSync();
        names = [for (final file in ZipDecoder().decodeBytes(bytes)) file.name];
        return arguments['name'];
      });

      final saved = await saveExportFile('{}', null, true);

      expect(saved, startsWith('lovely-export-'));
      expect(names, ['data.json']);
      expect(temp.listSync(), isEmpty);
    },
  );

  test('Android reports nothing saved when the dialog is cancelled', () async {
    messenger.setMockMethodCallHandler(exportChannel, (call) async => null);

    expect(await saveExportFile('{}', null, true), isNull);
    expect(temp.listSync(), isEmpty);
  });

  test('Android surfaces a failed save and removes its copy', () async {
    messenger.setMockMethodCallHandler(
      exportChannel,
      (call) async => throw PlatformException(code: 'export_failed'),
    );

    await expectLater(
      saveExportFile('{}', null, true),
      throwsA(isA<PlatformException>()),
    );
    expect(temp.listSync(), isEmpty);
  });

  test('Android removes leftover exports before the next one', () async {
    File('${temp.path}/lovely-export-1.zip').writeAsBytesSync([1]);
    final other = File('${temp.path}/keep.zip')..writeAsBytesSync([1]);
    messenger.setMockMethodCallHandler(exportChannel, (call) async => null);

    await saveExportFile('{}', null, true);

    expect(temp.listSync().map((item) => item.uri), [other.uri]);
  });

  test('Android removes its copy when building the ZIP fails', () async {
    final data = AppData(
      entries: [
        MemoryEntry(
          id: 'broken',
          day: '2026-12-12',
          photos: _UnreadablePhotos(),
          createdAt: DateTime.utc(2026, 12, 12),
        ),
      ],
    );

    await expectLater(saveExportFile('{}', data, true), throwsStateError);
    expect(temp.listSync(), isEmpty);
  });
}

class _UnreadablePhotos extends ListBase<String> {
  @override
  int length = 1;

  @override
  String operator [](int index) => throw StateError('unreadable');

  @override
  void operator []=(int index, String value) {}
}

class _TemporaryPathProvider extends PathProviderPlatform {
  _TemporaryPathProvider(this.path);

  final String path;

  @override
  Future<String?> getTemporaryPath() async => path;
}
