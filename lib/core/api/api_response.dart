class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.errors,
    this.meta,
    this.traceId,
    this.serverTime,
  });

  final bool success;
  final String message;
  final T? data;
  final Object? errors;
  final Map<String, dynamic>? meta;
  final String? traceId;
  final DateTime? serverTime;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    T Function(Object? json)? decoder,
  }) {
    final rawData = json['data'];

    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: decoder == null ? rawData as T? : decoder(rawData),
      errors: json['errors'],
      meta: json['meta'] as Map<String, dynamic>?,
      traceId: json['trace_id'] as String?,
      serverTime: DateTime.tryParse(json['server_time'] as String? ?? ''),
    );
  }
}
