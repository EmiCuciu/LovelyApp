/// Unsupported platforms have no direct filesystem or browser download here.
Future<String?> saveExportFile(
  String content, [
  dynamic data,
  bool? isAndroid,
  dynamic loadMedia,
]) async => 'Export is not supported on this platform';
