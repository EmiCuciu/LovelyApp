import 'dart:math';

class SyncConfig {
  const SyncConfig({
    this.baseDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
    this.requestTimeout = const Duration(seconds: 30),
  });

  final Duration baseDelay;
  final Duration maxDelay;
  final Duration requestTimeout;

  Duration retryDelay(int attempt, Random random) {
    var delay = baseDelay;
    for (var i = 1; i < attempt && delay < maxDelay; i++) {
      delay *= 2;
    }
    if (delay > maxDelay) delay = maxDelay;
    final half = delay.inMilliseconds ~/ 2;
    return Duration(milliseconds: half + random.nextInt(half + 1));
  }
}
