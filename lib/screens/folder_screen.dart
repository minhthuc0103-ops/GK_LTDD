// Thư mục ghi chú của một thành viên: chỉ xem / thêm / sửa / xoá ghi chú được
// sau khi xác thực sinh trắc học. Mỗi thành viên có một storage riêng.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../models/profile.dart';
import '../models/note.dart';
import '../services/biometric_service.dart';
import '../widgets/common_widgets.dart';

enum _Kind { success, error, info }

class FolderScreen extends StatefulWidget {
  const FolderScreen({super.key, required this.service, required this.profile});

  final BiometricService service;
  final Profile profile;

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> {
  List<Note> _notes = [];
  bool _unlocked = false;
  bool _busy = false;

  BiometricService get _service => widget.service;
  Profile get _member => widget.profile;

  PromptInfo get _prompt => PromptInfo(
        androidPromptInfo: AndroidPromptInfo(
          title: 'Thư mục của ${_member.shortName}',
          subtitle: kAppName,
          description: 'Xác thực để mở và chỉnh sửa ghi chú',
          negativeButton: 'Huỷ',
          confirmationRequired: false,
        ),
        iosPromptInfo: IosPromptInfo(
          saveTitle: 'Xác thực để lưu thư mục của ${_member.shortName}',
          accessTitle: 'Xác thực để mở thư mục của ${_member.shortName}',
        ),
      );

  // ---------- Thông báo ----------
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

  // ---------- Mở khoá thư mục ----------
  Future<void> _unlock() => _run(() async {
        final support = await _service.checkSupport();
        if (support != CanAuthenticateResponse.success) {
          _notify(_service.describeSupport(support), _Kind.error);
          return;
        }
        final r = await _service.load(
          name: _member.storageName,
          promptInfo: _prompt,
        );
        if (!r.isOk) return _notifyFailure(r);
        setState(() {
          _notes = Note.decodeList(r.data);
          _unlocked = true;
        });
        _notify('Đã mở thư mục của ${_member.shortName}', _Kind.success);
      });

  void _lock() {
    setState(() {
      _notes = [];
      _unlocked = false;
    });
    _notify('Đã khoá thư mục', _Kind.info);
  }

  /// Ghi cả danh sách mới vào storage; chỉ cập nhật màn hình khi ghi thành công.
  Future<bool> _persist(List<Note> next, String okMessage) async {
    var ok = false;
    await _run(() async {
      final r = await _service.save(
        Note.encodeList(next),
        name: _member.storageName,
        promptInfo: _prompt,
      );
      if (r.isOk) {
        setState(() => _notes = next);
        _notify(okMessage, _Kind.success);
        ok = true;
      } else {
        _notifyFailure(r);
      }
    });
    return ok;
  }

  // ---------- Thêm / sửa ----------
  Future<void> _edit([Note? old]) async {
    final result = await showDialog<({String title, String body})>(
      context: context,
      builder: (_) => _NoteDialog(note: old),
    );
    if (result == null) return;

    final now = DateTime.now();
    if (old == null) {
      final note = Note(
        id: now.microsecondsSinceEpoch.toString(),
        title: result.title,
        body: result.body,
        updatedAt: now,
      );
      await _persist([note, ..._notes], 'Đã thêm ghi chú (đã mã hoá)');
    } else {
      final next = [
        for (final n in _notes)
          if (n.id == old.id)
            n.copyWith(title: result.title, body: result.body, updatedAt: now)
          else
            n,
      ];
      await _persist(next, 'Đã sửa ghi chú');
    }
  }

  // ---------- Xoá ----------
  Future<void> _delete(Note note) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(ctx).colorScheme.error,
          size: 36,
        ),
        title: const Text('Xoá ghi chú?'),
        content: Text('Ghi chú "${note.title}" sẽ bị xoá vĩnh viễn.'),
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
    await _persist(
      [
        for (final n in _notes)
          if (n.id != note.id) n,
      ],
      'Đã xoá ghi chú',
    );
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
        title: Text('Thư mục của ${_member.shortName}'),
        actions: [
          if (_unlocked)
            IconButton(
              tooltip: 'Khoá lại',
              icon: const Icon(Icons.lock_outline),
              onPressed: _busy ? null : _lock,
            ),
        ],
      ),
      floatingActionButton: _unlocked
          ? FloatingActionButton.extended(
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm ghi chú'),
            )
          : null,
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  children: [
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
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _unlocked
                                        ? '${_notes.length} ghi chú. Nhớ khoá '
                                            'lại khi dùng xong.'
                                        : 'Xác thực $biometricName của '
                                            '${_member.shortName} để xem và '
                                            'chỉnh sửa.',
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
                        child: _unlocked ? _buildList() : _buildLocked(),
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
            'Thư mục đang được bảo vệ',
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

  Widget _buildList() {
    final theme = Theme.of(context);
    if (_notes.isEmpty) {
      return Center(
        key: const ValueKey('empty'),
        child: Text(
          'Thư mục trống.\nBấm "Thêm ghi chú" để tạo ghi chú đầu tiên.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }
    return ListView.separated(
      key: const ValueKey('list'),
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: _notes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final note = _notes[i];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
            title: Text(
              note.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${note.body}\n${_formatDate(note.updatedAt)}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            onTap: _busy ? null : () => _edit(note),
            trailing: IconButton(
              tooltip: 'Xoá ghi chú',
              icon: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.error,
              ),
              onPressed: _busy ? null : () => _delete(note),
            ),
          ),
        );
      },
    );
  }

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}

/// Hộp thoại thêm / sửa ghi chú. Tự giữ và huỷ các controller.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({this.note});

  final Note? note;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _title =
      TextEditingController(text: widget.note?.title ?? '');
  late final TextEditingController _body =
      TextEditingController(text: widget.note?.body ?? '');
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty && body.isEmpty) {
      setState(() => _error = 'Hãy nhập tiêu đề hoặc nội dung');
      return;
    }
    Navigator.pop(context, (
      title: title.isEmpty ? 'Không có tiêu đề' : title,
      body: body,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.note == null ? 'Thêm ghi chú' : 'Sửa ghi chú'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Tiêu đề'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _body,
              maxLines: 6,
              minLines: 3,
              maxLength: 2000,
              decoration: InputDecoration(
                labelText: 'Nội dung',
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _submit,
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
