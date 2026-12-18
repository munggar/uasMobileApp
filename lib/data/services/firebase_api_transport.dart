import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import 'api_transport_contract.dart';

class FirebaseApiTransport implements ApiTransport {
  FirebaseApiTransport({
    FirebaseFunctions? functions,
    http.Client? client,
    Future<String?> Function()? idTokenProvider,
    String? workerUrl,
  }) : _injectedFunctions = functions,
       _client = client ?? http.Client(),
       _idTokenProvider = idTokenProvider ?? _firebaseIdToken,
       _workerUrl = workerUrl ?? _configuredWorkerUrl;

  static const _configuredWorkerUrl = String.fromEnvironment(
    'TOUCHLINE_STATS_WORKER_URL',
  );
  static Future<String?> _firebaseIdToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  final FirebaseFunctions? _injectedFunctions;
  final http.Client _client;
  final Future<String?> Function() _idTokenProvider;
  final String _workerUrl;
  FirebaseFunctions get _functions =>
      _injectedFunctions ??
      FirebaseFunctions.instanceFor(region: 'asia-southeast2');
  bool get isConfigured => Firebase.apps.isNotEmpty;

  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async {
    if (_workerUrl.isNotEmpty) return _getThroughWorker(uri);
    try {
      final segments = uri.pathSegments;
      final v4 = segments.indexOf('v4');
      if (v4 < 0 || v4 == segments.length - 1) {
        return const ApiResponse(
          400,
          '{"message":"Path Football-Data tidak valid."}',
        );
      }
      final path = segments.skip(v4 + 1).join('/');
      final result = await _functions
          .httpsCallable('footballDataProxy')
          .call<Map<String, dynamic>>({
            'path': path,
            'query': uri.queryParameters,
          });
      final data = result.data;
      final status = data['statusCode'];
      final body = data['body'];
      if (status is! int || body is! String) {
        return const ApiResponse(
          502,
          '{"message":"Format respons backend tidak valid."}',
        );
      }
      final rawHeaders = data['headers'];
      final responseHeaders = <String, String>{};
      if (rawHeaders is Map) {
        for (final entry in rawHeaders.entries) {
          if (entry.key is String && entry.value is String) {
            responseHeaders[entry.key as String] = entry.value as String;
          }
        }
      }
      return ApiResponse(status, body, headers: responseHeaders);
    } on FirebaseFunctionsException catch (error) {
      final status = switch (error.code) {
        'unauthenticated' => 401,
        'resource-exhausted' => 429,
        'permission-denied' || 'failed-precondition' || 'not-found' => 412,
        _ => 503,
      };
      final message = switch (error.code) {
        'unauthenticated' =>
          'Sesi Firebase tidak tersedia. Masuk atau lanjutkan sebagai tamu.',
        'resource-exhausted' =>
          'Batas permintaan layanan tercapai. Coba lagi sebentar.',
        'permission-denied' => 'Akses akun ke proxy data ditolak.',
        'failed-precondition' =>
          'Secret atau konfigurasi proxy data belum tersedia di backend.',
        'not-found' =>
          'footballDataProxy belum dideploy ke Firebase Functions.',
        _ =>
          'Proxy data Firebase belum tersedia atau sedang mengalami kendala.',
      };
      return ApiResponse(status, jsonEncode({'message': message}));
    } catch (_) {
      return const ApiResponse(
        503,
        '{"message":"Firebase belum dikonfigurasi untuk layanan data."}',
      );
    }
  }

  Future<ApiResponse> _getThroughWorker(Uri uri) async {
    final token = await _idTokenProvider();
    if (token == null || token.isEmpty) {
      return const ApiResponse(
        401,
        '{"message":"Sesi Firebase tidak tersedia. Masuk atau lanjutkan sebagai tamu."}',
      );
    }
    final base = Uri.tryParse(_workerUrl);
    if (base == null || !base.hasAuthority) {
      return const ApiResponse(
        503,
        '{"message":"URL Cloudflare Worker belum valid."}',
      );
    }
    final v4 = uri.pathSegments.indexOf('v4');
    if (v4 < 0 || v4 == uri.pathSegments.length - 1) {
      return const ApiResponse(
        400,
        '{"message":"Path Football-Data tidak valid."}',
      );
    }
    final path = uri.pathSegments.skip(v4 + 1).join('/');
    final endpoint = base.replace(
      path:
          '${base.path.replaceFirst(RegExp(r'/+$'), '')}/football-data/v4/$path',
      query: uri.query,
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
      return ApiResponse(
        response.statusCode,
        response.body,
        headers: {
          for (final key in [
            'x-requests-available-minute',
            'x-requestcounter-reset',
          ])
            key: ?response.headers[key],
        },
      );
    } on TimeoutException {
      return const ApiResponse(
        504,
        '{"message":"Cloudflare Worker terlalu lama merespons."}',
      );
    } catch (_) {
      return const ApiResponse(
        503,
        '{"message":"Cloudflare Worker tidak dapat dijangkau."}',
      );
    }
  }
}
