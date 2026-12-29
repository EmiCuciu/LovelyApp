import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:lovely_app/core/app_error.dart';
import 'package:lovely_app/core/app_error_messages.dart';
import 'package:lovely_app/data/remote/supabase_error_mapper.dart';
import 'package:lovely_app/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapSupabaseError', () {
    const cases = {
      'couple_full': ('23514', AppErrorCode.coupleFull),
      'invite_used': ('23505', AppErrorCode.inviteUsed),
      'invite_expired': ('22023', AppErrorCode.inviteExpired),
      'invite_invalid': ('P0002', AppErrorCode.inviteInvalid),
      'already_in_couple': ('23505', AppErrorCode.alreadyInCouple),
      'not_a_member': ('42501', AppErrorCode.notAMember),
      'not_authenticated': ('42501', AppErrorCode.notAuthenticated),
    };

    for (final entry in cases.entries) {
      test('maps ${entry.key}', () {
        final error = PostgrestException(
          message: entry.key,
          code: entry.value.$1,
        );

        final mapped = mapSupabaseError(error);

        expect(mapped.code, entry.value.$2);
        expect(mapped.cause, error);
      });
    }

    test('tells apart errors that share one SQLSTATE', () {
      final notMember = mapSupabaseError(
        const PostgrestException(message: 'not_a_member', code: '42501'),
      );
      final notAuthenticated = mapSupabaseError(
        const PostgrestException(message: 'not_authenticated', code: '42501'),
      );

      expect(notMember.code, isNot(notAuthenticated.code));
    });

    test('ignores surrounding whitespace in the message', () {
      final mapped = mapSupabaseError(
        const PostgrestException(message: ' couple_full ', code: '23514'),
      );

      expect(mapped.code, AppErrorCode.coupleFull);
    });

    test('maps an expired token to not authenticated', () {
      final mapped = mapSupabaseError(
        const PostgrestException(message: 'JWT expired', code: 'PGRST301'),
      );

      expect(mapped.code, AppErrorCode.notAuthenticated);
    });

    test('maps a rejected or missing auth session to not authenticated', () {
      final errors = <AuthException>[
        const AuthException('Invalid Refresh Token', statusCode: '401'),
        const AuthException('forbidden', statusCode: '403'),
        AuthSessionMissingException(),
      ];

      for (final error in errors) {
        expect(mapSupabaseError(error).code, AppErrorCode.notAuthenticated);
      }
    });

    test('maps other auth failures to unknown', () {
      final mapped = mapSupabaseError(
        const AuthException('rate limited', statusCode: '429'),
      );

      expect(mapped.code, AppErrorCode.unknown);
    });

    test('maps unrecognised postgres errors to unknown', () {
      final mapped = mapSupabaseError(
        const PostgrestException(message: 'cross_couple_mismatch'),
      );

      expect(mapped.code, AppErrorCode.unknown);
    });

    test('maps refusals and invalid data by SQLSTATE', () {
      const cases = {
        '42501': AppErrorCode.permissionDenied,
        '23514': AppErrorCode.invalidData,
        '22P02': AppErrorCode.invalidData,
        'PGRST202': AppErrorCode.unknown,
        '40001': AppErrorCode.unknown,
      };
      for (final entry in cases.entries) {
        final mapped = mapSupabaseError(
          PostgrestException(message: 'other', code: entry.key),
        );

        expect(mapped.code, entry.value, reason: entry.key);
      }
    });

    test('maps non-postgres failures to unknown and keeps the cause', () {
      final cause = StateError('offline');

      final mapped = mapSupabaseError(cause);

      expect(mapped.code, AppErrorCode.unknown);
      expect(mapped.cause, cause);
    });

    test('maps a paused or unreachable backend', () {
      final errors = <Object>[
        const PostgrestException(message: 'Project paused', code: '540'),
        const PostgrestException(message: 'unavailable', code: '503'),
        AuthRetryableFetchException(),
        TimeoutException('slow'),
        const SocketException('no route'),
        const HandshakeException('tls'),
        ClientException('connection closed'),
        for (var i = 0; i < 4; i++)
          PostgrestException(message: 'no database', code: 'PGRST00$i'),
      ];

      for (final error in errors) {
        expect(
          mapSupabaseError(error).code,
          AppErrorCode.backendUnreachable,
          reason: '$error',
        );
      }
    });

    test('does not call other exceptions unreachable', () {
      for (final error in <Object>[
        const FormatException('bad'),
        Exception('bug'),
      ]) {
        expect(mapSupabaseError(error).code, AppErrorCode.unknown);
      }
    });

    test('returns an AppException unchanged', () {
      const original = AppException(AppErrorCode.inviteUsed);

      expect(identical(mapSupabaseError(original), original), isTrue);
    });
  });

  group('guardSupabase', () {
    test('returns the value on success', () async {
      expect(await guardSupabase(() async => 'ok'), 'ok');
    });

    test('rethrows failures as AppException', () async {
      await expectLater(
        guardSupabase<void>(
          () async => throw const PostgrestException(message: 'invite_expired'),
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.inviteExpired,
          ),
        ),
      );
    });
  });

  group('AppErrorCode.fromBackendCode', () {
    test('never resolves the unknown sentinel from a raw message', () {
      expect(AppErrorCode.fromBackendCode('unknown'), AppErrorCode.unknown);
      expect(AppErrorCode.fromBackendCode(null), AppErrorCode.unknown);
    });
  });

  group('appErrorMessage', () {
    for (final locale in AppLocalizations.supportedLocales) {
      test('has a distinct message for every code in $locale', () async {
        final l10n = await AppLocalizations.delegate.load(locale);

        final messages = AppErrorCode.values
            .map((code) => appErrorMessage(code, l10n))
            .toList();

        expect(messages.every((message) => message.isNotEmpty), isTrue);
        expect(messages.toSet().length, AppErrorCode.values.length);
      });
    }

    test('Romanian differs from English', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final ro = await AppLocalizations.delegate.load(const Locale('ro'));

      for (final code in AppErrorCode.values) {
        expect(appErrorMessage(code, ro), isNot(appErrorMessage(code, en)));
      }
    });
  });

  test('maps the code a function answers with', () {
    AppErrorCode code(int status, Object? details) => mapSupabaseError(
      FunctionException(status: status, details: details),
    ).code;

    expect(
      code(403, {'code': 'invalid_credentials'}),
      AppErrorCode.invalidCredentials,
    );
    expect(
      code(429, {'code': 'over_request_rate_limit'}),
      AppErrorCode.rateLimited,
    );
    expect(code(404, 'Function not found'), AppErrorCode.unknown);
    expect(code(500, {'code': 'unknown'}), AppErrorCode.backendUnreachable);
  });

  test('a storage quota refusal is reported as full', () {
    for (final status in ['402', '507']) {
      expect(
        mapSupabaseError(StorageException('quota', statusCode: status)).code,
        AppErrorCode.storageFull,
      );
    }
  });
}
