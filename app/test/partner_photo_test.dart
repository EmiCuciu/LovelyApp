import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovely_app/app.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/ui/widgets.dart';

import 'test_support.dart';

const _partnerId = '33333333-3333-4333-8333-333333333333';
const _day = '2027-03-04';

final _photo = base64Encode(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpx'
    'mwAAAABJRU5ErkJggg==',
  ),
);

Finder _photos() => find.byWidgetPredicate(
  (widget) => widget is CircleAvatar && widget.backgroundImage is MemoryImage,
);

Future<void> _pump(WidgetTester tester, String route, Profile partner) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(500, 4000);
  addTearDown(tester.view.reset);
  final data = AppData(
    welcomeSeen: true,
    profiles: [
      const Profile(id: localProfileId),
      partner,
    ],
    entries: [
      MemoryEntry(
        id: 'note',
        day: _day,
        authorId: localProfileId,
        body: 'note',
        createdAt: DateTime(2027, 3, 4),
      ),
    ],
    comments: [
      Comment(
        id: 'comment',
        entryId: 'note',
        authorId: _partnerId,
        body: 'comment',
        createdAt: DateTime(2027, 3, 4),
      ),
    ],
  );
  final db = await openMemoryDatabase(seed: data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialAppDataProvider.overrideWithValue(data),
      ],
      child: const LovelyApp(),
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the Us screen shows the partner photo', (tester) async {
    await _pump(tester, '/us', Profile(id: _partnerId, avatar: _photo));

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('partnerAvatar')),
        matching: _photos(),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a partner without a photo gets a placeholder', (tester) async {
    await _pump(tester, '/us', const Profile(id: _partnerId));

    expect(_photos(), findsNothing);
    expect(find.byType(ProfileAvatar), findsNWidgets(3));
  });

  testWidgets('the day shows the partner photo on perspective and comment', (
    tester,
  ) async {
    await _pump(tester, '/day/$_day', Profile(id: _partnerId, avatar: _photo));

    expect(_photos(), findsNWidgets(2));
  });
}
