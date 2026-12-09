// PHỤ TRÁCH: Tô Minh Thức
//
// Trang chủ: giới thiệu đề tài, cách hoạt động, nút vào demo, thành viên nhóm.

import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../services/biometric_service.dart';
import '../widgets/common_widgets.dart';
import 'lock_screen.dart';
import 'secret_note_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.service});

  final BiometricService service;

  static const _members = [
    ('Tô Minh Thức', '2380602201', 'Lý thuyết, khoá ứng dụng'),
    ('Phan Thanh Trọng', '2380602351', 'Cài đặt, cấu hình, service'),
    ('Phạm Thái Phong', '2380601685', 'Giao diện, demo, kiểm thử'),
  ];

  void _lockApp(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => LockScreen(service: service)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Trang chủ'),
        actions: [
          IconButton(
            tooltip: 'Khoá ứng dụng',
            icon: const Icon(Icons.lock_outline),
            onPressed: () => _lockApp(context),
          ),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  // ---------- Tiêu đề ----------
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          size: 34,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kAppName,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Demo package biometric_storage',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ---------- Cách hoạt động ----------
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cách hoạt động',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 16),
                          _Step(
                            number: 1,
                            title: 'Xác thực',
                            text: 'Quét $biometricName để chứng minh bạn là '
                                'chủ thiết bị.',
                          ),
                          const _Step(
                            number: 2,
                            title: 'Mã hoá',
                            text: 'Dữ liệu được mã hoá bằng khoá nằm trong '
                                'Android Keystore hoặc iOS Keychain.',
                          ),
                          const _Step(
                            number: 3,
                            title: 'Giải mã',
                            text: 'Chỉ đọc lại được sau khi xác thực thành '
                                'công.',
                            last: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ---------- Nút vào demo ----------
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SecretNoteScreen(service: service),
                      ),
                    ),
                    icon: const Icon(Icons.edit_note),
                    label: const Text('Mở Ghi chú bí mật'),
                  ),
                  const SizedBox(height: 28),

                  // ---------- Thành viên ----------
                  Text(
                    'Thành viên nhóm',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < _members.length; i++) ...[
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: scheme.primaryContainer,
                              foregroundColor: scheme.onPrimaryContainer,
                              child: Text(_members[i].$1.split(' ').last[0]),
                            ),
                            title: Text(
                              _members[i].$1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'MSSV ${_members[i].$2}\n${_members[i].$3}',
                            ),
                            isThreeLine: true,
                          ),
                          if (i < _members.length - 1)
                            const Divider(height: 1, indent: 20, endIndent: 20),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      'Môn Lập trình di động · biometric_storage',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Một bước trong phần "Cách hoạt động".
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.text,
    this.last = false,
  });

  final int number;
  final String title;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            child: Text(
              '$number',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
