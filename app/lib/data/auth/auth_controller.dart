import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_error.dart';
import '../../core/auth_config.dart';
import '../../core/push_notifications.dart';
import '../app_state.dart';
import '../media/media_providers.dart';
import '../remote/supabase_couple_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/couple_profile_repository.dart';
import '../repositories/profiles_repository.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_remote.dart';
import '../sync/outbox_reader.dart';
import '../sync/sync_account.dart';
import '../sync/sync_providers.dart';

final authRepositoryProvider = Provider<AuthRepository?>((ref) => null);

enum CoupleLink { unknown, none, pending, member }

class AuthStatus {
  const AuthStatus({
    this.user,
    this.recovering = false,
    this.couple = CoupleLink.unknown,
    this.coupleSkipped = false,
    this.notice,
  });

  final AuthUser? user;
  final bool recovering;
  final CoupleLink couple;
  final bool coupleSkipped;
  final AppErrorCode? notice;

  bool get signedIn => user != null;

  bool get coupleIncomplete =>
      couple == CoupleLink.none || couple == CoupleLink.pending;

  bool get needsCouple => signedIn && coupleIncomplete && !coupleSkipped;

  AuthStatus copyWith({
    AuthUser? user,
    bool? recovering,
    CoupleLink? couple,
    bool? coupleSkipped,
  }) => AuthStatus(
    user: user ?? this.user,
    recovering: recovering ?? this.recovering,
    couple: couple ?? this.couple,
    coupleSkipped: coupleSkipped ?? this.coupleSkipped,
    notice: notice,
  );

  AuthStatus withNotice(AppErrorCode? notice) => AuthStatus(
    user: user,
    recovering: recovering,
    couple: couple,
    coupleSkipped: coupleSkipped,
    notice: notice,
  );
}

const _deletionRefusals = {
  AppErrorCode.invalidCredentials,
  AppErrorCode.invalidData,
  AppErrorCode.rateLimited,
};

/// Follows the account session, keeps the local database bound to the first
/// account that signed in on it and clears that account's caches on sign-out.
class AuthController extends Notifier<AuthStatus> {
  Future<void> _events = Future<void>.value();
  String? _deletedUserId;

  SyncAccount get _account => SyncAccount(ref.read(databaseProvider));

  @override
  AuthStatus build() {
    final repository = ref.watch(authRepositoryProvider);
    if (repository == null) return const AuthStatus();
    final subscription = repository.events.listen(
      (event) => unawaited(_enqueue(event)),
      onError: (Object error) {
        if (error is AppException) state = state.withNotice(error.code);
      },
    );
    ref.onDispose(subscription.cancel);
    final user = repository.currentUser;
    unawaited(
      user == null ? _serial(_forgetLostAccount) : _enqueue(AuthEvent(user)),
    );
    return AuthStatus(user: user, coupleSkipped: user != null);
  }

  Future<void> signOut() async {
    await ref.read(pushRegistrationProvider).unregister();
    await ref.read(authRepositoryProvider)!.signOut();
    await _enqueue(const AuthEvent(null));
  }

  Future<bool> hasUnsynced() async {
    await ref.read(appDataProvider.notifier).pendingWrites;
    final queue = SyncQueueRepository(ref.read(databaseProvider));
    return sendableOperations(
      await queue.pending(),
    ).any((operation) => pushedEntityTypes.contains(operation.entityType));
  }

  Future<bool> hasLocalContent() async {
    await ref.read(appDataProvider.notifier).pendingWrites;
    final queue = SyncQueueRepository(ref.read(databaseProvider));
    return (await queue.pending()).any(
      (operation) =>
          contentEntityTypes.contains(operation.entityType) &&
          operation.failure != keptOnDeviceFailure,
    );
  }

  Future<String?> coupleId() => _account.coupleId();

  Future<void> coupleJoined(String coupleId, {bool asGuest = false}) async {
    final user = state.user;
    if (user == null) throw const AppException(AppErrorCode.notAuthenticated);
    if (asGuest) {
      await ref.read(appDataProvider.notifier).pendingWrites;
      await SyncQueueRepository(
        ref.read(databaseProvider),
      ).discard(CoupleProfileRepository.entityType);
    }
    await _dropEarlierMembership(user.id, await _joinedAt(user.id, coupleId));
    await _account.claim(SyncSession(userId: user.id, coupleId: coupleId));
    final couple = await _linkOf(coupleId, asGuest ? await pairing() : null);
    if (ref.mounted) state = state.copyWith(couple: couple);
  }

  Future<String?> pairing() async {
    final userId = state.user?.id;
    final coupleId = await _account.coupleId();
    if (userId == null || coupleId == null) return null;
    return ref
        .read(authRepositoryProvider)!
        .pairing(userId, coupleId)
        .timeout(ref.read(authConfigProvider).requestTimeout);
  }

  Future<void> leaveCouple() async {
    final coupleId = await _account.coupleId();
    if (coupleId == null) throw const AppException(AppErrorCode.notAMember);
    await ref.read(coupleRepositoryProvider).leaveCouple(coupleId);
    await _forgetSpace(state.user?.id);
    if (!ref.mounted) return;
    state = state.copyWith(couple: CoupleLink.none, coupleSkipped: true);
  }

  Future<void> reauthenticate(String password) async {
    final email = state.user?.email;
    if (email == null) {
      throw const AppException(AppErrorCode.notAuthenticated);
    }
    await ref
        .read(authRepositoryProvider)!
        .signIn(email: email, password: password);
  }

  Future<void> reopenInvite() => _serial(() async {
    final userId = state.user?.id;
    if (userId == null || await _account.coupleId() == null) {
      throw const AppException(AppErrorCode.notAMember);
    }
    await ref.read(appDataProvider.notifier).pendingWrites;
    final database = ref.read(databaseProvider);
    await database.transaction(() async {
      await ProfilesRepository(database).retirePartners(userId);
      await _account.unconfirm();
    });
    await ref.read(appDataProvider.notifier).reload();
    if (ref.mounted) state = state.copyWith(couple: CoupleLink.pending);
  });

  Future<void> refreshCouple() async {
    final userId = state.user?.id;
    if (userId == null || await _account.coupleId() == null) return;
    await _lookUpCouple(userId);
  }

  Future<void> deleteAccount(String password) => _serial(() async {
    final userId = state.user?.id;
    if (userId == null) {
      throw const AppException(AppErrorCode.notAuthenticated);
    }
    await _account.startDeletion(userId);
    try {
      await ref.read(syncEngineProvider)?.settled();
      await ref.read(authRepositoryProvider)!.deleteAccount(password);
    } on AppException catch (error) {
      if (_deletionRefusals.contains(error.code)) {
        await _abortDeletion();
        rethrow;
      }
      if (!await _resolveDeletion(userId)) rethrow;
      return;
    }
    await _finishDeletion(userId);
  });

  Future<void> forgetPreviousAccount() => _serial(() async {
    if (state.notice != AppErrorCode.otherAccount) return;
    await _forgetAccount();
    if (ref.mounted) state = state.withNotice(null);
  });

  Future<bool> _resolveDeletion(String userId) async {
    final repository = ref.read(authRepositoryProvider)!;
    final timeout = ref.read(authConfigProvider).requestTimeout;
    try {
      if (!await repository.accountExists().timeout(timeout)) {
        await _finishDeletion(userId);
        return true;
      }
      final boundCouple = (await _account.pendingDeletion())?.coupleId;
      if (boundCouple != null &&
          await repository.activeCoupleId(userId).timeout(timeout) == null) {
        await _forgetSpace(userId);
        if (ref.mounted) {
          state = state.copyWith(couple: CoupleLink.none, coupleSkipped: true);
        }
      }
      await _abortDeletion();
    } catch (error) {
      debugPrint('Lovely: deletion check failed: ${error.runtimeType}');
    }
    return false;
  }

  Future<void> _abortDeletion() async {
    await _account.endDeletion();
    unawaited(ref.read(syncEngineProvider)?.pull());
  }

  Future<void> _finishDeletion(String userId) async {
    _deletedUserId = userId;
    try {
      await ref.read(authRepositoryProvider)!.signOut();
    } on AppException catch (error) {
      debugPrint('Lovely: sign-out failed: ${error.code.backendCode}');
    }
    await _applySignedOut();
  }

  Future<void> _forgetLostAccount() async {
    if (await _account.pendingDeletion() != null) await _forgetAccount();
  }

  Future<void> _forgetAccount() async {
    await _forgetSpace(null, alsoDiscard: ProfilesRepository.entityType);
    await _account.unbind();
  }

  Future<void> _forgetSpace(
    String? keptProfileId, {
    String? alsoDiscard,
  }) async {
    final appData = ref.read(appDataProvider.notifier);
    await appData.pendingWrites;
    final database = ref.read(databaseProvider);
    await database.transaction(() async {
      final queue = SyncQueueRepository(database);
      await queue.detachContent(contentEntityTypes);
      await queue.discard(CoupleProfileRepository.entityType);
      if (alsoDiscard != null) await queue.discard(alsoDiscard);
      await ProfilesRepository(database).retirePartners(keptProfileId);
      await CoupleProfileRepository(database).forgetDetails();
      await _account.unconfirm();
      await _account.forgetMembership();
      await _account.forgetCouple();
    });
    await appData.reload();
  }

  Future<void> confirmCouple({
    required bool uploadLocal,
    String? pairing,
  }) async {
    final user = state.user;
    final coupleId = await _account.coupleId();
    if (user == null || coupleId == null) {
      throw const AppException(AppErrorCode.notAMember);
    }
    await ref.read(appDataProvider.notifier).pendingWrites;
    final joinedAt = await _joinedAt(user.id, coupleId);
    final database = ref.read(databaseProvider);
    await database.transaction(() async {
      if (!uploadLocal) {
        final queue = SyncQueueRepository(database);
        await queue.keepOnDevice(contentEntityTypes);
        await queue.discard(CoupleProfileRepository.entityType);
      }
      await _account.confirm(
        SyncSession(
          userId: user.id,
          coupleId: coupleId,
          pairing: pairing,
          joinedAt: joinedAt,
        ),
      );
    });
    if (!ref.mounted) return;
    state = state.copyWith(couple: CoupleLink.member);
    unawaited(ref.read(syncEngineProvider)?.pull());
  }

  Future<String?> _joinedAt(String userId, String coupleId) => ref
      .read(authRepositoryProvider)!
      .joinedAt(userId, coupleId)
      .timeout(ref.read(authConfigProvider).requestTimeout);

  Future<void> _dropEarlierMembership(String userId, String? joinedAt) async {
    if (await _account.isEarlierMembership(joinedAt)) {
      await _forgetSpace(userId);
    }
  }

  Future<CoupleLink> _linkOf(String coupleId, [String? pairing]) async =>
      await _account.isConfirmed(coupleId, pairing: pairing)
      ? CoupleLink.member
      : CoupleLink.pending;

  Future<void> finishRecovery() => _events = _events.then((_) async {
    await _account.endRecovery();
    if (ref.mounted) state = state.copyWith(recovering: false);
  });

  void skipCoupleSetup() => state = state.copyWith(coupleSkipped: true);

  void clearNotice() {
    if (state.notice != null) state = state.withNotice(null);
  }

  Future<void> _enqueue(AuthEvent event) {
    unawaited(_serial(() => _apply(event)).catchError((Object _) {}));
    return _events;
  }

  Future<void> _serial(Future<void> Function() action) {
    final result = _events.then((_) => action());
    _events = result.catchError((Object error) {
      debugPrint('Lovely: account update failed: ${error.runtimeType}');
    });
    return result;
  }

  Future<void> _apply(AuthEvent event) async {
    if (!ref.mounted) return;
    final user = event.user;
    if (user == null) return _applySignedOut();
    if (user.id == _deletedUserId) return;
    if (!await _account.claimUser(user.id)) {
      await ref.read(authRepositoryProvider)!.signOut();
      if (ref.mounted) {
        state = const AuthStatus(notice: AppErrorCode.otherAccount);
      }
      return;
    }
    if ((await _account.pendingDeletion())?.userId == user.id &&
        await _resolveDeletion(user.id)) {
      return;
    }
    if (!ref.mounted) return;
    if (event.recovery) await _account.startRecovery(user.id);
    final interrupted = await _account.isRecovering(user.id);
    if (!ref.mounted) return;
    final changed = state.user?.id != user.id;
    final lookUpCouple = changed || state.couple == CoupleLink.unknown;
    state = AuthStatus(
      user: user,
      recovering: interrupted,
      couple: changed ? CoupleLink.unknown : state.couple,
      coupleSkipped: !changed && state.coupleSkipped,
      notice: changed || event.recovery ? null : state.notice,
    );
    ref.read(appDataProvider.notifier).setWelcomeSeen();
    if (lookUpCouple) unawaited(_lookUpCouple(user.id));
  }

  Future<void> _applySignedOut() async {
    await _account.endRecovery();
    if (!ref.mounted) return;
    await _forgetLostAccount();
    if (!ref.mounted || !state.signedIn) return;
    state = AuthStatus(notice: state.notice);
    await ref.read(mediaLibraryProvider).clearCache();
    if (ref.mounted) ref.invalidate(mediaImageProvider);
  }

  Future<void> _lookUpCouple(String userId) async {
    CoupleLink couple;
    try {
      final coupleId = await ref
          .read(authRepositoryProvider)!
          .activeCoupleId(userId)
          .timeout(ref.read(authConfigProvider).requestTimeout);
      if (!ref.mounted || state.user?.id != userId) return;
      String? partner;
      if (coupleId == null) {
        if (await _account.coupleId() != null) await _forgetSpace(userId);
      } else {
        await _dropEarlierMembership(userId, await _joinedAt(userId, coupleId));
        await _account.claim(SyncSession(userId: userId, coupleId: coupleId));
      }
      if (coupleId != null) partner = await pairing();
      couple = coupleId == null
          ? CoupleLink.none
          : await _linkOf(coupleId, partner);
    } catch (error) {
      debugPrint('Lovely: couple lookup failed: ${error.runtimeType}');
      if (!ref.mounted) return;
      final bound = await _account.coupleId();
      couple = bound == null ? CoupleLink.unknown : await _linkOf(bound);
    }
    if (ref.mounted && state.user?.id == userId) {
      state = state.copyWith(couple: couple);
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthStatus>(
  AuthController.new,
);
