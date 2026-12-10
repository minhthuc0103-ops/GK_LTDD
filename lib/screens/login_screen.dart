// Màn hình 2 - Lock Screen: hiện sẵn tài khoản đăng nhập gần nhất, chỉ cần
// nhập mật khẩu hoặc quét Face ID / vân tay. Có thể đổi sang tài khoản khác
// bằng tên đăng nhập. Sai mật khẩu 5 lần thì khoá tạm 30 giây.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../models/account.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common_widgets.dart';
import '../widgets/ui_helpers.dart';
import 'create_account_screen.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();

  /// true: nhập tên đăng nhập (đổi tài khoản / chưa nhớ tài khoản nào).
  bool _manual = false;
  String? _error;
  bool _busy = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _username.addListener(() => setState(() {}));
    // Đếm ngược khi tài khoản đang bị khoá tạm.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final a = _account(AppScope.read(context));
      if (a != null && a.lockedUntil != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _isManual(AppController c) => _manual || c.lastAccount == null;

  Account? _account(AppController c) =>
      _isManual(c) ? c.findAccount(_username.text) : c.lastAccount;

  void _enter() {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const MainShell(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
      (_) => false,
    );
  }

  Future<void> _login() async {
    final c = AppScope.read(context);
    if (_isManual(c) && _username.text.trim().isEmpty) {
      setState(() => _error = 'Hãy nhập tên đăng nhập');
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _error = 'Hãy nhập mật khẩu');
      return;
    }
    final a = _account(c);
    if (a == null) {
      setState(() => _error = 'Sai tên đăng nhập hoặc mật khẩu');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await c.loginWithPassword(a, _password.text);
    if (!mounted) return;
    if (r.isOk) return _enter();
    setState(() {
      _busy = false;
      _error = r.error;
      _password.clear();
    });
  }

  Future<void> _loginBiometric(Account a) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).loginWithBiometric(a);
    if (!mounted) return;
    if (err == null) return _enter();
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _loginFace(Account a) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).loginWithFace(a);
    if (!mounted) return;
    if (err == null) return _enter();
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _forgot(Account? a) async {
    if (a == null) {
      setState(() => _error = 'Nhập đúng tên đăng nhập trước');
      return;
    }
    final c = AppScope.read(context);
    final canReset = (a.biometricEnabled && c.biometricAvailable) ||
        (a.faceUnlockEnabled && c.faceAvailable);
    if (!canReset) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.lock_reset),
          title: const Text('Không thể đặt lại mật khẩu'),
          content: Text(
            'Dữ liệu của bạn được mã hoá bằng chính mật khẩu, nên chỉ đặt lại '
            'được khi tài khoản đã bật đăng nhập bằng $biometricName hoặc khuôn mặt. '
            'Tài khoản này chưa bật nên không ai (kể cả nhà phát triển) '
            'mở được dữ liệu nếu không có mật khẩu.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
      return;
    }
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ResetPasswordSheet(account: a),
    );
    if (ok == true && mounted) _enter();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = AppScope.of(context);
    final manual = _isManual(c);
    final account = _account(c);
    final locked = account == null ? null : c.lockRemaining(account);
    final canBio =
        account != null && account.biometricEnabled && c.biometricAvailable;
    final canFace =
        account != null && account.faceUnlockEnabled && c.faceAvailable;
    final enabled = !_busy && locked == null;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0B33),
      body: AuthBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: AppLogo(size: 56)),
                    const SizedBox(height: 10),
                    Text(
                      kAppName,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: kAuthText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 36),

                    // ---------- Lời chào ----------
                    if (!manual && account != null)
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 34,
                            backgroundColor: Color(0xFFF2F2F2),
                            child: Icon(
                              Icons.person_outline,
                              size: 40,
                              color: Color(0xFF9E9E9E),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Xin chào,',
                                  style: TextStyle(
                                    color: kAuthText,
                                    fontSize: 20,
                                  ),
                                ),
                                Text(
                                  account.name.toUpperCase(),
                                  key: const Key('login_name'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: kAuthText,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        'Đăng nhập',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: kAuthText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 28),

                    // ---------- Ô nhập ----------
                    if (manual) ...[
                      AuthField(
                        key: const Key('login_username'),
                        controller: _username,
                        hint: 'Tên đăng nhập',
                        icon: Icons.person_outline,
                        enabled: !_busy,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 14),
                    ],
                    AuthField(
                      key: const Key('login_password'),
                      controller: _password,
                      hint: 'Mật khẩu',
                      icon: Icons.lock_outline,
                      obscure: true,
                      enabled: enabled,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                    ),
                    AuthError(
                      locked != null
                          ? 'Tạm khoá. Thử lại sau ${locked.inSeconds + 1} giây.'
                          : _error,
                    ),
                    const SizedBox(height: 22),

                    // ---------- Nút đăng nhập + sinh trắc học ----------
                    Row(
                      children: [
                        Expanded(
                          child: AuthButton(
                            key: const Key('login_button'),
                            label: 'Đăng nhập',
                            busy: _busy,
                            onPressed: enabled ? _login : null,
                          ),
                        ),
                        if (canBio) ...[
                          const SizedBox(width: 16),
                          BiometricButton(
                            key: const Key('login_biometric'),
                            icon: biometricIcon,
                            tooltip: 'Đăng nhập bằng $biometricName',
                            onPressed: enabled
                                ? () => _loginBiometric(account)
                                : null,
                          ),
                        ],
                        if (canFace) ...[
                          const SizedBox(width: 16),
                          BiometricButton(
                            key: const Key('login_face'),
                            icon: Icons.face_retouching_natural,
                            tooltip: 'Đăng nhập bằng khuôn mặt',
                            onPressed: enabled
                                ? () => _loginFace(account)
                                : null,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AuthLink(
                          'Quên mật khẩu?',
                          key: const Key('forgot_password'),
                          onTap: _busy ? null : () => _forgot(account),
                        ),
                        if (!manual)
                          AuthLink(
                            'Đổi tài khoản',
                            key: const Key('switch_account'),
                            accent: true,
                            onTap: _busy
                                ? null
                                : () => setState(() {
                                    _manual = true;
                                    _error = null;
                                    _password.clear();
                                  }),
                          )
                        else if (c.lastAccount != null)
                          AuthLink(
                            'Quay lại',
                            accent: true,
                            onTap: _busy
                                ? null
                                : () => setState(() {
                                    _manual = false;
                                    _error = null;
                                    _username.clear();
                                    _password.clear();
                                  }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Chưa có tài khoản? ',
                          style: TextStyle(color: kAuthMuted, fontSize: 16),
                        ),
                        AuthLink(
                          'Đăng ký',
                          key: const Key('go_register'),
                          accent: true,
                          onTap: _busy
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const CreateAccountScreen(),
                                  ),
                                ),
                        ),
                      ],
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

/// Đặt lại mật khẩu bằng sinh trắc học: nhập mật khẩu mới 2 lần rồi quét.
class _ResetPasswordSheet extends StatefulWidget {
  const _ResetPasswordSheet({required this.account});

  final Account account;

  @override
  State<_ResetPasswordSheet> createState() => _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends State<_ResetPasswordSheet> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = AppController.validatePassword(_pass.text);
    if (err != null) return setState(() => _error = err);
    if (_pass.text != _confirm.text) {
      return setState(() => _error = 'Hai mật khẩu không khớp');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await AppScope.read(context)
        .resetPasswordWithBiometric(widget.account, _pass.text);
    if (!mounted) return;
    if (r == null) {
      showMessage(context, 'Đã đặt lại mật khẩu', kind: MessageKind.success);
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = r;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Đặt lại mật khẩu',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Nhập mật khẩu mới, sau đó xác thực bằng $biometricName '
              'để xác nhận bạn là ${widget.account.name}.',
            ),
            const SizedBox(height: 16),
            PasswordField(
              key: const Key('reset_password'),
              controller: _pass,
              label: 'Mật khẩu mới',
            ),
            const SizedBox(height: 12),
            PasswordField(
              key: const Key('reset_confirm'),
              controller: _confirm,
              label: 'Nhập lại mật khẩu mới',
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _submit,
              icon: Icon(biometricIcon),
              label: const Text('Xác thực sinh trắc học để đặt lại'),
            ),
          ],
        ),
      ),
    );
  }
}
