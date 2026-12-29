import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovely_app/data/app_state.dart';
import 'package:lovely_app/data/local/ids.dart';
import 'package:lovely_app/data/models.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:lovely_app/ui/add_sheet.dart';
import 'package:lovely_app/ui/journal_screen.dart';

import 'test_support.dart';

const _day = '2026-12-12';

class _FixedToday extends TodayNotifier {
  @override
  DateTime build() => DateTime(2026, 12, 12);
}

MemoryEntry _entry(
  String id, {
  EntryKind kind = EntryKind.note,
  Visibility visibility = Visibility.private,
  String authorId = localProfileId,
  String title = '',
  DateTime? deletedAt,
}) => MemoryEntry(
  id: id,
  day: _day,
  kind: kind,
  authorId: authorId,
  visibility: visibility,
  body: '$id text',
  title: title,
  createdAt: DateTime.utc(2026, 12, 1),
  deletedAt: deletedAt,
);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  List<MemoryEntry> entries,
  Widget home,
) async {
  final data = AppData(entries: entries);
  final db = await openMemoryDatabase(seed: data);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(data),
      todayProvider.overrideWith(_FixedToday.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<ProviderContainer> _pumpEditor(
  WidgetTester tester,
  List<MemoryEntry> entries, {
  EntryKind? kind,
}) async {
  final container = await _pump(
    tester,
    entries,
    Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => showAddSheet(context, _day, kind: kind),
          child: const Text('Open editor'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open editor'));
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<String, MemoryEntry> _saved(ProviderContainer container) => {
  for (final entry in container.read(appDataProvider).entries) entry.id: entry,
};

void main() {
  testWidgets('the journal lists only your own live private entries', (
    tester,
  ) async {
    await _pump(tester, [
      _entry('mine'),
      _entry('shared', visibility: Visibility.shared),
      _entry('theirs', authorId: localPartnerProfileId),
      _entry('binned', deletedAt: DateTime.utc(2026, 12, 2)),
    ], const JournalScreen());

    expect(find.text('mine text'), findsOneWidget);
    expect(find.text('shared text'), findsNothing);
    expect(find.text('theirs text'), findsNothing);
    expect(find.text('binned text'), findsNothing);
  });

  for (final confirm in [false, true]) {
    testWidgets('sharing from the journal, confirmed: $confirm', (
      tester,
    ) async {
      final container = await _pump(tester, [
        _entry('mine'),
      ], const JournalScreen());

      await _tap(tester, find.text('Share with partner'));
      await _tap(tester, find.text(confirm ? 'Share' : 'Cancel'));

      expect(
        _saved(container)['mine']!.visibility,
        confirm ? Visibility.shared : Visibility.private,
      );
    });
  }

  testWidgets('a journal edit stays private and offers no other visibility', (
    tester,
  ) async {
    final container = await _pump(tester, [
      _entry('first'),
      _entry('second'),
    ], const JournalScreen());

    await _tap(tester, find.text('Edit').last);
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.enterText(find.byType(TextField), 'rewritten');
    await _tap(tester, find.text('Save memory'));

    final saved = _saved(container);
    expect(saved['second']!.body, 'rewritten');
    expect(saved['second']!.visibility, Visibility.private);
    expect(saved['first']!.body, 'first text');
  });

  testWidgets('writing today creates a private note beside the shared one', (
    tester,
  ) async {
    final container = await _pump(tester, [
      _entry('shared', visibility: Visibility.shared),
    ], const JournalScreen());

    await _tap(tester, find.text('Write today'));
    await tester.enterText(find.byType(TextField), 'dear diary');
    await _tap(tester, find.text('Save memory'));

    final written = _saved(
      container,
    ).values.singleWhere((e) => e.id != 'shared');
    expect(written.visibility, Visibility.private);
    expect(written.day, _day);
    expect(_saved(container)['shared']!.body, 'shared text');
  });

  testWidgets('deleting from the journal moves the entry to trash', (
    tester,
  ) async {
    final container = await _pump(tester, [
      _entry('mine'),
    ], const JournalScreen());

    await _tap(tester, find.text('Delete'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Delete'));

    expect(_saved(container)['mine']!.isDeleted, isTrue);
  });

  testWidgets('the day editor does not load a journal note', (tester) async {
    final container = await _pumpEditor(tester, [_entry('mine')]);

    expect(find.text('mine text'), findsNothing);
    await tester.enterText(find.byType(TextField), 'for both');
    await _tap(tester, find.text('Save memory'));

    final saved = _saved(container);
    expect(saved, hasLength(2));
    expect(saved['mine']!.visibility, Visibility.private);
  });

  for (final confirm in [false, true]) {
    testWidgets('the day editor asks before sharing, confirmed: $confirm', (
      tester,
    ) async {
      final container = await _pumpEditor(tester, [
        _entry('date', kind: EntryKind.milestone, title: 'Ours'),
      ], kind: EntryKind.milestone);

      await _tap(tester, find.widgetWithText(ChoiceChip, 'Shared'));
      await _tap(tester, find.text('Save memory'));
      await _tap(tester, find.text(confirm ? 'Share' : 'Cancel').last);

      expect(
        _saved(container)['date']!.visibility,
        confirm ? Visibility.shared : Visibility.private,
      );
    });
  }

  testWidgets('a new surprise opens after today at the earliest', (
    tester,
  ) async {
    final container = await _pumpEditor(tester, [], kind: EntryKind.capsule);

    await _tap(tester, find.byType(CheckboxListTile));
    await _tap(tester, find.text('Save memory'));

    final surprise = _saved(container).values.single;
    expect(surprise.visibility, Visibility.secretCapsule);
    expect(surprise.revealDate, '2026-12-13');
  });
}
