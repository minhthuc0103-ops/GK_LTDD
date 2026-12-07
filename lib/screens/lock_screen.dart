// PHỤ TRÁCH: Tô Minh Thức
//
// Màn hình khoá ứng dụng: mở app phải quét vân tay / Face ID mới vào được
// HomeScreen.
//
// Cách hoạt động: dùng một storage riêng tên 'app_lock', bên trong lưu một
// chuỗi cố định. Đọc được chuỗi đó nghĩa là người dùng đã xác thực thành công
// (khoá giải mã nằm trong phần cứng, chỉ mở được sau khi quét sinh trắc học).
//  - Lần đầu (chưa có chuỗi): ghi chuỗi vào, việc ghi cũng yêu cầu quét.
//  - Các lần sau: đọc chuỗi ra.
// Lưu ý: file này gọi thẳng BiometricStorage (không qua BiometricService)
// để không đụng file của Trọng.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

enum _LockState { checking, locked, noSupport }

class _LockScreenState extends State<LockScreen> {
  static const _storageName = 'app_lock';
  static const _token = 'unlocked';

  static const _prompt = PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: 'Mở khoá ứng dụng',
      subtitle: 'GK LTDD',
      description: 'Quét vân tay hoặc khuôn mặt để tiếp tục',
      negativeButton: 'Huỷ',
    ),
    iosPromptInfo: IosPromptInfo(
      saveTitle: 'Xác thực để thiết lập khoá ứng dụng',
      accessTitle: 'Xác thực để mở ứng dụng',
    ),
  );

  _LockState _state = _LockState.checking;
  String _status = 'Đang kiểm tra thiết bị...';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Kiểm tra thiết bị. Hỗ trợ thì tự hiện hộp thoại quét luôn.
  Future<void> _init() async {
    CanAuthenticateResponse support;
    try {
      support = await BiometricStorage().canAuthenticate();
    } catch (_) {
      support = CanAuthenticateResponse.unsupported;
    }
    if (!mounted) return;

    if (support == CanAuthenticateResponse.success) {
      setState(() {
        _state = _LockState.locked;
        _status = 'Ứng dụng đang bị khoá';
      });
      await _unlock();
    } else {
      setState(() {
        _state = _LockState.noSupport;
        _status = '${_describeSupport(support)}\nKhông thể khoá ứng dụng.';
      });
    }
  }

  String _describeSupport(CanAuthenticateResponse r) {
    switch (r) {
      case CanAuthenticateResponse.errorNoBiometricEnrolled:
        return 'Chưa đăng ký vân tay / Face ID trong Cài đặt của máy.';
      case CanAuthenticateResponse.errorNoHardware:
        return 'Thiết bị không có cảm biến sinh trắc học.';
      case CanAuthenticateResponse.errorHwUnavailable:
        return 'Cảm biến sinh trắc học đang không khả dụng.';
      case CanAuthenticateResponse.errorPasscodeNotSet:
        return 'Chưa đặt mật khẩu / mã khoá màn hình.';
      case CanAuthenticateResponse.unsupported:
        return 'Nền tảng này không hỗ trợ sinh trắc học.';
      default:
        return 'Không xác định được trạng thái sinh trắc học.';
    }
  }

  /// Quét vân tay: đọc chuỗi trong storage, chưa có thì ghi lần đầu.
  Future<void> _unlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'Đang chờ xác thực...';
    });

    try {
      final storage = await BiometricStorage().getStorage(
        _storageName,
        options: StorageFileInitOptions(),
        promptInfo: _prompt,
      );

      final saved = await storage.read();
      if (saved != _token) {
        // Lần đầu dùng app: tạo khoá mở app.
        // Android: ghi cũng hiện hộp thoại vân tay.
        // iOS: ghi vào Keychain KHÔNG hỏi Face ID, chỉ đọc mới hỏi, nên đọc
        // lại một lần để Face ID hiện ngay từ lần mở đầu tiên.
        await storage.write(_token);
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          final check = await storage.read();
          if (check != _token) {
            _fail('Không tạo được khoá ứng dụng, vui lòng thử lại.');
            return;
          }
        }
      }
      _enter();
    } on AuthException catch (e) {
      _fail(_describeAuthError(e));
    } catch (e) {
      _fail('Lỗi: $e');
    }
  }

  String _describeAuthError(AuthException e) {
    switch (e.code) {
      case AuthExceptionCode.userCanceled:
        return 'Bạn đã huỷ xác thực.';
      case AuthExceptionCode.canceled:
        return 'Xác thực bị gián đoạn, vui lòng thử lại.';
      case AuthExceptionCode.timeout:
        return 'Hết thời gian chờ xác thực.';
      default:
        return 'Xác thực thất bại (${e.code.name}).';
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = message;
    });
  }

  void _enter() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final noSupport = _state == _LockState.noSupport;
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                noSupport ? Icons.lock_open : Icons.lock,
                size: 96,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'GK LTDD',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(_status, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (_state == _LockState.checking || _busy)
                const CircularProgressIndicator()
              else if (noSupport)
                FilledButton.icon(
                  onPressed: _enter,
                  icon: const Icon(Icons.login),
                  label: const Text('Vào app'),
                )
              else
                FilledButton.icon(
                  onPressed: _unlock,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Mở khoá'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
