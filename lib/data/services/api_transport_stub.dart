import 'api_transport_contract.dart';

ApiTransport createApiTransport() => _UnsupportedApiTransport();

class _UnsupportedApiTransport implements ApiTransport {
  @override
  Future<ApiResponse> get(Uri uri, String token) async =>
      throw UnsupportedError('Platform HTTP transport is not available.');
}
