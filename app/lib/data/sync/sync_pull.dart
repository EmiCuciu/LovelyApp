import '../local/database.dart';
import '../repositories/sync_remote.dart';
import 'inbox_writer.dart';
import 'sync_config.dart';

const _firstId = '00000000-0000-0000-0000-000000000000';

/// Fetches what changed on the server since the last pull, then compares the
/// ids the server lets this member see with the local ones, so entries that
/// became visible or hidden without a newer `updated_at` are not missed.
class SyncPull {
  SyncPull({
    required AppDatabase database,
    required SyncRemote remote,
    required this.config,
    DateTime Function() clock = DateTime.now,
  }) : _remote = remote,
       _inbox = InboxWriter(database, clock: clock);

  final SyncRemote _remote;
  final InboxWriter _inbox;
  final SyncConfig config;

  Future<bool> run(SyncSession session) async {
    var changed = await _inbox.applyProfiles(
      await _bounded(_remote.profiles()),
    );
    final couple = await _bounded(_remote.couple(session));
    if (couple != null) changed = await _inbox.applyCouple(couple) || changed;

    final cursor = await _inbox.cursor(session);
    var newest = cursor;
    DateTime? heldBack;

    Future<void> apply(List<RemoteEntry> entries) async {
      final result = await _inbox.apply(entries, session);
      changed = result.changed || changed;
      heldBack = _earlier(heldBack, result.heldBack);
    }

    var after = cursor == null
        ? null
        : RemoteCursor(cursor.subtract(config.pullOverlap), _firstId);
    while (true) {
      final page = await _bounded(
        _remote.entriesSince(session, after, config.pullPageSize),
      );
      if (page.isEmpty) break;
      await apply(page);
      after = RemoteCursor(page.last.updatedAt, page.last.id);
      if (newest == null || page.last.updatedAt.isAfter(newest)) {
        newest = page.last.updatedAt;
      }
    }

    final visible = <RemoteEntryRef>[];
    while (true) {
      final page = await _bounded(
        _remote.visibleEntries(
          session,
          visible.isEmpty ? null : visible.last.id,
          config.pullPageSize,
        ),
      );
      if (page.isEmpty) break;
      visible.addAll(page);
    }
    final missing = await _inbox.missing(visible, session);
    for (var i = 0; i < missing.length; i += config.pullPageSize) {
      await apply(
        await _bounded(
          _remote.entriesByIds(
            session,
            missing.skip(i).take(config.pullPageSize).toList(),
          ),
        ),
      );
    }
    changed =
        await _inbox.removeHidden({
          for (final entry in visible) entry.id,
        }, session) ||
        changed;

    String? afterMilestone;
    while (true) {
      final page = await _bounded(
        _remote.milestones(session, afterMilestone, config.pullPageSize),
      );
      if (page.isEmpty) break;
      changed = await _inbox.applyMilestones(page, session) || changed;
      afterMilestone = page.last.id;
    }

    final next = _earlier(newest, heldBack);
    if (next != null) await _inbox.saveCursor(session, next);
    return changed;
  }

  Future<T> _bounded<T>(Future<T> request) =>
      request.timeout(config.requestTimeout);

  DateTime? _earlier(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isBefore(b) ? a : b;
  }
}
