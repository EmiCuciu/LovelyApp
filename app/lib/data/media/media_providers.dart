import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_state.dart';
import '../models.dart';
import '../sync/sync_providers.dart';
import 'media_config.dart';
import 'media_library.dart';

final mediaConfigProvider = Provider<MediaConfig>((ref) => const MediaConfig());

final mediaLibraryProvider = Provider<MediaLibrary>(
  (ref) => MediaLibrary(
    ref.watch(databaseProvider),
    remote: ref.watch(syncRemoteProvider),
    config: ref.watch(mediaConfigProvider),
  ),
);

typedef MediaImageData = ({Uint8List? bytes, String description});

final mediaImageProvider = FutureProvider.autoDispose
    .family<MediaImageData, (String, MediaVariant)>((ref, key) async {
      final library = ref.watch(mediaLibraryProvider);
      final (id, variant) = key;
      return (
        bytes: await library.bytes(id, variant),
        description: await library.descriptionOf(id),
      );
    }, retry: (retryCount, error) => null);
