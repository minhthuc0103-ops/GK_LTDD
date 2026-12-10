// Màn hình 8 - Security Center: trạng thái bảo mật của tài khoản, quản lý mật khẩu,
// sinh trắc học, tự động khoá và thông tin mã hoá.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../widgets/face_unlock_tile.dart';
import '../widgets/ui_helpers.dart';
import 'change_password_screen.dart';

class SecurityCenterScreen extends StatelessWidget {
  const SecurityCenterScreen({super.key});

  static Future<void> pickAutoLock(BuildContext context) async {
    final c = AppScope.read(context);
    final current = c.current?.autoLockSeconds ?? 60;
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Tự động khoá'),
        children: [
          RadioGroup<int>(
            groupValue: current,
            onChanged: (v) => Navigator.pop(ctx, v),
            child: Column(
              children: [
                for (final e in AppController.autoLockOptions.entries)
                  RadioListTile<int>(value: e.key, title: Text(e.value)),
              ],
            ),
          ),
        ],
      ),
    );
    if (value == null || !context.mounted) return;
    final err = await c.setAutoLock(value);
    if (context.mounted) showResult(context, err, 'Đã đổi thời gian tự khoá');
  }

  static Future<void> toggleBiometric(BuildContext context, bool on) async {
    final err = await AppScope.read(context).setBiometric(on);
    if (context.mounted) {
      showResult(
        context,
        err,
        on
            ? 'Đã bật đăng nhập $biometricName'
            : 'Đã tắt đăng nhập $biometricName',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppScope.of(context);
    final a = c.current;
    if (a == null) return const SizedBox.shrink();

    final checks = [
      true, // luôn có mật khẩu
      a.biometricEnabled,
      a.autoLockSeconds >= 0 && a.autoLockSeconds <= 60,
      true, // dữ liệu luôn được mã hoá
    ];
    final score = checks.where((x) => x).length;
    final (String level, Color color) = switch (score) {
      4 => ('Cao', Colors.green),
      3 => ('Khá', Colors.lightGreen),
      _ => ('Trung bình', Colors.orange),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Trung tâm bảo mật')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: score / checks.length,
                              strokeWidth: 7,
                              color: color,
                              backgroundColor: color.withValues(alpha: 0.15),
                            ),
                          ),
                          Text(
                            '$score/${checks.length}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mức bảo mật',
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            level,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                          if (score < 4)
                            Text(
                              'Bật sinh trắc học và tự khoá ≤ 1 phút để đạt '
                              'mức cao.',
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
            const SectionTitle('Xác thực'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.password),
                    title: const Text('Mật khẩu'),
                    subtitle: const Text(
                      'Đã đặt · không lưu dạng thuần · chạm để đổi',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(biometricIcon),
                    title: Text('Đăng nhập bằng $biometricName'),
                    subtitle: Text(
                      c.biometricAvailable
                          ? (a.biometricEnabled ? 'Đang bật' : 'Đang tắt')
                          : c.service.describeSupport(c.support),
                    ),
                    value: a.biometricEnabled,
                    onChanged: c.biometricAvailable || a.biometricEnabled
                        ? (v) => toggleBiometric(context, v)
                        : null,
                  ),
                  const FaceUnlockTile(),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: const Text('Tự động khoá'),
                    subtitle: Text(
                      AppController.autoLockOptions[a.autoLockSeconds] ??
                          '${a.autoLockSeconds} giây',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => pickAutoLock(context),
                  ),
                ],
              ),
            ),
            const SectionTitle('Mã hoá dữ liệu'),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(Icons.enhanced_encryption_outlined),
                    title: Text('AES-256-GCM'),
                    subtitle: Text(
                      'Ghi chú, nhật ký và tệp được mã hoá trước khi lưu. '
                      'Mỗi lần mã hoá dùng nonce mới.',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.key_outlined),
                    title: Text(
                      theme.platform == TargetPlatform.iOS
                          ? 'Khoá bảo vệ bởi iOS Keychain'
                          : 'Khoá bảo vệ bởi Android Keystore',
                    ),
                    subtitle: const Text(
                      'Khoá dữ liệu chỉ mở được bằng mật khẩu (PBKDF2) hoặc '
                      'sinh trắc học qua biometric_storage.',
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle('Hoạt động'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.login),
                    title: const Text('Đăng nhập gần nhất'),
                    subtitle: Text(
                      a.lastLoginAt == null
                          ? 'Chưa có'
                          : formatDateTime(a.lastLoginAt!),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Ngày tạo tài khoản'),
                    subtitle: Text(formatDate(a.createdAt)),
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
