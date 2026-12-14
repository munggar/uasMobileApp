import 'dart:convert';
import 'dart:io';

import 'api_transport_contract.dart';

ApiTransport createApiTransport() => IoApiTransport();

class IoApiTransport implements ApiTransport {
  IoApiTransport([HttpClient? client]) : _client = client ?? HttpClient();
  final HttpClient _client;

  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async {
    final request = await _client.getUrl(uri);
    for (final entry in headers.entries) {
      request.headers.set(entry.key, entry.value);
    }
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    return ApiResponse(
      response.statusCode,
      body,
      headers: {
        'X-Requests-Available-Minute':
            response.headers.value('X-Requests-Available-Minute') ?? '',
        'X-RequestCounter-Reset':
            response.headers.value('X-RequestCounter-Reset') ?? '',
      },
    );
  }
}
