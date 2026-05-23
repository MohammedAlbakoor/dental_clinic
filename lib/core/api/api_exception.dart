class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.errors,
    this.traceId,
  });

  final String message;
  final int? statusCode;
  final Object? errors;
  final String? traceId;

  @override
  String toString() {
    final status = statusCode == null ? '' : ' [$statusCode]';
    return 'ApiException$status: $message';
  }
}
