// PHỤ TRÁCH: Tô Minh Thức
//
// Màn hình khoá ứng dụng: mở app phải xác thực vân tay / Face ID mới vào được
// trang chủ.
//
// Cách hoạt động: dùng một storage riêng tên 'app_lock', bên trong lưu một
// chuỗi cố định. Đọc được chuỗi đó nghĩa là người dùng đã xác thực thành công
// (khoá giải mã nằm trong phần cứng, chỉ mở được sau khi quét sinh trắc học).
//  - Lần đầu (chưa có chuỗi): ghi chuỗi vào.
//  - Các lần sau: đọc chuỗi ra.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../services/biometric_service.dart';
import '../widgets/common_widgets.dart';
import 'home_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.service});

  final BiometricService service;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

enum _Phase { checking, ready, busy, success, noSupport }

class _LockScreenState extends State<LockScreen> {
  static const _token = 'unlocked';

  static const _prompt = PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: 'Mở khoá ứng dụng',
      subtitle: kAppName,
      description: 'Quét vân tay để tiếp tục',
      negativeButton: 'Huỷ',
    ),
    iosPromptInfo: IosPromptInfo(
      saveTitle: 'Xác thực để thiết lập khoá ứng dụng',
      accessTitle: 'Xác thực để mở ứng dụng',
    ),
  );

  _Phase _phase = _Phase.checking;
  String _status = 'Đang kiểm tra thiết bị...';
  bool _isError = false;

  BiometricService get _service => widget.service;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Kiểm tra thiết bị. Hỗ trợ thì tự hiện hộp thoại xác thực luôn.
  Future<void> _init() async {
    CanAuthenticateResponse support;
    try {
      support = await _service.checkSupport();
    } catch (_) {
      support = CanAuthenticateResponse.unsupported;
    }
    if (!mounted) return;

    if (support == CanAuthenticateResponse.success) {
      setState(() {
        _phase = _Phase.ready;
        _status = 'Ứng dụng đang bị khoá';
        _isError = false;
      });
      await _unlock();
    } else {
      setState(() {
        _phase = _Phase.noSupport;
        _status = '${_service.describeSupport(support)}\n'
            'Không thể khoá ứng dụng trên thiết bị này.';
        _isError = true;
      });
    }
  }

  /// Xác thực: đọc chuỗi trong storage, chưa có thì ghi lần đầu.
  Future<void> _unlock() async {
    if (_phase == _Phase.busy) return;
    setState(() {
      _phase = _Phase.busy;
      _status = 'Đang chờ xác thực $biometricName...';
      _isError = false;
    });

    const name = BiometricService.appLockStorage;

    final loaded = await _service.load(name: name, promptInfo: _prompt);
    if (!loaded.isOk) return _fail(loaded.error!);

    if (loaded.data != _token) {
      // Lần đầu dùng app: tạo khoá mở app.
      final saved = await _service.save(_token, name: name, promptInfo: _prompt);
      if (!saved.isOk) return _fail(saved.error!);

      // iOS: ghi vào Keychain KHÔNG hỏi Face ID, chỉ đọc mới hỏi, nên đọc lại
      // một lần để Face ID hiện ngay từ lần mở đầu tiên.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final check = await _service.load(name: name, promptInfo: _prompt);
        if (!check.isOk) return _fail(check.error!);
        if (check.data != _token) {
          return _fail('Không tạo được khoá ứng dụng, vui lòng thử lại.');
        }
      }
    }
    await _succeed();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.ready;
      _status = message;
      _isError = true;
    });
  }

  Future<void> _succeed() async {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.success;
      _status = 'Xác thực thành công';
      _isError = false;
    });
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _enter();
  }

  void _enter() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => HomeScreen(service: widget.service),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final IconData icon;
    final Color color;
    switch (_phase) {
      case _Phase.success:
        icon = Icons.check_circle;
        color = Colors.green;
      case _Phase.noSupport:
        icon = Icons.shield_outlined;
        color = scheme.tertiary;
      default:
        icon = biometricIcon;
        color = scheme.primary;
    }
    final pulsing = _phase == _Phase.ready || _phase == _Phase.busy;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PulseIcon(icon: icon, color: color, pulsing: pulsing),
                    const SizedBox(height: 24),
                    Text(
                      kAppName,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Bảo vệ dữ liệu bằng $biometricName',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 28),
                    StatusPill(text: _status, isError: _isError),
                    const SizedBox(height: 28),
                    _buildAction(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAction() {
    switch (_phase) {
      case _Phase.checking:
      case _Phase.busy:
        return const SizedBox(
          height: 54,
          child: Center(child: CircularProgressIndicator()),
        );
      case _Phase.success:
        return const SizedBox(height: 54);
      case _Phase.noSupport:
        return FilledButton.icon(
          onPressed: _enter,
          icon: const Icon(Icons.login),
          label: const Text('Vào ứng dụng'),
        );
      case _Phase.ready:
        return FilledButton.icon(
          onPressed: _unlock,
          icon: Icon(biometricIcon),
          label: const Text('Mở khoá'),
        );
    }
  }
}
