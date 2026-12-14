import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _port = 8765;
const _routePrefix = '/sportmonks';
const _allowedOrigins = {
  'http://localhost',
  'http://localhost:80',
  'http://127.0.0.1',
  'http://127.0.0.1:80',
};

Future<void> main(List<String> args) async {
  final configFile = File(args.isEmpty ? 'api_keys.local.json' : args.first);
  if (!await configFile.exists()) {
    throw StateError('File konfigurasi API key tidak ditemukan.');
  }

  final config = jsonDecode(await configFile.readAsString());
  if (config is! Map<String, dynamic>) {
    throw const FormatException(
      'File konfigurasi API key harus berupa JSON object.',
    );
  }
  final token = config['SPORTMONKS_API_KEY'];
  if (token is! String || token.trim().isEmpty) {
    throw StateError('SPORTMONKS_API_KEY belum diisi di file konfigurasi.');
  }

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  server.listen((request) {
    unawaited(_handleRequest(request, client, token));
  });
  stdout.writeln('SportMonks local proxy listening on 127.0.0.1:$_port');
}

Future<void> _handleRequest(
  HttpRequest request,
  HttpClient client,
  String token,
) async {
  final response = request.response;
  final origin = request.headers.value('Origin');
  if (origin != null && !_allowedOrigins.contains(origin)) {
    response.statusCode = HttpStatus.forbidden;
    await response.close();
    return;
  }
  if (origin != null) {
    response.headers
      ..set('Access-Control-Allow-Origin', origin)
      ..set(HttpHeaders.varyHeader, 'Origin');
  }

  if (request.uri.path == '/health' && request.method == 'GET') {
    response.statusCode = HttpStatus.ok;
    response.write('touchline-sportmonks-proxy');
    await response.close();
    return;
  }
  if (request.method == 'OPTIONS') {
    response.headers
      ..set('Access-Control-Allow-Methods', 'GET, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Accept, Content-Type')
      ..set('Access-Control-Max-Age', '600');
    response.statusCode = HttpStatus.noContent;
    await response.close();
    return;
  }
  if (request.method != 'GET' ||
      !request.uri.path.startsWith('$_routePrefix/v3/football/fixtures/')) {
    response.statusCode = HttpStatus.notFound;
    await response.close();
    return;
  }

  final upstreamPath = request.uri.path.substring(_routePrefix.length);
  final query = Map<String, String>.from(request.uri.queryParameters)
    ..remove('api_token');
  final upstreamUri = Uri.https('api.sportmonks.com', upstreamPath, query);

  try {
    final upstreamRequest = await client
        .getUrl(upstreamUri)
        .timeout(const Duration(seconds: 20));
    upstreamRequest
      ..followRedirects = false
      ..headers.set(HttpHeaders.authorizationHeader, token)
      ..headers.set(HttpHeaders.acceptHeader, 'application/json');
    final upstream = await upstreamRequest.close().timeout(
      const Duration(seconds: 20),
    );
    final body = await utf8.decoder
        .bind(upstream)
        .join()
        .timeout(const Duration(seconds: 20));
    response.statusCode = upstream.statusCode;
    final contentType = upstream.headers.value(HttpHeaders.contentTypeHeader);
    if (contentType != null) {
      response.headers.set(HttpHeaders.contentTypeHeader, contentType);
    }
    response.write(body);
    await response.close();
  } on IOException {
    await _writeUpstreamFailure(response);
  } on TimeoutException {
    await _writeUpstreamFailure(response);
  }
}

Future<void> _writeUpstreamFailure(HttpResponse response) async {
  response
    ..statusCode = HttpStatus.badGateway
    ..headers.set(HttpHeaders.contentTypeHeader, 'application/json');
  response.write(
    jsonEncode({'message': 'SportMonks upstream request failed.'}),
  );
  await response.close();
}
