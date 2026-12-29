import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'export_channel.dart';
import 'picked_file.dart';
import 'restore_archive.dart';
import 'zip_input.dart';

typedef PickedZip = ({InputStream input, Future<void> Function() close});

const openDocumentMethod = 'openDocument';
const _tooLargeCode = 'too_large';

Future<PickedZip?> pickZip(RestoreLimits limits) async {
  final file = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? await _openAndroidDocument(limits)
      : await openFile(
          acceptedTypeGroups: const [
            XTypeGroup(label: 'ZIP', extensions: ['zip']),
          ],
        );
  if (file == null) return null;
  try {
    if (await file.length() > limits.maxArchiveBytes) {
      throw const RestoreException(RestoreFailure.tooLarge);
    }
    final input = await openZipInput(file);
    return (
      input: input,
      close: () async {
        await input.close();
        await discardPickedCopy(file.path);
      },
    );
  } catch (_) {
    await discardPickedCopy(file.path);
    rethrow;
  }
}

Future<XFile?> _openAndroidDocument(RestoreLimits limits) async {
  try {
    final path = await exportChannel.invokeMethod<String>(openDocumentMethod, {
      'maxBytes': limits.maxArchiveBytes,
    });
    return path == null ? null : XFile(path);
  } on PlatformException catch (error) {
    if (error.code != _tooLargeCode) rethrow;
    throw const RestoreException(RestoreFailure.tooLarge);
  }
}
