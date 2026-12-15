import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Lovely renders calendar with seeded demo data', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const LovelyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Calendar'), findsWidgets);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsWidgets);

    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    expect(find.text('Start exploring'), findsNothing);
  });

  test('AppData round trip keeps entries, visibility and capsules', () {
    final data = AppData.seed();
    final restored = AppData.decode(data.encode());
    expect(restored.entries.length, data.entries.length);
    expect(restored.entries.any((e) => e.kind == EntryKind.capsule), isTrue);
    expect(restored.entries.any((e) => e.visibility == Visibility.shared), isTrue);
    expect(restored.perspectives.length, 2);
  });
}
