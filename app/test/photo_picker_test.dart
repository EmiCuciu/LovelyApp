import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:lovely_app/core/photo_picker.dart';

void main() {
  test('the Android picker is switched to the system photo picker', () {
    final original = ImagePickerPlatform.instance;
    addTearDown(() => ImagePickerPlatform.instance = original);
    final android = ImagePickerAndroid();
    ImagePickerPlatform.instance = android;

    useSystemPhotoPicker();

    expect(android.useAndroidPhotoPicker, isTrue);
  });
}
