import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/core/picked_file.dart';

void main() {
  for (final (platform, kept) in [
    (TargetPlatform.android, false),
    (TargetPlatform.iOS, false),
    (TargetPlatform.windows, true),
  ]) {
    test('the picked file on ${platform.name} is kept: $kept', () async {
      final temp = Directory.systemTemp.createTempSync('lovely-pick');
      addTearDown(() => temp.deleteSync(recursive: true));
      final file = File('${temp.path}/photo.jpg')..writeAsBytesSync([1]);
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await discardPickedCopy(file.path);

      expect(file.existsSync(), kept);
    });
  }
}
