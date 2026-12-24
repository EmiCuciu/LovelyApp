import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/export_io.dart';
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
}

class _TemporaryPathProvider extends PathProviderPlatform {
  _TemporaryPathProvider(this.path);

  final String path;

  @override
  Future<String?> getTemporaryPath() async => path;
}
