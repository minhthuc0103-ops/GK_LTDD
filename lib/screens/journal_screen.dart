// Màn hình 6 - Private Journal: nhật ký gắn với ngày, ghi tâm trạng, xem lại
// theo dòng thời gian hoặc theo một ngày cụ thể.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../models/vault_data.dart';
import '../widgets/ui_helpers.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  DateTime? _day;

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _day ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
      helpText: 'Xem nhật ký ngày',
    );
    if (d != null) setState(() => _day = d);
  }

  void _open([JournalEntry? e]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JournalEditorScreen(entry: e, initialDate: _day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final all = [...AppScope.of(context).data.journals]
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });
    final list = _day == null
        ? all
        : all.where((e) => sameDay(e.date, _day!)).toList();

    // Gom theo tháng để hiển thị dòng thời gian.
    final groups = <String, List<JournalEntry>>{};
    for (final e in list) {
      groups.putIfAbsent('Tháng ${e.date.month}/${e.date.year}', () => []).add(e);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Nhật ký cá nhân')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new_journal',
        onPressed: _open,
        icon: const Icon(Icons.edit_calendar),
        label: const Text('Viết nhật ký'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Dòng thời gian'),
                  selected: _day == null,
                  onSelected: (_) => setState(() => _day = null),
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.event, size: 18),
                  label: Text(_day == null ? 'Chọn ngày' : formatDate(_day!)),
                  selected: _day != null,
                  onSelected: (_) => _pickDay(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              EmptyState(
                icon: Icons.auto_stories_outlined,
                message: _day == null
                    ? 'Chưa có nhật ký nào.\nHãy viết vài dòng về hôm nay.'
                    : 'Không có nhật ký ngày ${formatDate(_day!)}.',
              ),
            for (final g in groups.entries) ...[
              SectionTitle(g.key),
              for (final e in g.value)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Trục thời gian
                      SizedBox(
                        width: 28,
                        child: Column(
                          children: [
                            const SizedBox(height: 18),
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Container(
                                width: 2,
                                color: scheme.primary.withValues(alpha: 0.25),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _open(e),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          e.moodInfo.emoji,
                                          style: const TextStyle(fontSize: 22),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            formatLongDate(e.date),
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          e.moodInfo.label,
                                          style: TextStyle(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      e.content,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({super.key, this.entry, this.initialDate});

  final JournalEntry? entry;
  final DateTime? initialDate;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late final TextEditingController _content =
      TextEditingController(text: widget.entry?.content ?? '');
  late DateTime _date =
      widget.entry?.date ?? widget.initialDate ?? DateTime.now();
  late int _mood = widget.entry?.mood ?? 3;
  bool _busy = false;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final text = _content.text.trim();
    if (text.isEmpty) {
      showMessage(context, 'Hãy viết nội dung nhật ký', kind: MessageKind.error);
      return;
    }
    setState(() => _busy = true);
    final c = AppScope.read(context);
    final day = DateTime(_date.year, _date.month, _date.day);
    final entry = widget.entry?.copyWith(date: day, content: text, mood: _mood) ??
        JournalEntry(
          id: c.newId(),
          date: day,
          content: text,
          mood: _mood,
          createdAt: DateTime.now(),
        );
    final err = await c.saveJournal(entry);
    if (!mounted) return;
    setState(() => _busy = false);
    showResult(context, err, 'Đã lưu nhật ký (đã mã hoá)');
    if (err == null) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Xoá nhật ký?',
      message: 'Nhật ký ngày ${formatDate(_date)} sẽ bị xoá vĩnh viễn.',
      confirmText: 'Xoá',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final err = await AppScope.read(context).deleteJournal(widget.entry!.id);
    if (!mounted) return;
    showResult(context, err, 'Đã xoá nhật ký');
    if (err == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? 'Viết nhật ký' : 'Sửa nhật ký'),
        actions: [
          if (widget.entry != null)
            IconButton(
              tooltip: 'Xoá nhật ký',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
          IconButton(
            tooltip: 'Lưu',
            icon: const Icon(Icons.check),
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.event),
                title: Text(formatLongDate(_date)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(height: 20),
            Text('Hôm nay bạn thấy thế nào?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < Mood.all.length; i++)
                  Tooltip(
                    message: Mood.all[i].label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() => _mood = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _mood == i
                              ? scheme.primaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          Mood.all[i].emoji,
                          style: TextStyle(fontSize: _mood == i ? 34 : 28),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Center(
              child: Text(
                Mood.all[_mood].label,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('journal_content'),
              controller: _content,
              minLines: 10,
              maxLines: null,
              maxLength: 20000,
              decoration: const InputDecoration(
                hintText: 'Hôm nay của bạn thế nào?',
                counterText: '',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
