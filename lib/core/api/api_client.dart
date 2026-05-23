import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/export_file_model.dart';
import '../config/app_config.dart';
import '../security/secure_storage_service.dart';
import 'api_exception.dart';
import 'api_response.dart';

class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Object? json)? decoder,
  }) {
    return _send<T>(
      () => _dio.get<Object?>(path, queryParameters: queryParameters),
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    T Function(Object? json)? decoder,
  }) {
    return _send<T>(
      () => _dio.post<Object?>(path, data: data),
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? data,
    T Function(Object? json)? decoder,
  }) {
    return _send<T>(
      () => _dio.put<Object?>(path, data: data),
      decoder: decoder,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? data,
    T Function(Object? json)? decoder,
  }) {
    return _send<T>(
      () => _dio.delete<Object?>(path, data: data),
      decoder: decoder,
    );
  }

  Future<ExportFileModel> download(String path) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      return ExportFileModel.fromBytes(
        filename: _filenameFromHeaders(response.headers) ?? 'download',
        mimeType:
            response.headers.value(Headers.contentTypeHeader) ??
            'application/octet-stream',
        bytes: response.data ?? const [],
      );
    } on DioException catch (error) {
      throw ApiException(
        message: error.message ?? 'Download failed.',
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<ApiResponse<T>> _send<T>(
    Future<Response<Object?>> Function() request, {
    T Function(Object? json)? decoder,
  }) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw ApiException(
          message: 'Unexpected API response format.',
          statusCode: response.statusCode,
        );
      }

      return ApiResponse<T>.fromJson(body, decoder: decoder);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, dynamic>) {
        throw ApiException(
          message: body['message'] as String? ?? error.message ?? 'API error.',
          statusCode: error.response?.statusCode,
          errors: body['errors'],
          traceId: body['trace_id'] as String?,
        );
      }

      throw ApiException(
        message: error.message ?? 'Network error.',
        statusCode: error.response?.statusCode,
      );
    }
  }
}

String? _filenameFromHeaders(Headers headers) {
  final disposition = headers.value('content-disposition');
  if (disposition == null || disposition.isEmpty) return null;
  final filenameStar = RegExp(
    "filename\\*=UTF-8''([^;]+)",
    caseSensitive: false,
  ).firstMatch(disposition);
  if (filenameStar != null) {
    return Uri.decodeComponent(filenameStar.group(1)!.replaceAll('"', ''));
  }
  final filename = RegExp(
    'filename="?([^";]+)"?',
    caseSensitive: false,
  ).firstMatch(disposition);
  return filename?.group(1);
}

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final secureStorage = ref.watch(secureStorageServiceProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.requestTimeout,
      receiveTimeout: config.requestTimeout,
      sendTimeout: config.requestTimeout,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await secureStorage.readAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );

  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(dioProvider));
});
