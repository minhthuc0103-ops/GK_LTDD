// PHỤ TRÁCH: Phạm Thái Phong (2380601685)
//
// Màn hình Ghi chú bí mật: ghi chú được mã hoá, chỉ đọc được sau khi xác thực
// vân tay / Face ID. Gọi qua BiometricService của Trọng.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../services/biometric_service.dart';
import '../widgets/common_widgets.dart';

class SecretNoteScreen extends StatefulWidget {
  const SecretNoteScreen({super.key, required this.service});

  final BiometricService service;

  @override
  State<SecretNoteScreen> createState() => _SecretNoteScreenState();
}

enum _Kind { success, error, info }

class _SecretNoteScreenState extends State<SecretNoteScreen> {
  final TextEditingController _controller = TextEditingController();

  // Hộp thoại xác thực bằng tiếng Việt.
  static const _prompt = PromptInfo(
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

  bool _unlocked = false;
  bool _busy = false;

  BiometricService get _service => widget.service;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ---------- Thông báo kết quả (SnackBar) ----------
  void _notify(String message, _Kind kind) {
    if (!mounted) return;
    final Color color;
    final IconData icon;
    switch (kind) {
      case _Kind.success:
        color = Colors.green.shade600;
        icon = Icons.check_circle;
      case _Kind.error:
        color = Colors.red.shade600;
        icon = Icons.error;
      case _Kind.info:
        color = Colors.blueGrey.shade600;
        icon = Icons.info;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          // Chừa chỗ phía dưới để thông báo không che hàng nút Lưu / Xoá.
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          content: Row(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  /// Báo lỗi từ service: người dùng tự huỷ thì chỉ báo nhẹ, không đỏ.
  void _notifyFailure(BiometricResult<Object?> r) {
    _notify(r.error ?? 'Đã xảy ra lỗi', r.canceled ? _Kind.info : _Kind.error);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- Mở khoá: đọc ghi chú ----------
  Future<void> _unlock() => _run(() async {
        final support = await _service.checkSupport();
        if (support != CanAuthenticateResponse.success) {
          _notify(_service.describeSupport(support), _Kind.error);
          return;
        }
        final r = await _service.load(promptInfo: _prompt);
        if (!r.isOk) return _notifyFailure(r);
        _controller.text = r.data ?? '';
        setState(() => _unlocked = true);
        _notify('Mở khoá thành công', _Kind.success);
      });

  // ---------- Khoá lại ----------
  void _lock() {
    _controller.clear();
    setState(() => _unlocked = false);
    _notify('Đã khoá ghi chú', _Kind.info);
  }

  // ---------- Lưu: ô trống thì không cho lưu ----------
  Future<void> _save() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _notify('Ghi chú đang trống, không thể lưu', _Kind.error);
      return;
    }
    await _run(() async {
      final r = await _service.save(text, promptInfo: _prompt);
      if (r.isOk) {
        _notify('Đã lưu ghi chú (đã mã hoá)', _Kind.success);
      } else {
        _notifyFailure(r);
      }
    });
  }

  // ---------- Xoá: hỏi lại trước khi xoá ----------
  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(ctx).colorScheme.error,
          size: 36,
        ),
        title: const Text('Xoá ghi chú?'),
        content: const Text(
          'Ghi chú sẽ bị xoá vĩnh viễn và không thể khôi phục.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await _run(() async {
      final r = await _service.delete(promptInfo: _prompt);
      if (r.isOk) {
        _controller.clear();
        _notify('Đã xoá ghi chú', _Kind.success);
      } else {
        _notifyFailure(r);
      }
    });
  }

  // ---------- Giao diện ----------
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = _unlocked ? Colors.green : scheme.error;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Ghi chú bí mật'),
        actions: [
          if (_unlocked)
            IconButton(
              tooltip: 'Khoá lại',
              icon: const Icon(Icons.lock_outline),
              onPressed: _busy ? null : _lock,
            ),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    // Trạng thái khoá / mở
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            PulseIcon(
                              icon: _unlocked ? Icons.lock_open : Icons.lock,
                              color: color,
                              size: 52,
                              pulsing: false,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _unlocked ? 'Đã mở khoá' : 'Đang khoá',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _unlocked
                                        ? 'Ghi chú đang hiển thị. Nhớ khoá lại '
                                            'khi dùng xong.'
                                        : 'Xác thực $biometricName để xem và '
                                            'chỉnh sửa ghi chú.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _unlocked ? _buildEditor() : _buildLocked(),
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

  Widget _buildLocked() {
    final theme = Theme.of(context);
    return Center(
      key: const ValueKey('locked'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            biometricIcon,
            size: 72,
            color: theme.colorScheme.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 16),
          Text(
            'Ghi chú đang được bảo vệ',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _unlock,
            icon: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(biometricIcon),
            label: Text('Mở khoá bằng $biometricName'),
          ),
        ],
      ),
    );
  }

  Widget _buildEditor() {
    return Column(
      key: const ValueKey('editor'),
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            maxLines: null,
            expands: true,
            maxLength: 2000,
            textAlignVertical: TextAlignVertical.top,
            decoration: const InputDecoration(
              hintText: 'Nhập ghi chú bí mật của bạn...',
            ),
          ),
        ),
        const SizedBox(height: 12),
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
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Xoá'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
