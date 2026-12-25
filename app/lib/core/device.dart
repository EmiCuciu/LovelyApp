import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import 'export_io.dart'
    if (dart.library.js_interop) 'export_stub.dart'
    show exportChannel;

final deviceTimezoneProvider = FutureProvider<String?>((ref) async {
  try {
    return (await FlutterTimezone.getLocalTimezone()).identifier;
  } catch (error) {
    debugPrint('Lovely: could not load local timezone: ${error.runtimeType}');
    return null;
  }
});

final textShareProvider = Provider<Future<void> Function(String text)?>(
  (ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? (text) => exportChannel.invokeMethod<void>('shareText', {'text': text})
      : null,
);
