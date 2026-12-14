import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'api_transport_contract.dart';

ApiTransport createApiTransport() => WebApiTransport();

class WebApiTransport implements ApiTransport {
  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> requestHeaders) async {
    try {
      final headers = web.Headers();
      for (final entry in requestHeaders.entries) {
        headers.append(entry.key, entry.value);
      }
      final response = await web.window
          .fetch(
            uri.toString().toJS,
            web.RequestInit(method: 'GET', headers: headers),
          )
          .toDart;
      final body = await response.text().toDart;
      final available = response.headers.get('X-Requests-Available-Minute');
      final reset = response.headers.get('X-RequestCounter-Reset');
      return ApiResponse(
        response.status,
        body.toDart,
        headers: {
          'X-Requests-Available-Minute': available ?? '',
          'X-RequestCounter-Reset': reset ?? '',
        },
      );
    } on Object {
      // Fetch intentionally hides the underlying cause for CORS failures.
      // The browser may reject here for OPTIONS/CORS, DNS, TLS, or network.
      throw ApiNetworkException(uri);
    }
  }
}
