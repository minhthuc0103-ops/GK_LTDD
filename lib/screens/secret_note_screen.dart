import 'package:biometric_storage/biometric_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Màn hình Ghi chú bí mật – phần của Phạm Thái Phong (2380601685).
/// Ghi chú được lưu trong storage có bảo vệ bằng vân tay / Face ID.
class SecretNoteScreen extends StatefulWidget {
  const SecretNoteScreen({super.key});

  @override
  State<SecretNoteScreen> createState() => _SecretNoteScreenState();
}

class _SecretNoteScreenState extends State<SecretNoteScreen> {
  // Tên storage riêng cho ghi chú (khác 'app_lock' của Thức).
  static const String _storageName = 'secret_note';

  final TextEditingController _controller = TextEditingController();

  // Hộp thoại quét vân tay bằng tiếng Việt.
  final PromptInfo _promptInfo = const PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: 'Xác thực vân tay',
      subtitle: 'Ghi chú bí mật',
      description: 'Đặt ngón tay lên cảm biến để tiếp tục',
      negativeButton: 'Huỷ',
      confirmationRequired: false,
    ),
    iosPromptInfo: IosPromptInfo(
      saveTitle: 'Xác thực để lưu ghi chú',
      accessTitle: 'Xác thực để mở ghi chú',
    ),
  );

  BiometricStorageFile? _storage;
  bool _unlocked = false; // trạng thái khoá / mở
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ---------- Thông báo kết quả (SnackBar xanh / đỏ) ----------
  void _notify(String message, {required bool success}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: success ? Colors.green.shade600 : Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              Icon(success ? Icons.check_circle : Icons.error,
                  color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  // ---------- Đổi mã lỗi thành câu tiếng Việt ----------
  String _authErrorText(AuthException e) {
    switch (e.code) {
      case AuthExceptionCode.userCanceled:
      case AuthExceptionCode.canceled:
        return 'Bạn đã huỷ xác thực';
      case AuthExceptionCode.timeout:
        return 'Hết thời gian xác thực, vui lòng thử lại';
      default:
        return 'Xác thực thất bại, vui lòng thử lại';
    }
  }

  // ---------- Lấy storage (kiểm tra máy có hỗ trợ vân tay) ----------
  Future<BiometricStorageFile?> _getStorage() async {
    if (_storage != null) return _storage;

    final can = await BiometricStorage().canAuthenticate();
    if (can != CanAuthenticateResponse.success) {
      _notify('Máy không hỗ trợ hoặc chưa cài đặt vân tay/Face ID',
          success: false);
      return null;
    }
    _storage = await BiometricStorage().getStorage(
      _storageName,
      options: StorageFileInitOptions(authenticationRequired: true),
      promptInfo: _promptInfo,
    );
    return _storage;
  }

  // ---------- Mở khoá: đọc ghi chú ----------
  Future<void> _unlock() async {
    setState(() => _busy = true);
    try {
      final storage = await _getStorage();
      if (storage == null) return;
      final text = await storage.read();
      _controller.text = text ?? '';
      setState(() => _unlocked = true);
      _notify('Mở khoá thành công', success: true);
    } on AuthException catch (e) {
      _notify(_authErrorText(e), success: false);
    } catch (_) {
      _notify('Đã xảy ra lỗi không xác định', success: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- Khoá lại ----------
  void _lock() {
    _controller.clear();
    setState(() => _unlocked = false);
    _notify('Đã khoá ghi chú', success: true);
  }

  // ---------- Lưu: ô trống thì không cho lưu ----------
  Future<void> _save() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _notify('Ghi chú đang trống, không thể lưu', success: false);
      return;
    }
    setState(() => _busy = true);
    try {
      final storage = await _getStorage();
      if (storage == null) return;
      await storage.write(text);
      _notify('Đã lưu ghi chú', success: true);
    } on AuthException catch (e) {
      _notify(_authErrorText(e), success: false);
    } catch (_) {
      _notify('Lưu thất bại', success: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- Xoá: hỏi lại trước khi xoá ----------
  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded,
            color: Colors.red, size: 36),
        title: const Text('Xoá ghi chú?'),
        content: const Text('Ghi chú sẽ bị xoá vĩnh viễn và không thể khôi phục.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      final storage = await _getStorage();
      if (storage == null) return;
      await storage.delete();
      _controller.clear();
      _notify('Đã xoá ghi chú', success: true);
    } on AuthException catch (e) {
      _notify(_authErrorText(e), success: false);
    } catch (_) {
      _notify('Xoá thất bại', success: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- Giao diện ----------
  @override
  Widget build(BuildContext context) {
    final color = _unlocked ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ghi chú bí mật'),
        centerTitle: true,
        actions: [
          if (_unlocked)
            IconButton(
              tooltip: 'Khoá lại',
              icon: const Icon(Icons.lock),
              onPressed: _busy ? null : _lock,
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Trạng thái khoá / mở
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Column(
                  children: [
                    Icon(_unlocked ? Icons.lock_open : Icons.lock,
                        size: 48, color: color),
                    const SizedBox(height: 8),
                    Text(
                      _unlocked ? 'Đã mở khoá' : 'Đang khoá',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (!_unlocked)
                Expanded(
                  child: Center(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _unlock,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.fingerprint, size: 28),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Mở khoá bằng vân tay',
                            style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ),
                )
              else ...[
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                      hintText: 'Nhập ghi chú bí mật của bạn...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.save),
                        label: const Text('Lưu'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red),
                        onPressed: _busy ? null : _delete,
                        icon: const Icon(Icons.delete),
                        label: const Text('Xoá'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
