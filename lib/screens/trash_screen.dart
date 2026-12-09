// Màn hình 9 - Trash: ghi chú đã xoá nằm tạm ở đây, có thể khôi phục hoặc
// xoá vĩnh viễn (phải xác nhận).

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../models/vault_data.dart';
import '../widgets/note_card.dart';
import '../widgets/ui_helpers.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  Future<void> _deleteForever(BuildContext context, Note n) async {
    final ok = await confirmDialog(
      context,
      title: 'Xoá vĩnh viễn?',
      message: 'Ghi chú "${n.title.isEmpty ? 'Không có tiêu đề' : n.title}" '
          'sẽ bị xoá vĩnh viễn và không thể khôi phục.',
      confirmText: 'Xoá vĩnh viễn',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final err = await AppScope.read(context).deleteForever(n.id);
    if (context.mounted) showResult(context, err, 'Đã xoá vĩnh viễn');
  }

  Future<void> _emptyTrash(BuildContext context, int count) async {
    final ok = await confirmDialog(
      context,
      title: 'Dọn sạch thùng rác?',
      message: '$count ghi chú sẽ bị xoá vĩnh viễn và không thể khôi phục.',
      confirmText: 'Dọn sạch',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final err = await AppScope.read(context).emptyTrash();
    if (context.mounted) showResult(context, err, 'Đã dọn sạch thùng rác');
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final trash = c.data.trash;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thùng rác'),
        actions: [
          if (trash.isNotEmpty)
            TextButton(
              onPressed: () => _emptyTrash(context, trash.length),
              child: const Text('Dọn sạch'),
            ),
        ],
      ),
      body: SafeArea(
        child: trash.isEmpty
            ? const Center(
                child: EmptyState(
                  icon: Icons.delete_outline,
                  message: 'Thùng rác trống.',
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: trash.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final n = trash[i];
                  return NoteCard(
                    note: n,
                    trailing: Column(
                      children: [
                        IconButton(
                          tooltip: 'Khôi phục',
                          icon: const Icon(Icons.restore),
                          onPressed: () async {
                            final err = await c.restoreNote(n.id);
                            if (context.mounted) {
                              showResult(context, err, 'Đã khôi phục ghi chú');
                            }
                          },
                        ),
                        IconButton(
                          tooltip: 'Xoá vĩnh viễn',
                          icon: Icon(
                            Icons.delete_forever,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          onPressed: () => _deleteForever(context, n),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
