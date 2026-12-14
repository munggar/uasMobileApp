import 'api_transport_contract.dart';

ApiTransport createApiTransport() => _UnsupportedApiTransport();

class _UnsupportedApiTransport implements ApiTransport {
  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async =>
      throw UnsupportedError('Platform HTTP transport is not available.');
}
