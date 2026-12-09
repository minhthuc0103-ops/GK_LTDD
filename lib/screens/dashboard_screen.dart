// Màn hình 3 - Dashboard: lời chào, tổng quan số lượng, tìm kiếm nhanh,
// ghi chú đã ghim, ghi chú gần đây, nút tạo ghi chú mới.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../models/vault_data.dart';
import '../widgets/common_widgets.dart';
import '../widgets/note_card.dart';
import '../widgets/ui_helpers.dart';
import 'note_editor_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  /// Chuyển sang tab khác (1: danh mục, 2: nhật ký, 3: kho).
  final ValueChanged<int> onOpenTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Chào buổi sáng';
    if (h < 14) return 'Chào buổi trưa';
    if (h < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  void _openNote([Note? note]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppScope.of(context);
    final account = c.current;
    if (account == null) return const SizedBox.shrink();
    final data = c.data;
    final notes = data.activeNotes;

    final q = _query.trim().toLowerCase();
    final results = q.isEmpty
        ? const <Note>[]
        : notes
            .where((n) =>
                n.title.toLowerCase().contains(q) ||
                n.content.toLowerCase().contains(q))
            .toList();
    final pinned = data.pinned;
    final recent = notes.where((n) => !n.isPinned).take(10).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new_note',
        onPressed: () => _openNote(),
        icon: const Icon(Icons.edit),
        label: const Text('Ghi chú mới'),
      ),
      body: GradientBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              // ---------- Lời chào ----------
              Row(
                children: [
                  AccountAvatar(id: account.id, initial: account.initial),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_greeting()},',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        Text(
                          account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Khoá ngay',
                    onPressed: c.lock,
                    icon: const Icon(Icons.lock_outline),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ---------- Tìm kiếm ----------
              TextField(
                key: const Key('search_field'),
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Tìm ghi chú...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Xoá tìm kiếm',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 20),

              if (q.isNotEmpty) ...[
                SectionTitle('Kết quả tìm kiếm (${results.length})'),
                if (results.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off,
                    message: 'Không tìm thấy ghi chú phù hợp.',
                  ),
                for (final n in results) ...[
                  NoteCard(note: n, onTap: () => _openNote(n)),
                  const SizedBox(height: 10),
                ],
              ] else ...[
                // ---------- Tổng quan ----------
                Row(
                  children: [
                    _Stat(
                      icon: Icons.sticky_note_2_outlined,
                      label: 'Ghi chú',
                      value: notes.length,
                      onTap: () => widget.onOpenTab(1),
                    ),
                    const SizedBox(width: 10),
                    _Stat(
                      icon: Icons.push_pin_outlined,
                      label: 'Đã ghim',
                      value: pinned.length,
                    ),
                    const SizedBox(width: 10),
                    _Stat(
                      icon: Icons.menu_book_outlined,
                      label: 'Nhật ký',
                      value: data.journals.length,
                      onTap: () => widget.onOpenTab(2),
                    ),
                    const SizedBox(width: 10),
                    _Stat(
                      icon: Icons.folder_zip_outlined,
                      label: 'Tệp',
                      value: data.files.length,
                      onTap: () => widget.onOpenTab(3),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (notes.isEmpty)
                  const EmptyState(
                    icon: Icons.note_add_outlined,
                    message: 'Chưa có ghi chú nào.\n'
                        'Bấm "Ghi chú mới" để bắt đầu.',
                  ),
                if (pinned.isNotEmpty) ...[
                  const SectionTitle('Đã ghim'),
                  for (final n in pinned) ...[
                    NoteCard(note: n, onTap: () => _openNote(n)),
                    const SizedBox(height: 10),
                  ],
                ],
                if (recent.isNotEmpty) ...[
                  const SectionTitle('Gần đây'),
                  for (final n in recent) ...[
                    NoteCard(note: n, onTap: () => _openNote(n)),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              children: [
                Icon(icon, color: scheme.primary),
                const SizedBox(height: 6),
                Text(
                  '$value',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
