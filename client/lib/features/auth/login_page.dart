import 'package:get/get.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'session_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.sessionController});

  final SessionController sessionController;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _accountController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _agreed = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    widget.sessionController.clearError();
  }

  @override
  void dispose() {
    _accountController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    if (!_agreed) {
      setState(() {
        _localError = '请先阅读并同意用户协议和隐私政策';
      });
      return;
    }
    if (widget.sessionController.isSubmitting.value) {
      return;
    }
    setState(() {
      _localError = null;
    });
    widget.sessionController.clearError();
    final success = await widget.sessionController.login(
      _accountController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('login-page'),
      appBar: AppBar(title: const Text('登录')),
      body: SafeArea(
        child: SingleChildScrollView(
          key: const Key('login-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '欢迎来到拾光优选',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '使用演示账号登录，登录状态会在重新打开应用后尽量恢复。',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const Key('login-account'),
                      controller: _accountController,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      decoration: const InputDecoration(
                        labelText: '账号',
                        hintText: '例如 demo_a',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        final account = (value ?? '').trim();
                        if (account.isEmpty) {
                          return '请输入账号';
                        }
                        if (!RegExp(r'^[A-Za-z0-9_]{3,32}$')
                            .hasMatch(account)) {
                          return '账号需为 3-32 位字母、数字或下划线';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('login-password'),
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: '密码',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          key: const Key('login-password-toggle'),
                          tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final password = value ?? '';
                        if (password.isEmpty) {
                          return '请输入密码';
                        }
                        if (password.length < 6 || password.length > 64) {
                          return '密码长度应为 6-64 位';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Checkbox(
                          key: const Key('login-agreement-checkbox'),
                          value: _agreed,
                          onChanged: (value) {
                            setState(() {
                              _agreed = value ?? false;
                              if (_agreed) {
                                _localError = null;
                              }
                            });
                          },
                        ),
                        const Expanded(child: Text('我已阅读并同意《用户协议》和《隐私政策》')),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Obx(() {
                      final message =
                          widget.sessionController.errorMessage.value ??
                          _localError;
                      if (message == null || message.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          message,
                          key: const Key('login-error'),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Obx(() {
                      final submitting =
                          widget.sessionController.isSubmitting.value;
                      return FilledButton(
                        key: const Key('login-submit'),
                        onPressed: submitting ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('登录'),
                        ),
                      );
                    }),
                    const SizedBox(height: 14),
                    Text(
                      '演示账号：demo_a / demo_b（密码保存在本地开发配置中）',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
