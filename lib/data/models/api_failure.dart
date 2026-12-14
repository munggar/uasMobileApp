enum ApiFailureKind {
  configuration,
  unauthorized,
  restricted,
  rateLimited,
  timeout,
  network,
  browserCorsOrNetwork,
  httpStatus,
  malformedResponse,
  serviceUnavailable,
  unknown,
}

class ApiFailure implements Exception {
  const ApiFailure(this.message, {this.kind = ApiFailureKind.unknown});
  final String message;
  final ApiFailureKind kind;
  @override
  String toString() => message;
}
