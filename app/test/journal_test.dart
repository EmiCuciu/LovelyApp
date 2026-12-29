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
  Widget home, {
  DateTime Function()? coupleToday,
}) async {
  final data = AppData(entries: entries);
  final db = await openMemoryDatabase(seed: data);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialAppDataProvider.overrideWithValue(data),
      todayProvider.overrideWith(_FixedToday.new),
      if (coupleToday != null)
        coupleTodayProvider.overrideWith((ref) => coupleToday()),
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
  DateTime Function()? coupleToday,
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
    coupleToday: coupleToday,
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

  testWidgets('a surprise is dated from a couple day ahead of the device', (
    tester,
  ) async {
    final container = await _pumpEditor(
      tester,
      [],
      kind: EntryKind.capsule,
      coupleToday: () => DateTime(2026, 12, 13),
    );

    await _tap(tester, find.byType(CheckboxListTile));
    await _tap(tester, find.text('Save memory'));

    expect(_saved(container).values.single.revealDate, '2026-12-14');
  });

  testWidgets('saving rechecks the date of a new surprise', (tester) async {
    var coupleDay = DateTime(2026, 12, 12);
    final container = await _pumpEditor(
      tester,
      [],
      kind: EntryKind.capsule,
      coupleToday: () => coupleDay,
    );

    await _tap(tester, find.byType(CheckboxListTile));
    coupleDay = DateTime(2026, 12, 13);
    container.invalidate(coupleTodayProvider);
    await _tap(tester, find.text('Save memory'));
    expect(_saved(container), isEmpty);

    await _tap(tester, find.text('OK'));
    await _tap(tester, find.text('Save memory'));
    expect(_saved(container).values.single.revealDate, '2026-12-14');
  });

  testWidgets('a revealed surprise keeps its date when edited', (tester) async {
    final container = await _pumpEditor(tester, [
      _entry(
        'old',
        kind: EntryKind.capsule,
        visibility: Visibility.secretCapsule,
      ).copyWith(revealDate: _day, capsuleVisibleToPartner: false),
    ], kind: EntryKind.capsule);

    await tester.enterText(find.byType(TextField), 'fixed typo');
    await _tap(tester, find.text('Save memory'));

    expect(_saved(container)['old']!.body, 'fixed typo');
    expect(_saved(container)['old']!.revealDate, _day);
  });

  for (final gone in [false, true]) {
    testWidgets('the editor saves nothing once its entry is '
        '${gone ? 'gone' : 'private'}', (tester) async {
      final entry = _entry(
        'date',
        kind: EntryKind.milestone,
        visibility: Visibility.shared,
        title: 'Ours',
      );
      final container = await _pumpEditor(tester, [
        entry,
      ], kind: EntryKind.milestone);
      final notifier = container.read(appDataProvider.notifier);

      gone
          ? notifier.deleteEntry('date')
          : notifier.addEntry(entry.copyWith(visibility: Visibility.private));
      await tester.enterText(find.byType(TextField).last, 'stale words');
      await _tap(tester, find.text('Save memory'));

      expect(find.textContaining('nothing was saved'), findsOneWidget);
      final saved = _saved(container).values.single;
      expect(saved.body, 'date text');
      expect(saved.isDeleted, gone);
      expect(saved.visibility, gone ? Visibility.shared : Visibility.private);
    });
  }

  for (final fromJournal in [false, true]) {
    for (final gone in [false, true]) {
      testWidgets('a share confirmed after the entry '
          '${gone ? 'was deleted' : 'changed'} is dropped, '
          'from the journal: $fromJournal', (tester) async {
        final entry = _entry('date', kind: EntryKind.milestone, title: 'Ours');
        final container = fromJournal
            ? await _pump(tester, [entry], const JournalScreen())
            : await _pumpEditor(tester, [entry], kind: EntryKind.milestone);
        if (fromJournal) {
          await _tap(tester, find.text('Share with partner'));
        } else {
          await _tap(tester, find.widgetWithText(ChoiceChip, 'Shared'));
          await _tap(tester, find.text('Save memory'));
        }
        final notifier = container.read(appDataProvider.notifier);

        gone
            ? notifier.deleteEntry('date')
            : notifier.addEntry(entry.copyWith(body: 'newer words'));
        await _tap(tester, find.text('Share'));

        expect(find.textContaining('nothing was saved'), findsOneWidget);
        final saved = _saved(container)['date']!;
        expect(saved.visibility, Visibility.private);
        expect(saved.body, gone ? 'date text' : 'newer words');
        expect(saved.isDeleted, gone);
      });
    }
  }

  for (final (visibleToPartner, expected) in [
    (true, Visibility.sealed),
    (false, Visibility.secretCapsule),
  ]) {
    testWidgets('a private capsule is shared as ${expected.name}', (
      tester,
    ) async {
      final container = await _pump(tester, [
        _entry('capsule', kind: EntryKind.capsule).copyWith(
          revealDate: '2027-01-01',
          capsuleVisibleToPartner: visibleToPartner,
        ),
      ], const JournalScreen());

      await _tap(tester, find.text('Share with partner'));
      await _tap(tester, find.text('Share'));

      expect(_saved(container)['capsule']!.visibility, expected);
    });
  }
}
