import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import 'session_controller.dart';

class AuthHttpClient {
  AuthHttpClient({
    required this.sessionController,
    String? serverBaseUrl,
    Dio? dio,
  }) : _baseUrl = (serverBaseUrl ?? defaultServerBaseUrl).trim().replaceAll(
         RegExp(r'/+$'),
         '',
       ),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: defaultConnectTimeout,
               sendTimeout: defaultSendTimeout,
               receiveTimeout: defaultReceiveTimeout,
               responseType: ResponseType.json,
               headers: {'Accept': 'application/json'},
             ),
           );

  final SessionController sessionController;
  final String _baseUrl;
  final Dio _dio;

  String _url(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final apiPath = '/api/v1$normalized';
    return _baseUrl.isEmpty ? apiPath : '$_baseUrl$apiPath';
  }

  Future<dynamic> getData(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? extraHeaders,
  }) async {
    final headers = await _headers(unsafe: false, extra: extraHeaders);
    return _send(
      () => _dio.get<dynamic>(
        _url(path),
        queryParameters: queryParameters,
        options: Options(headers: headers),
      ),
    );
  }

  Future<dynamic> postData(
    String path, {
    Object? data,
    Map<String, String>? extraHeaders,
  }) async {
    final headers = await _headers(unsafe: true, extra: extraHeaders);
    return _send(
      () => _dio.post<dynamic>(
        _url(path),
        data: data,
        options: Options(headers: headers),
      ),
    );
  }

  Future<dynamic> patchData(
    String path, {
    Object? data,
    Map<String, String>? extraHeaders,
  }) async {
    final headers = await _headers(unsafe: true, extra: extraHeaders);
    return _send(
      () => _dio.patch<dynamic>(
        _url(path),
        data: data,
        options: Options(headers: headers),
      ),
    );
  }

  Future<dynamic> deleteData(
    String path, {
    Map<String, String>? extraHeaders,
  }) async {
    final headers = await _headers(unsafe: true, extra: extraHeaders);
    return _send(
      () => _dio.delete<dynamic>(_url(path), options: Options(headers: headers)),
    );
  }

  Future<Map<String, String>> _headers({
    required bool unsafe,
    Map<String, String>? extra,
  }) async {
    final headers = <String, String>{};
    if (sessionController.isWeb) {
      headers['X-Client-Platform'] = 'web';
      if (unsafe) {
        final csrf = await getData('/auth/csrf');
        if (csrf is! Map || csrf['csrfToken'] is! String) {
          throw ApiException.parsing('CSRF 响应缺少 csrfToken');
        }
        headers['X-CSRF-TOKEN'] = (csrf['csrfToken'] as String).trim();
      }
      if (extra != null) headers.addAll(extra);
      return headers;
    }
    final token = await sessionController.store.readToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (extra != null) headers.addAll(extra);
    return headers;
  }

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    Response<dynamic> response;
    try {
      response = await request();
    } on DioException catch (error) {
      final mapped = _mapDioException(error);
      if (mapped.statusCode == 401 || mapped.code == 'UNAUTHORIZED') {
        await sessionController.handleUnauthorized();
      }
      throw mapped;
    }
    dynamic body = response.data;
    if (body is String) {
      try {
        body = jsonDecode(body);
      } on FormatException catch (error) {
        throw ApiException.parsing('响应不是合法 JSON：${error.message}');
      }
    }
    if (body is! Map) {
      throw ApiException.parsing('响应体必须是 JSON 对象');
    }
    final envelope = Map<String, dynamic>.from(body);
    final code = envelope['code'];
    final message = envelope['message'];
    if (code is! String || message is! String || !envelope.containsKey('data')) {
      throw ApiException.parsing('响应缺少 code/message/data 字段');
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
          if (data['code'] is String) code = data['code'] as String;
          if (data['message'] is String) message = data['message'] as String;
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
