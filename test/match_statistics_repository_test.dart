import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_uas/data/services/match_statistics_repository.dart';

void main() {
  test('reports worker setup as missing without making a request', () async {
    final repository = MatchStatisticsRepository(
      workerUrl: '',
      idTokenProvider: () async => 'token',
      client: MockClient((_) async => fail('must not request')),
    );
    final result = await repository.getForMatch(123);
    expect(result['status'], 'not_configured');
  });

  test('sends match request with Firebase bearer token and decodes provider result', () async {
    http.Request? captured;
    final repository = MatchStatisticsRepository(
      workerUrl: 'https://stats.example.workers.dev',
      idTokenProvider: () async => 'firebase-id-token',
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'status': 'available',
            'source': 'SportMonks',
            'home': {'shots': 9},
          }),
          200,
        );
      }),
    );
    final result = await repository.getForMatch(567381);
    expect(captured?.url.path, '/stats/matches/567381');
    expect(captured?.headers['authorization'], 'Bearer firebase-id-token');
    expect(result['status'], 'available');
    expect(result['source'], 'SportMonks');
  });

  test(
    'does not send a request when a Firebase session token is unavailable',
    () async {
      final repository = MatchStatisticsRepository(
        workerUrl: 'https://stats.example.workers.dev',
        idTokenProvider: () async => null,
        client: MockClient((_) async => fail('must not request')),
      );
      final result = await repository.getForMatch(123);
      expect(result['status'], 'unauthenticated');
    },
  );

  test(
    'maps malformed worker responses to a visible diagnostic status',
    () async {
      final repository = MatchStatisticsRepository(
        workerUrl: 'https://stats.example.workers.dev',
        idTokenProvider: () async => 'token',
        client: MockClient((_) async => http.Response('not-json', 200)),
      );
      final result = await repository.getForMatch(123);
      expect(result['status'], 'invalid_response');
    },
  );
}
