import 'dart:convert';

import 'package:http/http.dart' as http;

const _feedUrlDefine = String.fromEnvironment('UPDATE_FEED_URL');
const _pageUrlDefine = String.fromEnvironment('UPDATE_PAGE_URL');
const _releaseVersionDefine = String.fromEnvironment('APP_RELEASE_VERSION');

/// Where a build distributed outside stores looks for newer releases.
class UpdateConfig {
  const UpdateConfig({
    required this.feedUrl,
    required this.pageUrl,
    this.releaseVersion = '',
    this.interval = const Duration(days: 1),
    this.timeout = const Duration(seconds: 10),
    this.maxResponseBytes = 1024 * 1024,
  });

  final Uri feedUrl;
  final Uri pageUrl;
  final String releaseVersion;
  final Duration interval;
  final Duration timeout;
  final int maxResponseBytes;

  static UpdateConfig? fromDefines({
    required String feedUrl,
    required String pageUrl,
    String releaseVersion = '',
    bool web = false,
  }) {
    final feed = _httpsUri(feedUrl);
    final page = _httpsUri(pageUrl);
    if (web || feed == null || page == null) return null;
    return UpdateConfig(
      feedUrl: feed,
      pageUrl: page,
      releaseVersion: releaseVersion.trim(),
    );
  }

  static Uri? _httpsUri(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }
}

UpdateConfig? readUpdateConfig({required bool web}) => UpdateConfig.fromDefines(
  feedUrl: _feedUrlDefine,
  pageUrl: _pageUrlDefine,
  releaseVersion: _releaseVersionDefine,
  web: web,
);

class AppVersion implements Comparable<AppVersion> {
  const AppVersion._(this.major, this.minor, this.patch, this.candidate);

  static final _pattern = RegExp(
    r'^v?(\d{1,4})\.(\d{1,4})\.(\d{1,4})(?:-rc\.(\d{1,4}))?(?:\+\d{1,9})?$',
  );

  final int major;
  final int minor;
  final int patch;
  final int? candidate;

  static AppVersion? tryParse(Object? value) {
    if (value is! String) return null;
    final match = _pattern.firstMatch(value);
    if (match == null) return null;
    final candidate = match.group(4);
    return AppVersion._(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      candidate == null ? null : int.parse(candidate),
    );
  }

  @override
  int compareTo(AppVersion other) {
    for (final (mine, theirs) in [
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
      (candidate ?? 10000, other.candidate ?? 10000),
    ]) {
      if (mine != theirs) return mine.compareTo(theirs);
    }
    return 0;
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  String toString() =>
      '$major.$minor.$patch${candidate == null ? '' : '-rc.$candidate'}';
}

typedef ReleaseInfo = ({AppVersion latest, AppVersion? minSupported});

final _minSupportedLine = RegExp(
  r'^min-supported-version:[ \t]*(\S+)[ \t\r]*$',
  multiLine: true,
);

ReleaseInfo? parseRelease(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (decoded is! Map) return null;
  final latest = AppVersion.tryParse(decoded['tag_name']);
  if (latest == null) return null;
  final body = decoded['body'];
  return (
    latest: latest,
    minSupported: body is String
        ? AppVersion.tryParse(_minSupportedLine.firstMatch(body)?.group(1))
        : null,
  );
}

/// Reads the latest release from the configured feed without sending any data
/// about the user; every failure yields null.
class ReleaseFeed {
  const ReleaseFeed(this._client, this._config);

  final http.Client _client;
  final UpdateConfig _config;

  Future<ReleaseInfo?> latest() async {
    try {
      return await _read().timeout(_config.timeout);
    } on Exception {
      return null;
    }
  }

  Future<ReleaseInfo?> _read() async {
    final request = http.Request('GET', _config.feedUrl)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    final response = await _client.send(request);
    if (response.statusCode != 200) return null;
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      bytes.addAll(chunk);
      if (bytes.length > _config.maxResponseBytes) return null;
    }
    return parseRelease(utf8.decode(bytes));
  }
}
