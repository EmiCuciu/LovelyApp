import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

typedef DeviceAuthPrompt = ({
  String reason,
  String title,
  String hint,
  String cancel,
});

enum DeviceAuthResult { success, failed, unavailable }

const _retryableCodes = {
  LocalAuthExceptionCode.authInProgress,
  LocalAuthExceptionCode.uiUnavailable,
  LocalAuthExceptionCode.userCanceled,
  LocalAuthExceptionCode.timeout,
  LocalAuthExceptionCode.systemCanceled,
  LocalAuthExceptionCode.temporaryLockout,
  LocalAuthExceptionCode.biometricLockout,
  LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable,
  LocalAuthExceptionCode.userRequestedFallback,
};

/// Platform boundary for verifying the device owner with biometrics, the device
/// PIN or Windows Hello.
abstract class DeviceAuthGateway {
  bool get isSupportedPlatform;

  Future<DeviceAuthResult> authenticate(DeviceAuthPrompt prompt);
}

/// [DeviceAuthGateway] backed by `local_auth`.
///
/// It answers [DeviceAuthResult.unavailable] only when the device has nothing
/// left to verify with, so a cancelled or locked out prompt never opens the app.
class PlatformDeviceAuthGateway implements DeviceAuthGateway {
  PlatformDeviceAuthGateway({LocalAuthentication? auth, bool? isSupported})
    : _auth = auth ?? LocalAuthentication(),
      isSupportedPlatform =
          isSupported ??
          (!kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.android ||
                  defaultTargetPlatform == TargetPlatform.windows));

  final LocalAuthentication _auth;

  @override
  final bool isSupportedPlatform;

  @override
  Future<DeviceAuthResult> authenticate(DeviceAuthPrompt prompt) async {
    try {
      final verified = await _auth.authenticate(
        localizedReason: prompt.reason,
        sensitiveTransaction: false,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: prompt.title,
            signInHint: prompt.hint,
            cancelButton: prompt.cancel,
          ),
        ],
      );
      return verified ? DeviceAuthResult.success : DeviceAuthResult.failed;
    } on LocalAuthException catch (error) {
      debugPrint('Lovely: device authentication: ${error.code.name}');
      if (_retryableCodes.contains(error.code)) return DeviceAuthResult.failed;
      return _afterError();
    } on PlatformException catch (error) {
      debugPrint('Lovely: device authentication failed: ${error.code}');
      return DeviceAuthResult.failed;
    } on MissingPluginException catch (error) {
      debugPrint('Lovely: device authentication is missing: $error');
      return DeviceAuthResult.failed;
    }
  }

  Future<DeviceAuthResult> _afterError() async {
    try {
      return await _auth.isDeviceSupported()
          ? DeviceAuthResult.failed
          : DeviceAuthResult.unavailable;
    } on PlatformException catch (error) {
      debugPrint('Lovely: device support check failed: ${error.code}');
      return DeviceAuthResult.failed;
    }
  }
}

final deviceAuthGatewayProvider = Provider<DeviceAuthGateway>(
  (ref) => PlatformDeviceAuthGateway(),
);
