import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lovely_app/core/app_update.dart';

AppVersion _v(String value) => AppVersion.tryParse(value)!;

UpdateConfig _config({
  Duration timeout = const Duration(seconds: 10),
  int maxResponseBytes = 1000,
}) => UpdateConfig(
  feedUrl: Uri.parse('https://api.example.com/latest'),
  pageUrl: Uri.parse('https://example.com/releases'),
  timeout: timeout,
  maxResponseBytes: maxResponseBytes,
);

void main() {
  group('version comparison', () {
    test('orders numerically, not alphabetically', () {
      expect(_v('1.10.0').isNewerThan(_v('1.9.9')), isTrue);
      expect(_v('2.0.0').isNewerThan(_v('1.99.99')), isTrue);
      expect(_v('1.0.2').isNewerThan(_v('1.0.1')), isTrue);
      expect(_v('1.0.1').isNewerThan(_v('1.0.2')), isFalse);
    });

    test('ignores the tag prefix and the build number', () {
      expect(_v('v1.2.3').compareTo(_v('1.2.3+7')), 0);
    });

    test('a release candidate comes before its final release', () {
      expect(_v('1.0.0').isNewerThan(_v('1.0.0-rc.2')), isTrue);
      expect(_v('1.0.0-rc.2').isNewerThan(_v('1.0.0-rc.1')), isTrue);
      expect('${_v('v1.0.0-rc.1')}', '1.0.0-rc.1');
    });

    test('rejects anything that is not a release version', () {
      for (final value in [
        null,
        7,
        '',
        '1.0',
        'latest',
        '1.0.0-beta',
        '1.0.0 ',
        'v1.0.0/../../evil',
        '99999.0.0',
      ]) {
        expect(AppVersion.tryParse(value), isNull, reason: '$value');
      }
    });
  });

  group('configuration', () {
    UpdateConfig? read({
      String feed = 'https://api.example.com/latest',
      String page = 'https://example.com/releases',
      bool web = false,
    }) => UpdateConfig.fromDefines(
      feedUrl: feed,
      pageUrl: page,
      releaseVersion: ' 1.0.0-rc.1 ',
      web: web,
    );

    test('is read from two HTTPS addresses', () {
      final config = read()!;
      expect(config.feedUrl.host, 'api.example.com');
      expect(config.pageUrl.host, 'example.com');
      expect(config.releaseVersion, '1.0.0-rc.1');
    });

    test('is off on the web and without usable addresses', () {
      expect(read(web: true), isNull);
      for (final bad in ['', 'http://example.com', 'https://', 'file:///x']) {
        expect(read(feed: bad), isNull, reason: bad);
        expect(read(page: bad), isNull, reason: bad);
      }
    });

    test('a build without the defines never checks', () {
      expect(readUpdateConfig(web: false), isNull);
    });
  });

  group('release metadata', () {
    test('keeps only the version and the minimum supported version', () {
      final release = parseRelease(
        jsonEncode({
          'tag_name': 'v1.2.0',
          'html_url': 'https://evil.example.com',
          'body': 'Notes\r\nmin-supported-version: 1.1.0\r\nMore',
        }),
      )!;
      expect('${release.latest}', '1.2.0');
      expect('${release.minSupported}', '1.1.0');
    });

    test('the minimum is optional and must be a version', () {
      for (final body in [null, 7, 'Notes', 'min-supported-version: soon']) {
        final release = parseRelease(
          jsonEncode({'tag_name': 'v1.2.0', 'body': body}),
        )!;
        expect(release.minSupported, isNull, reason: '$body');
      }
    });

    test('anything else is ignored', () {
      for (final json in ['<html>', '[]', '{}', '{"tag_name":"nightly"}']) {
        expect(parseRelease(json), isNull, reason: json);
      }
    });
  });

  group('release feed', () {
    Future<ReleaseInfo?> read(
      Future<http.Response> Function(http.Request) handler, {
      UpdateConfig? config,
    }) => ReleaseFeed(MockClient(handler), config ?? _config()).latest();

    test('asks the configured address and sends nothing about us', () async {
      late http.Request sent;
      final release = await read((request) async {
        sent = request;
        return http.Response('{"tag_name":"v1.2.0"}', 200);
      });
      expect('${release!.latest}', '1.2.0');
      expect(sent.method, 'GET');
      expect(sent.url, _config().feedUrl);
      expect(sent.headers, {'Accept': 'application/json'});
      expect(sent.body, isEmpty);
      expect(sent.followRedirects, isFalse);
    });

    test('ignores errors, oversized answers and silence', () async {
      const ok = '{"tag_name":"v1.2.0"}';
      expect(await read((_) async => http.Response(ok, 404)), isNull);
      expect(
        await read((_) async => throw http.ClientException('offline')),
        isNull,
      );
      expect(
        await read(
          (_) async => http.Response(ok, 200),
          config: _config(maxResponseBytes: 5),
        ),
        isNull,
      );
      expect(
        await read(
          (_) => Completer<http.Response>().future,
          config: _config(timeout: const Duration(milliseconds: 10)),
        ),
        isNull,
      );
    });
  });
}
