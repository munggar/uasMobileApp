class ApiResponse {
  const ApiResponse(this.statusCode, this.body, {this.headers = const {}});
  final int statusCode;
  final String body;
  final Map<String, String> headers;
}

class ApiNetworkException implements Exception {
  const ApiNetworkException(this.uri);
  final Uri uri;
}

const apiAcceptHeader = 'Accept';
const apiAuthHeader = 'X-Auth-Token';

Map<String, String> apiRequestHeaders(String token) => {
  apiAcceptHeader: 'application/json',
  apiAuthHeader: token,
};

abstract interface class ApiTransport {
  Future<ApiResponse> get(Uri uri, Map<String, String> headers);
}
