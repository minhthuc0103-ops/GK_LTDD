// PHỤ TRÁCH: Phạm Thái Phong
//
// Màn hình demo "Ghi chú bí mật": nhập ghi chú → Lưu (quét vân tay),
// Mở (quét vân tay để đọc), Xoá.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../services/biometric_service.dart';

class SecretNoteScreen extends StatefulWidget {
  const SecretNoteScreen({super.key});

  @override
  State<SecretNoteScreen> createState() => _SecretNoteScreenState();
}

class _SecretNoteScreenState extends State<SecretNoteScreen> {
  final _service = BiometricService();
  final _controller = TextEditingController();
  String _status = 'Đang kiểm tra thiết bị...';
  bool _busy = false;

  // TODO(Phong): tuỳ chỉnh tiêu đề, mô tả, nút huỷ của hộp thoại quét vân tay.
  static const _prompt = PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: 'Xác thực để tiếp tục',
      negativeButton: 'Huỷ',
    ),
    iosPromptInfo: IosPromptInfo(
      saveTitle: 'Xác thực để lưu ghi chú',
      accessTitle: 'Xác thực để mở ghi chú',
    ),
  );

  @override
  void initState() {
    super.initState();
    _checkSupport();
  }

  Future<void> _checkSupport() async {
    final r = await _service.checkSupport();
    if (!mounted) return;
    setState(() => _status = _service.describeSupport(r));
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() => _busy = true);
    final msg = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = msg;
    });
    // TODO(Phong): thay bằng SnackBar / dialog, icon xanh/đỏ theo kết quả.
  }

  Future<String> _save() async {
    final r = await _service.save(_controller.text, promptInfo: _prompt);
    if (r.isOk) _controller.clear();
    return r.isOk ? 'Đã lưu ghi chú (đã mã hoá)' : r.error!;
  }

  Future<String> _load() async {
    final r = await _service.load(promptInfo: _prompt);
    if (!r.isOk) return r.error!;
    _controller.text = r.data ?? '';
    return r.data == null ? 'Chưa có ghi chú nào' : 'Đã mở ghi chú';
  }

  Future<String> _delete() async {
    final r = await _service.delete(promptInfo: _prompt);
    if (r.isOk) _controller.clear();
    return r.isOk ? 'Đã xoá ghi chú' : r.error!;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // TODO(Phong): làm đẹp giao diện (icon vân tay lớn, màu, hiệu ứng khoá/mở).
    return Scaffold(
      appBar: AppBar(title: const Text('Ghi chú bí mật')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.fingerprint, size: 80),
            const SizedBox(height: 8),
            Text(_status, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Nhập ghi chú bí mật...',
              ),
            ),
            const SizedBox(height: 16),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (!_busy) ...[
              FilledButton.icon(
                onPressed: () => _run(_save),
                icon: const Icon(Icons.lock),
                label: const Text('Lưu'),
              ),
              OutlinedButton.icon(
                onPressed: () => _run(_load),
                icon: const Icon(Icons.lock_open),
                label: const Text('Mở'),
              ),
              TextButton.icon(
                onPressed: () => _run(_delete),
                icon: const Icon(Icons.delete),
                label: const Text('Xoá'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
