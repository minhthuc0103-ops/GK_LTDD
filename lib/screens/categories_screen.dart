// Màn hình 5 - Categories: các nhóm ghi chú (Cá nhân, Học tập, Công việc,
// Nhật ký, Ý tưởng) và lọc ghi chú theo nhóm.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../models/vault_data.dart';
import '../widgets/note_card.dart';
import '../widgets/ui_helpers.dart';
import 'note_editor_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  void _open(BuildContext context, NoteCategory? cat) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NoteListScreen(category: cat)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notes = AppScope.of(context).data.activeNotes;

    return Scaffold(
      appBar: AppBar(title: const Text('Danh mục')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: const Icon(Icons.all_inbox),
                ),
                title: const Text(
                  'Tất cả ghi chú',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: Text(
                  '${notes.length}',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                onTap: () => _open(context, null),
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                for (final cat in NoteCategory.all)
                  Card(
                    color: Color.alphaBlend(
                      cat.color.withValues(alpha: 0.16),
                      scheme.surfaceContainerHigh,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _open(context, cat),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: cat.color,
                              foregroundColor: Colors.white,
                              child: Icon(cat.icon),
                            ),
                            const Spacer(),
                            Text(
                              cat.name,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${notes.where((n) => n.categoryId == cat.id).length} ghi chú',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Danh sách ghi chú, lọc theo danh mục (null: tất cả).
class NoteListScreen extends StatelessWidget {
  const NoteListScreen({super.key, this.category});

  final NoteCategory? category;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final notes = c.data.activeNotes
        .where((n) => category == null || n.categoryId == category!.id)
        .toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    void open([Note? n]) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => NoteEditorScreen(
              note: n,
              initialCategory: category?.id,
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(category?.name ?? 'Tất cả ghi chú')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'list_new_note',
        tooltip: 'Ghi chú mới',
        onPressed: open,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: notes.isEmpty
            ? const Center(
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  message: 'Chưa có ghi chú nào trong mục này.',
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                itemCount: notes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => NoteCard(
                  note: notes[i],
                  onTap: () => open(notes[i]),
                  trailing: IconButton(
                    tooltip: notes[i].isPinned ? 'Bỏ ghim' : 'Ghim',
                    icon: Icon(
                      notes[i].isPinned
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                    ),
                    onPressed: () => c.togglePin(notes[i].id),
                  ),
                ),
              ),
      ),
    );
  }
}
