import 'package:amall/core/api_exception.dart';
import 'package:amall/core/session_store.dart';
import 'package:amall/features/auth/auth_models.dart';
import 'package:amall/features/auth/auth_repository.dart';
import 'package:amall/features/auth/session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.wrongPassword = false,
    this.restoreUnauthorized = false,
    this.restoreNetworkError = false,
  });

  bool wrongPassword;
  bool restoreUnauthorized;
  bool restoreNetworkError;
  bool failLogout = false;
  bool webLoggedIn = false;
  String? validBearerToken = 'token-a';
  int loginCalls = 0;
  int fetchMeCalls = 0;
  int logoutCalls = 0;

  static const userA = AuthUser(
    id: 1,
    account: 'demo_a',
    nickname: '拾光用户A',
    avatarUrl: '',
  );

  @override
  Future<AuthLoginResult> login({
    required String account,
    required String password,
    required bool useWebCookie,
  }) async {
    loginCalls++;
    if (wrongPassword) {
      throw const ApiException(
        ApiErrorType.http,
        '账号或密码错误',
        statusCode: 401,
        code: 'UNAUTHORIZED',
      );
    }
    if (useWebCookie) {
      webLoggedIn = true;
      return const AuthLoginResult(user: userA);
    }
    validBearerToken = 'token-a';
    return const AuthLoginResult(token: 'token-a', user: userA);
  }

  @override
  Future<AuthUser> fetchMe({
    String? bearerToken,
    required bool useWebCookie,
  }) async {
    fetchMeCalls++;
    if (restoreNetworkError) {
      throw const ApiException(ApiErrorType.network, '网络连接失败，请检查网络后重试');
    }
    if (restoreUnauthorized) {
      throw const ApiException(
        ApiErrorType.http,
        '未登录或会话已过期',
        statusCode: 401,
        code: 'UNAUTHORIZED',
      );
    }
    if (useWebCookie) {
      if (!webLoggedIn) {
        throw const ApiException(
          ApiErrorType.http,
          '未登录或会话已过期',
          statusCode: 401,
          code: 'UNAUTHORIZED',
        );
      }
      return userA;
    }
    if (bearerToken == null || bearerToken != validBearerToken) {
      throw const ApiException(
        ApiErrorType.http,
        '未登录或会话已过期',
        statusCode: 401,
        code: 'UNAUTHORIZED',
      );
    }
    return userA;
  }

  @override
  Future<void> logout({String? bearerToken, required bool useWebCookie}) async {
    logoutCalls++;
    if (failLogout) {
      throw const ApiException(ApiErrorType.network, '网络连接失败，请检查网络后重试');
    }
    validBearerToken = null;
    webLoggedIn = false;
  }
}

void main() {
  test(
    'restoreSession restores saved token and clears expired token',
    () async {
      final store = MemorySessionStore();
      await store.writeToken('token-a');
      final repository = _FakeAuthRepository();
      final controller = SessionController(
        repository: repository,
        store: store,
        isWeb: false,
        initialStatus: SessionStatus.restoring,
      );

      await controller.restoreSession();
      expect(controller.status.value, SessionStatus.authenticated);
      expect(controller.user.value?.account, 'demo_a');
      expect(repository.fetchMeCalls, 1);

      final expiredStore = MemorySessionStore();
      await expiredStore.writeToken('expired-token');
      final expiredRepository = _FakeAuthRepository(restoreUnauthorized: true);
      final expiredController = SessionController(
        repository: expiredRepository,
        store: expiredStore,
        isWeb: false,
        initialStatus: SessionStatus.restoring,
      );
      await expiredController.restoreSession();
      expect(expiredController.status.value, SessionStatus.guest);
      expect(expiredController.user.value, isNull);
      expect(await expiredStore.readToken(), isNull);
    },
  );

  test('restoreSession keeps token on network failure instead of treating as expired', () async {
    final store = MemorySessionStore();
    await store.writeToken('token-a');
    final controller = SessionController(
      repository: _FakeAuthRepository(restoreNetworkError: true),
      store: store,
      isWeb: false,
      initialStatus: SessionStatus.restoring,
    );
    await controller.restoreSession();
    expect(controller.status.value, SessionStatus.guest);
    expect(controller.errorMessage.value, isNotNull);
    expect(await store.readToken(), 'token-a');
  });

  test('native login persists token, failed logout keeps session, successful logout clears', () async {
    final store = MemorySessionStore();
    final repository = _FakeAuthRepository();
    final controller = SessionController(
      repository: repository,
      store: store,
      isWeb: false,
      initialStatus: SessionStatus.guest,
    );

    expect(await controller.login('demo_a', 'password123'), isTrue);
    expect(controller.status.value, SessionStatus.authenticated);
    expect(controller.user.value?.nickname, '拾光用户A');
    expect(await store.readToken(), 'token-a');
    expect(repository.loginCalls, 1);
    expect(repository.fetchMeCalls, 1);

    repository.failLogout = true;
    expect(await controller.logout(), isFalse);
    expect(controller.status.value, SessionStatus.authenticated);
    expect(controller.user.value, isNotNull);
    expect(controller.errorMessage.value, isNotNull);
    expect(await store.readToken(), 'token-a');

    repository.failLogout = false;
    expect(await controller.logout(), isTrue);
    expect(controller.status.value, SessionStatus.guest);
    expect(controller.user.value, isNull);
    expect(await store.readToken(), isNull);
    expect(repository.logoutCalls, 2);
  });

  test('web login relies on cookie channel with no stored token', () async {
    final store = MemorySessionStore();
    final repository = _FakeAuthRepository();
    final controller = SessionController(
      repository: repository,
      store: store,
      isWeb: true,
      initialStatus: SessionStatus.guest,
    );

    expect(await controller.login('demo_a', 'password123'), isTrue);
    expect(controller.status.value, SessionStatus.authenticated);
    expect(await store.readToken(), isNull);
    expect(await controller.logout(), isTrue);
    expect(controller.status.value, SessionStatus.guest);
  });

  test('wrong password keeps guest and exposes server message', () async {
    final repository = _FakeAuthRepository(wrongPassword: true);
    final controller = SessionController(
      repository: repository,
      store: MemorySessionStore(),
      isWeb: false,
      initialStatus: SessionStatus.guest,
    );
    expect(await controller.login('demo_a', 'wrong-password'), isFalse);
    expect(controller.status.value, SessionStatus.guest);
    expect(controller.errorMessage.value, '账号或密码错误');
  });
}
