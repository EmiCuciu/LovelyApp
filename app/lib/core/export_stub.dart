/// Web/other platforms have no direct filesystem path in this demo.
/// The caller still shows the export message; no file is written.
Future<String> saveExportFile(String content, [dynamic data]) async =>
    'browser download not wired in demo';
