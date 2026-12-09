// Đổi mật khẩu: mật khẩu hiện tại, mật khẩu mới, nhập lại. Khoá dữ liệu
// được bọc lại bằng mật khẩu mới, dữ liệu không phải mã hoá lại.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../widgets/ui_helpers.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_old.text.isEmpty) {
      return setState(() => _error = 'Hãy nhập mật khẩu hiện tại');
    }
    final err = AppController.validatePassword(_new.text);
    if (err != null) return setState(() => _error = err);
    if (_new.text != _confirm.text) {
      return setState(() => _error = 'Hai mật khẩu mới không khớp');
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await AppScope.read(context).changePassword(_old.text, _new.text);
    if (!mounted) return;
    if (r != null) {
      setState(() {
        _busy = false;
        _error = r;
      });
      return;
    }
    showMessage(context, 'Đã đổi mật khẩu', kind: MessageKind.success);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Đổi mật khẩu')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.password, size: 56, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Mật khẩu mới phải có ít nhất '
                    '${AppController.minPasswordLength} ký tự và khác mật '
                    'khẩu cũ.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  PasswordField(
                    key: const Key('old_password'),
                    controller: _old,
                    label: 'Mật khẩu hiện tại',
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    key: const Key('new_password'),
                    controller: _new,
                    label: 'Mật khẩu mới',
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    key: const Key('confirm_password'),
                    controller: _confirm,
                    label: 'Nhập lại mật khẩu mới',
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: scheme.error)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('change_password_submit'),
                    onPressed: _busy ? null : _submit,
                    child: Text(_busy ? 'Đang lưu...' : 'Đổi mật khẩu'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
