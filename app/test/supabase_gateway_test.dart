import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lovely_app/data/remote/supabase_gateway.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('pulled milestones ask for their revision', () async {
    Uri? requested;
    final client = SupabaseClient(
      'http://localhost',
      'anon',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requested = request.url;
        return http.Response(
          '[]',
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);

    await SupabaseGateway(client).milestoneRows('couple', limit: 10);

    expect(
      requested!.queryParameters['select']!.split(','),
      containsAll(['title', 'deleted_at', 'purged_at', 'revision']),
    );
  });
}
