import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_exception.dart';

const String defaultServerBaseUrl = String.fromEnvironment(
  'AMALL_SERVER_BASE_URL',
  defaultValue: 'http://localhost:8080',
);

const Duration defaultConnectTimeout = Duration(seconds: 10);
const Duration defaultSendTimeout = Duration(seconds: 10);
const Duration defaultReceiveTimeout = Duration(seconds: 15);

String resolveResourceUrl(String? path, {String? serverBaseUrl}) {
  if (path == null) {
    return '';
  }
  final trimmed = path.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  final lower = trimmed.toLowerCase();
  if (lower.startsWith('http://') || lower.startsWith('https://')) {
    return trimmed;
  }
  final base = (serverBaseUrl ?? defaultServerBaseUrl).trim().replaceAll(
    RegExp(r'/+$'),
    '',
  );
  final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '$base$normalizedPath';
}

abstract interface class ApiClient {
  Future<dynamic> getData(String path, {Map<String, dynamic>? queryParameters});
}

class DioApiClient implements ApiClient {
  DioApiClient({
    Dio? dio,
    this.serverBaseUrl = defaultServerBaseUrl,
    Duration connectTimeout = defaultConnectTimeout,
    Duration sendTimeout = defaultSendTimeout,
    Duration receiveTimeout = defaultReceiveTimeout,
  }) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = ''
      ..connectTimeout = connectTimeout
      ..sendTimeout = sendTimeout
      ..receiveTimeout = receiveTimeout
      ..responseType = ResponseType.json;
    _dio.options.headers.putIfAbsent('Accept', () => 'application/json');
  }

  final String serverBaseUrl;
  final Dio _dio;

  String _apiUrl(String path) {
    final base = serverBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final apiPath = '/api/v1$normalizedPath';
    return base.isEmpty ? apiPath : '$base$apiPath';
  }

  @override
  Future<dynamic> getData(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    Response<dynamic> response;
    try {
      response = await _dio.get<dynamic>(
        _apiUrl(path),
        queryParameters: queryParameters,
      );
    } on DioException catch (error) {
      throw _mapDioException(error);
    }

    final body = _decodeJsonBody(response.data);
    if (body is! Map) {
      throw ApiException.parsing('响应体必须是 JSON 对象，实际为 ${body.runtimeType}');
    }
    Map<String, dynamic> envelope;
    try {
      envelope = Map<String, dynamic>.from(body);
    } catch (_) {
      throw ApiException.parsing('响应 JSON 对象包含非字符串键');
    }

    final code = envelope['code'];
    final message = envelope['message'];
    if (code is! String) {
      throw ApiException.parsing('响应字段 code 必须是字符串，实际为 ${code.runtimeType}');
    }
    if (message is! String) {
      throw ApiException.parsing(
        '响应字段 message 必须是字符串，实际为 ${message.runtimeType}',
      );
    }
    if (!envelope.containsKey('data')) {
      throw ApiException.parsing('响应缺少 data 字段');
    }
    if (code != 'OK') {
      throw ApiException(
        ApiErrorType.business,
        message,
        statusCode: response.statusCode,
        code: code,
      );
    }
    return envelope['data'];
  }

  dynamic _decodeJsonBody(dynamic data) {
    if (data is String) {
      try {
        return jsonDecode(data);
      } on FormatException catch (error) {
        throw ApiException.parsing('响应不是合法 JSON：${error.message}');
      }
    }
    return data;
  }

  ApiException _mapDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(ApiErrorType.timeout, '请求超时，请稍后重试');
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        String? code;
        String? message;
        dynamic data = error.response?.data;
        if (data is String) {
          try {
            data = jsonDecode(data);
          } on FormatException {
            data = null;
          }
        }
        if (data is Map) {
          if (data['code'] is String) {
            code = data['code'] as String;
          }
          if (data['message'] is String) {
            message = data['message'] as String;
          }
        }
        return ApiException(
          ApiErrorType.http,
          message ?? '请求失败（HTTP ${statusCode ?? '未知'}）',
          statusCode: statusCode,
          code: code,
        );
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorType.network, '网络连接失败，请检查网络后重试');
      case DioExceptionType.cancel:
        return const ApiException(ApiErrorType.network, '请求已取消');
      case DioExceptionType.badCertificate:
        return const ApiException(ApiErrorType.network, '网络证书校验失败');
      case DioExceptionType.unknown:
        if (error.error is FormatException) {
          return ApiException.parsing(
            '响应不是合法 JSON：${(error.error as FormatException).message}',
          );
        }
        return const ApiException(ApiErrorType.network, '网络请求失败');
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorType.timeout, '响应解析超时，请稍后重试');
    }
  }
}
