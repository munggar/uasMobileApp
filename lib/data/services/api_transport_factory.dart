import 'api_transport_contract.dart';
import 'api_transport_stub.dart'
    if (dart.library.io) 'api_transport_io.dart'
    if (dart.library.js_interop) 'api_transport_web.dart'
    as platform;

ApiTransport createDefaultApiTransport() => platform.createApiTransport();
