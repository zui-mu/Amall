import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import 'auth_models.dart';

abstract interface class AuthRepository {
  Future<AuthLoginResult> login({
    required String account,
    required String password,
    required bool useWebCookie,
  });

  Future<AuthUser> fetchMe({String? bearerToken, required bool useWebCookie});

  Future<void> logout({String? bearerToken, required bool useWebCookie});
}

class DioAuthRepository implements AuthRepository {
  DioAuthRepository({String? serverBaseUrl, Dio? dio})
    : _baseUrl = (serverBaseUrl ?? defaultServerBaseUrl).trim().replaceAll(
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

  static const String _platformHeader = 'X-Client-Platform';
  static const String _csrfHeader = 'X-CSRF-TOKEN';

  final String _baseUrl;
  final Dio _dio;

  String _url(String path) => '$_baseUrl/api/v1/auth$path';

  Map<String, String> _headers({
    String? bearerToken,
    bool useWebCookie = false,
    String? csrfToken,
  }) {
    final headers = <String, String>{};
    if (bearerToken != null && bearerToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $bearerToken';
    }
    if (useWebCookie) {
      headers[_platformHeader] = 'web';
    }
    if (csrfToken != null && csrfToken.isNotEmpty) {
      headers[_csrfHeader] = csrfToken;
    }
    return headers;
  }

  @override
  Future<AuthLoginResult> login({
    required String account,
    required String password,
    required bool useWebCookie,
  }) async {
    final data = await _send(
      () => _dio.post<dynamic>(
        _url('/login'),
        data: {'account': account, 'password': password},
        options: Options(headers: _headers(useWebCookie: useWebCookie)),
      ),
    );
    if (data is! Map) {
      throw ApiException.parsing('登录响应 data 必须是对象');
    }
    final map = Map<String, dynamic>.from(data);
    final rawUser = map['user'];
    if (rawUser == null) {
      throw ApiException.parsing('登录响应缺少 user 字段');
    }
    final user = AuthUser.fromJson(rawUser);
    final rawToken = map['token'];
    String? token;
    if (rawToken != null) {
      if (rawToken is! String) {
        throw ApiException.parsing('登录响应 token 必须是字符串');
      }
      final trimmed = rawToken.trim();
      token = trimmed.isEmpty ? null : trimmed;
    }
    if (!useWebCookie && (token == null || token.isEmpty)) {
      throw ApiException.parsing('登录响应缺少会话令牌');
    }
    return AuthLoginResult(token: token, user: user);
  }

  @override
  Future<AuthUser> fetchMe({
    String? bearerToken,
    required bool useWebCookie,
  }) async {
    final data = await _send(
      () => _dio.get<dynamic>(
        _url('/me'),
        options: Options(
          headers: _headers(
            bearerToken: bearerToken,
            useWebCookie: useWebCookie,
          ),
        ),
      ),
    );
    return AuthUser.fromJson(data);
  }

  @override
  Future<void> logout({String? bearerToken, required bool useWebCookie}) async {
    String? csrfToken;
    if (useWebCookie) {
      final csrfData = await _send(
        () => _dio.get<dynamic>(
          _url('/csrf'),
          options: Options(headers: _headers(useWebCookie: true)),
        ),
      );
      if (csrfData is! Map || csrfData['csrfToken'] is! String) {
        throw ApiException.parsing('CSRF 响应缺少 csrfToken');
      }
      csrfToken = (csrfData['csrfToken'] as String).trim();
    }
    await _send(
      () => _dio.post<dynamic>(
        _url('/logout'),
        options: Options(
          headers: _headers(
            bearerToken: bearerToken,
            useWebCookie: useWebCookie,
            csrfToken: csrfToken,
          ),
        ),
      ),
    );
  }

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    Response<dynamic> response;
    try {
      response = await request();
    } on DioException catch (error) {
      throw _mapDioException(error);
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
    if (code is! String ||
        message is! String ||
        !envelope.containsKey('data')) {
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
        return const ApiException(ApiErrorType.network, '网络请求失败');
      case DioExceptionType.transformTimeout:
        return const ApiException(ApiErrorType.timeout, '响应解析超时');
    }
  }
}
