import 'dart:io';

import 'package:flutter/foundation.dart';

Future<void> discardPickedCopy(String path) async {
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return;
  }
  try {
    await File(path).delete();
  } on FileSystemException catch (error) {
    debugPrint('Lovely: picked copy not removed: ${error.runtimeType}');
  }
}
