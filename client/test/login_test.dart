import 'package:amall/app/routes.dart';
import 'package:amall/app/theme.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/session_store.dart';
import 'package:amall/features/auth/auth_models.dart';
import 'package:amall/features/auth/auth_repository.dart';
import 'package:amall/features/auth/session_controller.dart';
import 'package:amall/features/mine/mine_page.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.wrongPassword = false});

  bool wrongPassword;
  int loginCalls = 0;
  int logoutCalls = 0;
  String? validToken = 'token-a';
  bool webLoggedIn = false;

  static const userA = AuthUser(
    id: 1,
    account: 'demo_a',
    nickname: '拾光用户A',
    avatarUrl: '',
  );
  static const userB = AuthUser(
    id: 2,
    account: 'demo_b',
    nickname: '拾光用户B',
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
    final user = account == 'demo_b' ? userB : userA;
    if (useWebCookie) {
      webLoggedIn = true;
      return AuthLoginResult(user: user);
    }
    validToken = 'token-$account';
    return AuthLoginResult(token: validToken, user: user);
  }

  @override
  Future<AuthUser> fetchMe({
    String? bearerToken,
    required bool useWebCookie,
  }) async {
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
    if (bearerToken == null || bearerToken != validToken) {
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
    validToken = null;
    webLoggedIn = false;
  }
}

SessionController _guestController(
  _FakeAuthRepository repository, {
  bool isWeb = false,
}) {
  return SessionController(
    repository: repository,
    store: MemorySessionStore(),
    isWeb: isWeb,
    initialStatus: SessionStatus.guest,
  );
}

Future<void> _pumpLogin(
  WidgetTester tester,
  SessionController controller,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      onGenerateRoute: (settings) =>
          AppRoutes.onGenerateRoute(settings, sessionController: controller),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              key: const Key('open-login'),
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
              child: const Text('origin-page'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'login form validates inputs, agreement and toggles password visibility',
    (tester) async {
      final repository = _FakeAuthRepository();
      final controller = _guestController(repository);
      await _pumpLogin(tester, controller);
      await tester.tap(find.byKey(const Key('open-login')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-page')), findsOneWidget);

      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      expect(find.text('请输入账号'), findsOneWidget);
      expect(find.text('请输入密码'), findsOneWidget);
      expect(repository.loginCalls, 0);

      await tester.enterText(find.byKey(const Key('login-account')), 'demo_a');
      await tester.enterText(
        find.byKey(const Key('login-password')),
        'password123',
      );
      bool isPasswordObscured() {
        return tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('login-password')),
                matching: find.byType(EditableText),
              ),
            )
            .obscureText;
      }

      expect(isPasswordObscured(), isTrue);
      await tester.tap(find.byKey(const Key('login-password-toggle')));
      await tester.pump();
      expect(isPasswordObscured(), isFalse);

      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      expect(find.text('请先阅读并同意用户协议和隐私政策'), findsOneWidget);
      expect(repository.loginCalls, 0);

      await tester.tap(find.byKey(const Key('login-agreement-checkbox')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(repository.loginCalls, 1);
      expect(controller.status.value, SessionStatus.authenticated);
      expect(find.text('origin-page'), findsOneWidget);
      expect(find.byKey(const Key('login-page')), findsNothing);
    },
  );

  testWidgets('wrong password shows retryable error and stays on login page', (
    tester,
  ) async {
    final repository = _FakeAuthRepository(wrongPassword: true);
    final controller = _guestController(repository);
    await _pumpLogin(tester, controller);
    await tester.tap(find.byKey(const Key('open-login')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login-account')), 'demo_a');
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'wrong-password',
    );
    await tester.tap(find.byKey(const Key('login-agreement-checkbox')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.text('账号或密码错误'), findsOneWidget);
    expect(find.byKey(const Key('login-page')), findsOneWidget);
    expect(controller.status.value, SessionStatus.guest);

    repository.wrongPassword = false;
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(repository.loginCalls, 2);
    expect(find.text('origin-page'), findsOneWidget);
  });

  testWidgets(
    'mine page shows guest entry, logged user, cancel/confirm logout and switch account',
    (tester) async {
      final repository = _FakeAuthRepository();
      final controller = SessionController(
        repository: repository,
        store: MemorySessionStore(),
        isWeb: false,
        initialStatus: SessionStatus.guest,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
            settings,
            sessionController: controller,
          ),
          home: Scaffold(body: MinePage(sessionController: controller)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mine-guest-label')), findsOneWidget);
      expect(find.byKey(const Key('mine-login-button')), findsOneWidget);

      await controller.login('demo_a', 'password123');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mine-user-nickname')), findsOneWidget);
      expect(find.text('拾光用户A'), findsOneWidget);
      expect(find.text('账号：demo_a'), findsOneWidget);

      await tester.tap(find.byKey(const Key('mine-logout-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('logout-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('logout-cancel')));
      await tester.pumpAndSettle();
      expect(controller.status.value, SessionStatus.authenticated);
      expect(repository.logoutCalls, 0);

      await tester.tap(find.byKey(const Key('mine-logout-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout-confirm')));
      await tester.pumpAndSettle();
      expect(repository.logoutCalls, 1);
      expect(controller.status.value, SessionStatus.guest);
      expect(find.byKey(const Key('mine-guest-label')), findsOneWidget);

      await controller.login('demo_b', 'password123');
      controller.user.value = _FakeAuthRepository.userB;
      await tester.pumpAndSettle();
      expect(find.text('拾光用户B'), findsOneWidget);
      await tester.tap(find.byKey(const Key('mine-switch-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout-confirm')));
      await tester.pumpAndSettle();
      expect(controller.status.value, SessionStatus.guest);
      expect(find.byKey(const Key('login-page')), findsOneWidget);
    },
  );
}
