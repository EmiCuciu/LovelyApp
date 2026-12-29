import '../../core/app_error.dart';
import '../local/database.dart';
import '../models.dart';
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
      session,
    );
    final couple = await _bounded(_remote.couple(session));
    if (couple != null) changed = await _inbox.applyCouple(couple) || changed;

    final cursor = await _inbox.cursor(session);
    RemoteEntry? newest;
    RemoteEntry? heldBack;

    Future<void> apply(List<RemoteEntry> entries) async {
      final result = await _inbox.apply(entries, session);
      changed = result.changed || changed;
      heldBack = _earlier(heldBack, result.heldBack);
    }

    var after = cursor == null
        ? null
        : RemoteCursor(
            DateTime.parse(
              cursor,
            ).subtract(config.pullOverlap).toUtc().toIso8601String(),
            _firstId,
          );
    while (true) {
      final page = await _bounded(
        _remote.entriesSince(session, after, config.pullPageSize),
      );
      if (page.isEmpty) break;
      await apply(page);
      final last = page.last;
      if (after != null &&
          after.updatedAt == last.stamp &&
          after.id == last.id) {
        break;
      }
      after = RemoteCursor(last.stamp, last.id);
      newest = last;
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
    await _requireMembership(session);
    final missing = [
      ...await _inbox.missing(visible, session),
      ...await _inbox.unreadSealedCapsules(session),
    ];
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

    final media = <RemoteMedia>[];
    while (true) {
      final page = await _bounded(
        _remote.media(
          session,
          media.isEmpty ? null : media.last.id,
          config.pullPageSize,
        ),
      );
      if (page.isEmpty) break;
      media.addAll(page);
    }
    final dateIdeas = <DateIdea>[];
    while (true) {
      final page = await _bounded(
        _remote.dateIdeas(
          session,
          dateIdeas.isEmpty ? null : dateIdeas.last.id,
          config.pullPageSize,
        ),
      );
      if (page.isEmpty) break;
      dateIdeas.addAll(page);
    }
    final comments = <RemoteComment>[];
    while (true) {
      final page = await _bounded(
        _remote.comments(
          session,
          comments.isEmpty ? null : comments.last.id,
          config.pullPageSize,
        ),
      );
      if (page.isEmpty) break;
      comments.addAll(page);
    }
    final reactions = <RemoteReaction>[];
    while (true) {
      final page = await _bounded(
        _remote.reactions(
          session,
          reactions.isEmpty ? null : reactions.last.id,
          config.pullPageSize,
        ),
      );
      if (page.isEmpty) break;
      reactions.addAll(page);
    }
    await _requireMembership(session);
    changed = await _inbox.applyMedia(media, session) || changed;
    changed = await _inbox.applyDateIdeas(dateIdeas) || changed;
    changed = await _inbox.applyComments(comments, session) || changed;
    changed = await _inbox.applyReactions(reactions, session) || changed;

    String? afterCover;
    while (true) {
      final page = await _bounded(
        _remote.dayCovers(session, afterCover, config.pullPageSize),
      );
      if (page.isEmpty) break;
      changed = await _inbox.applyDayCovers(page, session) || changed;
      afterCover = page.last.id;
    }

    String? afterDetail;
    while (true) {
      final page = await _bounded(
        _remote.dayDetails(session, afterDetail, config.pullPageSize),
      );
      if (page.isEmpty) break;
      changed = await _inbox.applyDayDetails(page) || changed;
      afterDetail = page.last.id;
    }

    final next = _earlier(newest, heldBack)?.stamp;
    if (next != null) await _inbox.saveCursor(session, next);
    return changed;
  }

  Future<void> _requireMembership(SyncSession session) async {
    final current = await _bounded(_remote.session());
    if (current?.coupleId != session.coupleId ||
        current?.joinedAt != session.joinedAt) {
      throw const AppException(AppErrorCode.notAMember);
    }
  }

  Future<T> _bounded<T>(Future<T> request) =>
      request.timeout(config.requestTimeout);

  RemoteEntry? _earlier(RemoteEntry? a, RemoteEntry? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.updatedAt.isBefore(b.updatedAt) ? a : b;
  }
}
