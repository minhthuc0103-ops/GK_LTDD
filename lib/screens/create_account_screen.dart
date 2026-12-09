// Tạo tài khoản: nhập tên, đặt mã PIN 6 số (nhập 2 lần), tuỳ chọn bật
// đăng nhập sinh trắc học. Lần đầu mở app sẽ vào thẳng màn hình này.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../widgets/common_widgets.dart';
import '../widgets/pin_pad.dart';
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
  int _step = 0; // 0: tên, 1: đặt PIN, 2: nhập lại PIN
  String _firstPin = '';
  String? _nameError;
  String? _pinError;
  bool _biometric = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _nextFromName() {
    final c = AppScope.read(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Hãy nhập tên của bạn');
      return;
    }
    if (c.accounts.any((a) => a.name.toLowerCase() == name.toLowerCase())) {
      setState(() => _nameError = 'Tên tài khoản này đã có');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _nameError = null;
      _step = 1;
    });
  }

  Future<void> _onPin(String pin) async {
    if (_step == 1) {
      if (RegExp(r'^(\d)\1+$').hasMatch(pin) || pin == '123456') {
        setState(() => _pinError = 'Mã PIN quá dễ đoán, hãy chọn mã khác');
        return;
      }
      setState(() {
        _firstPin = pin;
        _pinError = null;
        _step = 2;
      });
      return;
    }
    if (pin != _firstPin) {
      setState(() {
        _pinError = 'Hai lần nhập không khớp. Đặt lại mã PIN.';
        _step = 1;
      });
      return;
    }
    setState(() => _busy = true);
    final c = AppScope.read(context);
    final err = await c.createAccount(
      _name.text,
      pin,
      enableBiometric: _biometric,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _step = 0;
      });
      showMessage(context, err, kind: MessageKind.error);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppScope.of(context);

    final title = switch (_step) {
      0 => widget.firstRun ? 'Chào mừng đến $kAppName' : 'Thêm tài khoản',
      1 => 'Đặt mã PIN 6 số',
      _ => 'Nhập lại mã PIN',
    };
    final subtitle = switch (_step) {
      0 => 'Mỗi tài khoản có kho ghi chú, nhật ký và tệp riêng, được mã hoá '
          'bằng khoá của riêng bạn.',
      1 => 'Mã PIN dùng để đăng nhập và giải mã dữ liệu. Không ai khác, kể cả '
          'ứng dụng, biết được mã này.',
      _ => 'Nhập lại để xác nhận.',
    };

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = _step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.firstRun || _step > 0,
          leading: _step > 0
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _busy ? null : () => setState(() => _step--),
                )
              : null,
        ),
        extendBodyBehindAppBar: true,
        body: GradientBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      const AppLogo(size: 72),
                      const SizedBox(height: 20),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 28),
                      if (_step == 0) ...[
                        TextField(
                          key: const Key('account_name'),
                          controller: _name,
                          maxLength: 40,
                          textCapitalization: TextCapitalization.words,
                          onSubmitted: (_) => _nextFromName(),
                          decoration: InputDecoration(
                            labelText: 'Tên của bạn',
                            prefixIcon: const Icon(Icons.person_outline),
                            errorText: _nameError,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: SwitchListTile(
                            value: _biometric && c.biometricAvailable,
                            onChanged: c.biometricAvailable
                                ? (v) => setState(() => _biometric = v)
                                : null,
                            secondary: Icon(biometricIcon),
                            title: Text('Đăng nhập bằng $biometricName'),
                            subtitle: Text(
                              c.biometricAvailable
                                  ? 'Có thể tắt / bật lại trong Cài đặt'
                                  : c.service.describeSupport(c.support),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _nextFromName,
                            child: const Text('Tiếp tục'),
                          ),
                        ),
                      ] else if (_busy)
                        const Padding(
                          padding: EdgeInsets.all(48),
                          child: Column(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text('Đang tạo khoá mã hoá...'),
                            ],
                          ),
                        )
                      else
                        PinPad(
                          key: ValueKey('pin_step_$_step'),
                          onCompleted: _onPin,
                          error: _pinError,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
