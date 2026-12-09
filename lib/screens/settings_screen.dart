// Màn hình 10 - Settings: bảo mật, giao diện sáng / tối, thùng rác, sao lưu
// và khôi phục, tài khoản (đổi tài khoản, đổi tên, xoá), giới thiệu.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../models/member.dart';
import '../widgets/common_widgets.dart';
import '../widgets/ui_helpers.dart';
import 'change_password_screen.dart';
import 'security_center_screen.dart';
import 'trash_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _rename(BuildContext context) async {
    final c = AppScope.read(context);
    final ctrl = TextEditingController(text: c.current?.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đổi tên tài khoản'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(labelText: 'Tên mới'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    final err = await c.renameAccount(name);
    if (context.mounted) showResult(context, err, 'Đã đổi tên');
  }

  Future<void> _backup(BuildContext context) async {
    final err = await AppScope.read(context).exportBackup();
    if (context.mounted) {
      showResult(context, err, 'Đã tạo bản sao lưu (đã mã hoá)');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final c = AppScope.read(context);
    final file = await c.pickFile(imagesOnly: false);
    if (file == null || !context.mounted) return;
    String? restoreError;
    final pw = await askPassword(
      context,
      title: 'Nhập mật khẩu của tài khoản đã tạo bản sao lưu',
      verify: (p) async {
        restoreError = await c.restoreBackup(file.bytes, p);
        // Sai mật khẩu thì cho nhập lại; lỗi khác thì đóng hộp thoại và báo.
        if (restoreError != null && restoreError!.startsWith('Sai mật khẩu')) {
          return restoreError;
        }
        return null;
      },
    );
    if (pw == null || !context.mounted) return;
    showResult(context, restoreError, 'Đã khôi phục ghi chú và nhật ký');
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final c = AppScope.read(context);
    final ok = await confirmDialog(
      context,
      title: 'Xoá tài khoản ${c.current?.shortName}?',
      message:
          'Toàn bộ ghi chú, nhật ký và tệp trong kho của tài khoản này '
          'sẽ bị xoá vĩnh viễn. Không thể hoàn tác.',
      confirmText: 'Tiếp tục',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await askPassword(
      context,
      title: 'Nhập mật khẩu để xoá tài khoản',
      verify: (p) => c.deleteAccount(p),
    );
    // Xoá xong controller tự khoá và đưa về màn hình đăng nhập.
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppScope.of(context);
    final a = c.current;
    if (a == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            // ---------- Tài khoản ----------
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: AccountAvatar(id: a.id, initial: a.initial),
                title: Text(
                  a.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '@${a.username} · ${c.data.activeNotes.length} ghi chú · '
                  '${c.data.journals.length} nhật ký · '
                  '${c.data.files.length} tệp',
                ),
                trailing: IconButton(
                  tooltip: 'Đổi tên',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _rename(context),
                ),
              ),
            ),

            const SectionTitle('Bảo mật'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.security),
                    title: const Text('Trung tâm bảo mật'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _push(context, const SecurityCenterScreen()),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(biometricIcon),
                    title: Text('Đăng nhập bằng $biometricName'),
                    value: a.biometricEnabled,
                    onChanged: c.biometricAvailable || a.biometricEnabled
                        ? (v) =>
                              SecurityCenterScreen.toggleBiometric(context, v)
                        : null,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.password),
                    title: const Text('Đổi mật khẩu'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _push(context, const ChangePasswordScreen()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: const Text('Tự động khoá'),
                    subtitle: Text(
                      AppController.autoLockOptions[a.autoLockSeconds] ?? '',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => SecurityCenterScreen.pickAutoLock(context),
                  ),
                ],
              ),
            ),

            const SectionTitle('Giao diện'),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Sáng'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Tối'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('Hệ thống'),
                ),
              ],
              selected: {c.themeMode},
              onSelectionChanged: (s) => c.setThemeMode(s.first),
            ),

            const SectionTitle('Dữ liệu'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text('Thùng rác'),
                    subtitle: Text('${c.data.trash.length} ghi chú'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _push(context, const TrashScreen()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Sao lưu'),
                    subtitle: const Text(
                      'Xuất ghi chú và nhật ký ra tệp đã mã hoá',
                    ),
                    onTap: () => _backup(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings_backup_restore),
                    title: const Text('Khôi phục'),
                    subtitle: const Text('Nhập lại từ tệp sao lưu'),
                    onTap: () => _restore(context),
                  ),
                ],
              ),
            ),

            const SectionTitle('Tài khoản'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.switch_account_outlined),
                    title: const Text('Đổi tài khoản / Đăng xuất'),
                    onTap: c.lock,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.person_remove_outlined,
                      color: scheme.error,
                    ),
                    title: Text(
                      'Xoá tài khoản',
                      style: TextStyle(color: scheme.error),
                    ),
                    onTap: () => _deleteAccount(context),
                  ),
                ],
              ),
            ),

            const SectionTitle('Giới thiệu'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const AppLogo(size: 56),
                    const SizedBox(height: 12),
                    Text(
                      kAppName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '“$kSlogan”',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final m in kMembers)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: scheme.primaryContainer,
                          child: Text(m.initial),
                        ),
                        title: Text(m.name),
                        subtitle: Text('MSSV ${m.mssv}'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
