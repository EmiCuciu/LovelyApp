import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/encryption/database_key_store.dart';
import 'package:lovely_app/ui/startup_error_screen.dart';

void main() {
  test('the notice starts from the key-loss flag and can be dismissed', () {
    final container = ProviderContainer(
      overrides: [localKeyLostProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);

    expect(container.read(keyLossNoticeProvider), isTrue);
    container.read(keyLossNoticeProvider.notifier).dismiss();
    expect(container.read(keyLossNoticeProvider), isFalse);
  });

  test('no notice is shown when the key was not lost', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(keyLossNoticeProvider), isFalse);
  });

  test('the secure key store reads, writes and deletes the key', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const store = SecureDatabaseKeyStore();

    expect(await store.read(), isNull);
    await store.write('abc');
    expect(await store.read(), 'abc');
    await store.delete();
    expect(await store.read(), isNull);
  });

  testWidgets('a missing encryption library shows a clear error screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const StartupErrorApp(home: EncryptionUnavailableScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Secure storage is unavailable'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
