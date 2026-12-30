import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_config.dart';

Stream<Uri> appLinks() async* {
  final links = AppLinks();
  final initial = await links.getInitialLink();
  if (initial != null) yield initial;
  yield* links.uriLinkStream;
}

final incomingLinksProvider = Provider<Stream<Uri>>(
  (ref) => const Stream.empty(),
);

final sharedLinksProvider = Provider<Stream<Uri>>(
  (ref) => ref.watch(incomingLinksProvider).asBroadcastStream(),
);

/// The invite code of the last opened invite link, until it is used.
class PendingInvite extends Notifier<String?> {
  @override
  String? build() {
    final config = ref.watch(authConfigProvider);
    final subscription = ref.watch(sharedLinksProvider).listen((uri) {
      if (uri.host != config.inviteHost) return;
      final code = config.inviteCode(uri.toString());
      if (code != null) state = code;
    }, onError: (Object _) {});
    ref.onDispose(subscription.cancel);
    return null;
  }

  void clear() => state = null;
}

final pendingInviteProvider = NotifierProvider<PendingInvite, String?>(
  PendingInvite.new,
);
