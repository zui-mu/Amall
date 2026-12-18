import 'package:get/get.dart';
import 'package:flutter/foundation.dart';

import '../../core/api_exception.dart';
import '../../core/session_store.dart';
import 'auth_models.dart';
import 'auth_repository.dart';

enum SessionStatus { restoring, guest, authenticated }

class _NoopAuthRepository implements AuthRepository {
  const _NoopAuthRepository();

  @override
  Future<AuthLoginResult> login({
    required String account,
    required String password,
    required bool useWebCookie,
  }) {
    throw const ApiException(ApiErrorType.network, '当前会话不可用');
  }

  @override
  Future<AuthUser> fetchMe({String? bearerToken, required bool useWebCookie}) {
    throw const ApiException(ApiErrorType.network, '当前会话不可用');
  }

  @override
  Future<void> logout({
    String? bearerToken,
    required bool useWebCookie,
  }) async {}
}

class SessionController extends GetxController {
  SessionController({
    required this.repository,
    required this.store,
    bool? isWeb,
    SessionStatus initialStatus = SessionStatus.restoring,
  }) : isWeb = isWeb ?? kIsWeb {
    status.value = initialStatus;
  }

  factory SessionController.guest() {
    return SessionController(
      repository: const _NoopAuthRepository(),
      store: MemorySessionStore(),
      isWeb: false,
      initialStatus: SessionStatus.guest,
    );
  }

  final AuthRepository repository;
  final SessionStore store;
  final bool isWeb;

  final status = SessionStatus.guest.obs;
  final user = Rxn<AuthUser>();
  final errorMessage = RxnString();
  final isSubmitting = false.obs;
  final isLoggingOut = false.obs;

  int _generation = 0;

  bool get isAuthenticated => status.value == SessionStatus.authenticated;

  Future<void> restoreSession() async {
    final generation = ++_generation;
    status.value = SessionStatus.restoring;
    errorMessage.value = null;
    try {
      AuthUser current;
      if (isWeb) {
        current = await repository.fetchMe(useWebCookie: true);
      } else {
        final token = await store.readToken();
        if (token == null || token.isEmpty) {
          if (generation == _generation) {
            user.value = null;
            status.value = SessionStatus.guest;
          }
          return;
        }
        current = await repository.fetchMe(
          bearerToken: token,
          useWebCookie: false,
        );
      }
      if (generation != _generation) return;
      user.value = current;
      status.value = SessionStatus.authenticated;
    } on ApiException catch (error) {
      if (generation != _generation) return;
      if (error.statusCode == 401 || error.code == 'UNAUTHORIZED') {
        if (!isWeb) {
          await store.clearToken();
        }
        user.value = null;
        status.value = SessionStatus.guest;
      } else {
        user.value = null;
        status.value = SessionStatus.guest;
        errorMessage.value = error.message;
      }
    } catch (_) {
      if (generation != _generation) return;
      user.value = null;
      status.value = SessionStatus.guest;
      errorMessage.value = '登录状态恢复失败';
    }
  }

  Future<bool> login(String account, String password) async {
    if (isSubmitting.value) return false;
    final generation = ++_generation;
    isSubmitting.value = true;
    errorMessage.value = null;
    try {
      final result = await repository.login(
        account: account,
        password: password,
        useWebCookie: isWeb,
      );
      final token = result.token;
      if (!isWeb) {
        if (token == null || token.isEmpty) {
          throw ApiException.parsing('登录响应缺少会话令牌');
        }
        await store.writeToken(token);
      }
      final current = await repository.fetchMe(
        bearerToken: isWeb ? null : token,
        useWebCookie: isWeb,
      );
      if (generation != _generation) return false;
      user.value = current;
      status.value = SessionStatus.authenticated;
      errorMessage.value = null;
      return true;
    } on ApiException catch (error) {
      if (generation != _generation) return false;
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      if (generation != _generation) return false;
      errorMessage.value = '登录失败，请稍后重试';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> logout() async {
    if (isLoggingOut.value) return false;
    isLoggingOut.value = true;
    errorMessage.value = null;
    try {
      final token = isWeb ? null : await store.readToken();
      await repository.logout(bearerToken: token, useWebCookie: isWeb);
      await store.clearToken();
      _generation++;
      user.value = null;
      status.value = SessionStatus.guest;
      errorMessage.value = null;
      return true;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value = '退出登录失败，请重试';
      return false;
    } finally {
      isLoggingOut.value = false;
    }
  }

  void clearError() {
    errorMessage.value = null;
  }

  Future<void> handleUnauthorized() async {
    if (status.value != SessionStatus.authenticated) return;
    if (!isWeb) {
      await store.clearToken();
    }
    _generation++;
    user.value = null;
    status.value = SessionStatus.guest;
  }
}
