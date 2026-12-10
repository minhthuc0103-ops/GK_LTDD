// Màn hình 7 - Private Vault: lưu ảnh và tài liệu cá nhân. Mỗi tệp được mã
// hoá AES-256-GCM trước khi ghi vào thư mục riêng của app. Kho chỉ hiện nội
// dung sau khi xác thực lại (sinh trắc học hoặc mật khẩu), rời tab thì khoá lại.

import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../models/vault_data.dart';
import '../widgets/common_widgets.dart';
import '../widgets/ui_helpers.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key, required this.active});

  /// Tab Kho đang được chọn hay không.
  final bool active;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  bool _open = false;
  bool _busy = false;

  @override
  void didUpdateWidget(VaultScreen old) {
    super.didUpdateWidget(old);
    if (!widget.active && _open) setState(() => _open = false);
  }

  Future<void> _unlock() async {
    final c = AppScope.read(context);
    final a = c.current;
    if (a == null) return;
    setState(() => _busy = true);
    var ok = false;
    if (a.biometricEnabled && c.biometricAvailable) {
      final err = await c.verifyBiometric();
      ok = err == null;
      if (!ok && mounted) showMessage(context, err);
    } else if (a.faceUnlockEnabled && c.faceAvailable) {
      final err = await c.verifyFace();
      ok = err == null;
      if (!ok && mounted) showMessage(context, err);
    }
    if (!ok && mounted) {
      // Không có / huỷ sinh trắc học thì xác thực bằng mật khẩu.
      final pw = await askPassword(
        context,
        title: 'Nhập mật khẩu để mở Kho riêng tư',
        verify: (p) async => await c.verifyPassword(p) ? null : 'Sai mật khẩu',
      );
      ok = pw != null;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _open = ok;
    });
  }

  Future<void> _add() async {
    final isImage = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('Ảnh'),
              onTap: () => Navigator.pop(ctx, true),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Tài liệu'),
              onTap: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    );
    if (isImage == null || !mounted) return;
    final c = AppScope.read(context);
    final picked = await c.pickFile(imagesOnly: isImage);
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    final err = await c.addFile(picked, isImage: isImage);
    if (!mounted) return;
    setState(() => _busy = false);
    showResult(context, err, 'Đã mã hoá và cất "${picked.name}" vào kho');
  }

  void _view(VaultFile f) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => VaultFileScreen(file: f)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppScope.of(context);
    final files = c.data.files;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kho riêng tư'),
        actions: [
          if (_open)
            IconButton(
              tooltip: 'Khoá kho',
              icon: const Icon(Icons.lock_outline),
              onPressed: () => setState(() => _open = false),
            ),
        ],
      ),
      floatingActionButton: _open
          ? FloatingActionButton.extended(
              heroTag: 'vault_add',
              onPressed: _busy ? null : _add,
              icon: const Icon(Icons.add),
              label: const Text('Thêm tệp'),
            )
          : null,
      body: SafeArea(
        child: !_open
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PulseIcon(
                        icon: Icons.shield_outlined,
                        color: scheme.primary,
                        size: 104,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Kho riêng tư đang được bảo vệ',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${files.length} tệp đã mã hoá. Xác thực lại để xem.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _busy ? null : _unlock,
                        icon: Icon(biometricIcon),
                        label: const Text('Xác thực để mở kho'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  Expanded(
                    child: files.isEmpty
                        ? const Center(
                            child: EmptyState(
                              icon: Icons.folder_open,
                              message:
                                  'Kho trống.\n'
                                  'Bấm "Thêm tệp" để cất ảnh hoặc tài liệu.',
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 180,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.85,
                                ),
                            itemCount: files.length,
                            itemBuilder: (_, i) => _FileTile(
                              file: files[i],
                              onTap: () => _view(files[i]),
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({required this.file, required this.onTap});

  final VaultFile file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = AppScope.read(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: file.isImage
                  ? FutureBuilder<Uint8List?>(
                      future: c.readFile(file),
                      builder: (_, snap) => snap.data == null
                          ? Icon(
                              Icons.image_outlined,
                              size: 40,
                              color: scheme.primary,
                            )
                          : Image.memory(snap.data!, fit: BoxFit.cover),
                    )
                  : Icon(
                      Icons.description_outlined,
                      size: 48,
                      color: scheme.primary,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    formatSize(file.size),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Xem một tệp trong kho: ảnh phóng to được, tệp văn bản xem trước nội dung.
class VaultFileScreen extends StatefulWidget {
  const VaultFileScreen({super.key, required this.file});

  final VaultFile file;

  @override
  State<VaultFileScreen> createState() => _VaultFileScreenState();
}

class _VaultFileScreenState extends State<VaultFileScreen> {
  late final Future<Uint8List?> _bytes = AppScope.read(context)
      .readFile(widget.file);

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Xoá tệp?',
      message: '"${widget.file.fileName}" sẽ bị xoá vĩnh viễn khỏi kho.',
      confirmText: 'Xoá',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final err = await AppScope.read(context).deleteFile(widget.file);
    if (!mounted) return;
    showResult(context, err, 'Đã xoá tệp');
    if (err == null) Navigator.of(context).pop();
  }

  Future<void> _export() async {
    final err = await AppScope.read(context).exportFile(widget.file);
    if (mounted) showResult(context, err, 'Đã xuất tệp');
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.file;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(f.fileName, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Xuất tệp',
            icon: const Icon(Icons.download_outlined),
            onPressed: _export,
          ),
          IconButton(
            tooltip: 'Xoá tệp',
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<Uint8List?>(
          future: _bytes,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final bytes = snap.data;
            if (bytes == null) {
              return const Center(
                child: EmptyState(
                  icon: Icons.broken_image_outlined,
                  message: 'Không giải mã được tệp (tệp bị thiếu hoặc hỏng).',
                ),
              );
            }
            if (f.isImage) {
              return InteractiveViewer(
                maxScale: 5,
                child: Center(child: Image.memory(bytes)),
              );
            }
            if (f.isText) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: SelectableText(utf8.decode(bytes, allowMalformed: true)),
              );
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 72,
                      color: scheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(f.fileName, textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(
                      '${formatSize(f.size)} · thêm lúc ${formatDateTime(f.createdAt)}',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _export,
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Xuất tệp để mở'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
