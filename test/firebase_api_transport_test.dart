import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_uas/data/services/firebase_api_transport.dart';

void main() {
  test(
    'sends Football-Data requests to the allowlisted Worker route',
    () async {
      http.Request? captured;
      final transport = FirebaseApiTransport(
        workerUrl: 'https://stats.example.workers.dev',
        idTokenProvider: () async => 'firebase-token',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            '{"standings":[]}',
            200,
            headers: {'x-requests-available-minute': '8'},
          );
        }),
      );
      final response = await transport.get(
        Uri.parse(
          'https://api.football-data.org/v4/competitions/PL/standings?season=2026',
        ),
        const {'X-Auth-Token': ''},
      );
      expect(captured?.url.path, '/football-data/v4/competitions/PL/standings');
      expect(captured?.url.queryParameters['season'], '2026');
      expect(captured?.headers['authorization'], 'Bearer firebase-token');
      expect(captured?.headers.containsKey('x-auth-token'), isFalse);
      expect(response.statusCode, 200);
      expect(response.headers['x-requests-available-minute'], '8');
    },
  );
}
