// Màn hình 4 - Note Editor: tiêu đề, nội dung, danh mục, màu sắc, ghim.
// Ghi chú được mã hoá AES-256-GCM trước khi lưu xuống máy.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../models/vault_data.dart';
import '../widgets/ui_helpers.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note, this.initialCategory});

  /// null: tạo ghi chú mới.
  final Note? note;
  final String? initialCategory;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _title =
      TextEditingController(text: widget.note?.title ?? '');
  late final TextEditingController _content =
      TextEditingController(text: widget.note?.content ?? '');
  late String _category =
      widget.note?.categoryId ?? widget.initialCategory ?? 'personal';
  late int _color = widget.note?.colorIndex ?? 0;
  late bool _pinned = widget.note?.isPinned ?? false;
  bool _busy = false;

  bool get _isNew => widget.note == null;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final content = _content.text.trim();
    if (title.isEmpty && content.isEmpty) {
      showMessage(
        context,
        'Ghi chú đang trống, hãy nhập tiêu đề hoặc nội dung',
        kind: MessageKind.error,
      );
      return;
    }
    setState(() => _busy = true);
    final c = AppScope.read(context);
    final now = DateTime.now();
    final note = widget.note?.copyWith(
          title: title,
          content: content,
          categoryId: _category,
          colorIndex: _color,
          isPinned: _pinned,
          updatedAt: now,
        ) ??
        Note(
          id: c.newId(),
          title: title,
          content: content,
          categoryId: _category,
          colorIndex: _color,
          isPinned: _pinned,
          createdAt: now,
          updatedAt: now,
        );
    final err = await c.saveNote(note);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      showMessage(context, err, kind: MessageKind.error);
      return;
    }
    showMessage(
      context,
      _isNew ? 'Đã tạo ghi chú (đã mã hoá)' : 'Đã lưu thay đổi',
      kind: MessageKind.success,
    );
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Chuyển vào thùng rác?',
      message: 'Bạn có thể khôi phục ghi chú trong Thùng rác.',
      confirmText: 'Xoá',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final err = await AppScope.read(context).moveToTrash(widget.note!.id);
    if (!mounted) return;
    showResult(context, err, 'Đã chuyển vào thùng rác');
    if (err == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Ghi chú mới' : 'Sửa ghi chú'),
        actions: [
          IconButton(
            tooltip: _pinned ? 'Bỏ ghim' : 'Ghim',
            icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () => setState(() => _pinned = !_pinned),
          ),
          if (!_isNew)
            IconButton(
              tooltip: 'Chuyển vào thùng rác',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
          IconButton(
            tooltip: 'Lưu',
            icon: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextField(
              key: const Key('note_title'),
              controller: _title,
              maxLength: 120,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                hintText: 'Tiêu đề',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('note_content'),
              controller: _content,
              minLines: 8,
              maxLines: null,
              maxLength: 20000,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                hintText: 'Nội dung ghi chú...',
                counterText: '',
              ),
            ),
            const SizedBox(height: 20),
            Text('Danh mục', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in NoteCategory.all)
                  ChoiceChip(
                    avatar: Icon(cat.icon, size: 18, color: cat.color),
                    label: Text(cat.name),
                    selected: _category == cat.id,
                    onSelected: (_) => setState(() => _category = cat.id),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Màu thẻ', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < kNoteColors.length; i++)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _color = i),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == 0 ? scheme.surfaceContainerHigh : kNoteColors[i],
                        border: Border.all(
                          color: _color == i ? scheme.primary : scheme.outlineVariant,
                          width: _color == i ? 3 : 1,
                        ),
                      ),
                      child: i == 0
                          ? Icon(Icons.format_color_reset,
                              size: 18, color: scheme.onSurfaceVariant)
                          : null,
                    ),
                  ),
              ],
            ),
            if (!_isNew) ...[
              const SizedBox(height: 24),
              Text(
                'Tạo lúc ${formatDateTime(widget.note!.createdAt)} · '
                'Sửa lúc ${formatDateTime(widget.note!.updatedAt)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
