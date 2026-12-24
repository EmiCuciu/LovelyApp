class MediaConfig {
  const MediaConfig({
    this.thumbEdge = 320,
    this.displayEdge = 1600,
    this.thumbQuality = 75,
    this.displayQuality = 82,
    this.minQuality = 50,
    this.derivativeBudget = 600 * 1024,
    this.cacheLimit = 200 * 1024 * 1024,
    this.maxSourceBytes = 40 * 1024 * 1024,
    this.downloadTimeout = const Duration(seconds: 60),
  });

  final int thumbEdge;
  final int displayEdge;
  final int thumbQuality;
  final int displayQuality;
  final int minQuality;
  final int derivativeBudget;
  final int cacheLimit;
  final int maxSourceBytes;
  final Duration downloadTimeout;
}
