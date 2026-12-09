// Đăng ký tài khoản: họ tên, tên đăng nhập, mật khẩu (nhập 2 lần), tuỳ chọn
// bật đăng nhập bằng Face ID / vân tay. Lần đầu mở app sẽ vào màn hình này.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common_widgets.dart';
import '../widgets/ui_helpers.dart';
import 'main_shell.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _biometric = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final c = AppScope.read(context);
    String? err;
    if (_name.text.trim().isEmpty) {
      err = 'Hãy nhập họ tên';
    } else {
      err =
          c.validateUsername(_username.text) ??
          AppController.validatePassword(_password.text);
    }
    if (err == null && _password.text != _confirm.text) {
      err = 'Hai mật khẩu không khớp';
    }
    if (err != null) return setState(() => _error = err);

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await c.createAccount(
      _name.text,
      _username.text,
      _password.text,
      enableBiometric: _biometric,
    );
    if (!mounted) return;
    if (r != null) {
      setState(() {
        _busy = false;
        _error = r;
      });
      return;
    }
    showMessage(context, 'Đăng ký thành công', kind: MessageKind.success);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = AppScope.of(context);
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: const Color(0xFF0D0B33),
      body: AuthBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: AppLogo(size: 56)),
                        const SizedBox(height: 14),
                        Text(
                          widget.firstRun
                              ? 'Chào mừng đến $kAppName'
                              : 'Tạo tài khoản',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: kAuthText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          kSlogan,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: kAuthMuted),
                        ),
                        const SizedBox(height: 28),
                        AuthField(
                          key: const Key('reg_name'),
                          controller: _name,
                          hint: 'Họ và tên',
                          icon: Icons.badge_outlined,
                          enabled: !_busy,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          key: const Key('reg_username'),
                          controller: _username,
                          hint: 'Tên đăng nhập',
                          icon: Icons.person_outline,
                          enabled: !_busy,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          key: const Key('reg_password'),
                          controller: _password,
                          hint:
                              'Mật khẩu (ít nhất '
                              '${AppController.minPasswordLength} ký tự)',
                          icon: Icons.lock_outline,
                          obscure: true,
                          enabled: !_busy,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          key: const Key('reg_confirm'),
                          controller: _confirm,
                          hint: 'Nhập lại mật khẩu',
                          icon: Icons.lock_outline,
                          obscure: true,
                          enabled: !_busy,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          key: const Key('reg_biometric'),
                          contentPadding: EdgeInsets.zero,
                          value: _biometric && c.biometricAvailable,
                          onChanged: c.biometricAvailable && !_busy
                              ? (v) => setState(() => _biometric = v)
                              : null,
                          activeThumbColor: kAuthAccent,
                          secondary: Icon(biometricIcon, color: kAuthAccent),
                          title: Text(
                            'Đăng nhập bằng $biometricName',
                            style: const TextStyle(color: kAuthText),
                          ),
                          subtitle: Text(
                            c.biometricAvailable
                                ? 'Cũng dùng để đặt lại khi quên mật khẩu'
                                : 'Máy chưa hỗ trợ hoặc chưa đăng ký',
                            style: const TextStyle(color: kAuthMuted),
                          ),
                        ),
                        AuthError(_error),
                        const SizedBox(height: 18),
                        AuthButton(
                          key: const Key('reg_submit'),
                          label: 'Đăng ký',
                          busy: _busy,
                          onPressed: _submit,
                        ),
                        if (canPop) ...[
                          const SizedBox(height: 18),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Đã có tài khoản? ',
                                style: TextStyle(
                                  color: kAuthMuted,
                                  fontSize: 16,
                                ),
                              ),
                              AuthLink(
                                'Đăng nhập',
                                accent: true,
                                onTap: _busy
                                    ? null
                                    : () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (canPop)
                IconButton(
                  tooltip: 'Quay lại',
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: kAuthText),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
