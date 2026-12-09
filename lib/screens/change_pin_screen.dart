// Đổi mã PIN: nhập PIN hiện tại, PIN mới, nhập lại PIN mới. Khoá dữ liệu
// được bọc lại bằng PIN mới, dữ liệu không phải mã hoá lại.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../widgets/pin_pad.dart';
import '../widgets/ui_helpers.dart';

class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  int _step = 0; // 0: PIN cũ, 1: PIN mới, 2: nhập lại
  String _old = '';
  String _new = '';
  String? _error;
  bool _busy = false;

  Future<void> _onPin(String pin) async {
    final c = AppScope.read(context);
    switch (_step) {
      case 0:
        setState(() => _busy = true);
        final ok = await c.verifyPin(pin);
        if (!mounted) return;
        setState(() {
          _busy = false;
          if (ok) {
            _old = pin;
            _error = null;
            _step = 1;
          } else {
            _error = 'Mã PIN hiện tại không đúng';
          }
        });
      case 1:
        if (pin == _old) {
          setState(() => _error = 'Mã PIN mới phải khác mã cũ');
          return;
        }
        if (RegExp(r'^(\d)\1+$').hasMatch(pin) || pin == '123456') {
          setState(() => _error = 'Mã PIN quá dễ đoán, hãy chọn mã khác');
          return;
        }
        setState(() {
          _new = pin;
          _error = null;
          _step = 2;
        });
      default:
        if (pin != _new) {
          setState(() {
            _error = 'Hai lần nhập không khớp. Nhập lại mã PIN mới.';
            _step = 1;
          });
          return;
        }
        setState(() => _busy = true);
        final err = await c.changePin(_old, _new);
        if (!mounted) return;
        setState(() => _busy = false);
        showResult(context, err, 'Đã đổi mã PIN');
        if (err == null) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = switch (_step) {
      0 => 'Nhập mã PIN hiện tại',
      1 => 'Nhập mã PIN mới',
      _ => 'Nhập lại mã PIN mới',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Đổi mã PIN')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.pin_outlined, size: 56, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 24),
                if (_busy) const LinearProgressIndicator(),
                PinPad(
                  key: ValueKey('change_pin_$_step'),
                  onCompleted: _onPin,
                  error: _error,
                  enabled: !_busy,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
