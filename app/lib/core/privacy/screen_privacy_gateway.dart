import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Platform boundary for hiding the window content from the app switcher.
///
/// Android sets or clears the window's secure flag, which blanks the recents
/// thumbnail; other platforms are handled by the in-app privacy shield.
abstract class ScreenPrivacyGateway {
  Future<void> setContentProtected(bool protected);
}

class PlatformScreenPrivacyGateway implements ScreenPrivacyGateway {
  PlatformScreenPrivacyGateway({MethodChannel? channel, bool? isAndroid})
    : _channel = channel ?? const MethodChannel(channelName),
      _isAndroid = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  static const channelName = 'com.lovely.lovely_app/screen_privacy';
  static const setSecureMethod = 'setSecure';

  final MethodChannel _channel;
  final bool _isAndroid;

  @override
  Future<void> setContentProtected(bool protected) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>(setSecureMethod, protected);
    } on PlatformException catch (error) {
      debugPrint('Lovely: could not update screen privacy: $error');
    } on MissingPluginException catch (error) {
      debugPrint('Lovely: screen privacy channel is missing: $error');
    }
  }
}

final screenPrivacyGatewayProvider = Provider<ScreenPrivacyGateway>(
  (ref) => PlatformScreenPrivacyGateway(),
);
