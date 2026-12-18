import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class MatchStatisticsRepository {
  MatchStatisticsRepository({
    http.Client? client,
    Future<String?> Function()? idTokenProvider,
    String? workerUrl,
  }) : _client = client ?? http.Client(),
       _idTokenProvider = idTokenProvider ?? _firebaseIdToken,
       _workerUrl = workerUrl ?? _configuredWorkerUrl;

  static const _configuredWorkerUrl = String.fromEnvironment(
    'TOUCHLINE_STATS_WORKER_URL',
  );

  final http.Client _client;
  final Future<String?> Function() _idTokenProvider;
  final String _workerUrl;

  static Future<String?> _firebaseIdToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  Future<Map<String, dynamic>> getForMatch(int matchId) async {
    if (matchId <= 0) {
      return const {
        'status': 'invalid_argument',
        'message': 'ID pertandingan tidak valid.',
      };
    }
    final base = Uri.tryParse(_workerUrl);
    if (base == null ||
        !base.hasAuthority ||
        (base.scheme != 'https' &&
            base.host != 'localhost' &&
            base.host != '127.0.0.1')) {
      return const {
        'status': 'not_configured',
        'message': 'URL proxy statistik Cloudflare belum dikonfigurasi.',
      };
    }
    final token = await _idTokenProvider();
    if (token == null || token.isEmpty) {
      return const {
        'status': 'unauthenticated',
        'message': 'Sesi masuk tidak tersedia. Masuk kembali lalu coba lagi.',
      };
    }
    final endpoint = base.replace(
      path:
          '${base.path.replaceFirst(RegExp(r'/+$'), '')}/stats/matches/$matchId',
      query: '',
      fragment: '',
    );
    try {
      final response = await _client
          .get(
            endpoint,
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const {
          'status': 'invalid_response',
          'message': 'Respons proxy statistik tidak valid.',
        };
      }
      if (response.statusCode == 401) {
        return {
          'status': 'unauthenticated',
          'message':
              decoded['message'] ?? 'Sesi masuk tidak valid. Masuk kembali.',
        };
      }
      if (response.statusCode == 403) {
        return {
          'status': 'forbidden',
          'message':
              decoded['message'] ??
              'Origin aplikasi tidak diizinkan oleh proxy.',
        };
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return {
          'status': 'provider_error',
          'message':
              decoded['message'] ??
              'Proxy statistik merespons HTTP ${response.statusCode}.',
        };
      }
      return decoded;
    } on TimeoutException {
      return const {
        'status': 'provider_error',
        'message':
            'Proxy statistik terlalu lama merespons. Coba lagi sebentar.',
      };
    } on FormatException {
      return const {
        'status': 'invalid_response',
        'message': 'Respons proxy statistik bukan JSON yang valid.',
      };
    } catch (_) {
      return const {
        'status': 'provider_error',
        'message': 'Proxy statistik tidak dapat dijangkau. Periksa koneksi lalu coba lagi.',
      };
    }
  }
}
