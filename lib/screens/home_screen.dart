// PHỤ TRÁCH: Tô Minh Thức
//
// Màn hình chính: giới thiệu đề tài, thành viên nhóm, nút vào demo.

import 'package:material_ui/material_ui.dart';

import 'secret_note_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _members = [
    ('Tô Minh Thức', '2380602201', 'Nhóm trưởng · Lý thuyết, khoá ứng dụng'),
    ('Phan Thanh Trọng', '2380602351', 'Cài đặt, cấu hình, service'),
    ('Phạm Thái Phong', '2380601685', 'Giao diện, demo, kiểm thử'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('GK LTDD · biometric_storage')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Xác thực vân tay / Face ID', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text(
            'Demo package biometric_storage: lưu dữ liệu mã hoá, '
            'chỉ đọc được sau khi xác thực sinh trắc học.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SecretNoteScreen()),
            ),
            icon: const Icon(Icons.fingerprint),
            label: const Text('Mở demo Ghi chú bí mật'),
          ),
          const SizedBox(height: 24),
          Text('Thành viên nhóm', style: theme.textTheme.titleMedium),
          for (final (name, mssv, role) in _members)
            ListTile(
              leading: CircleAvatar(child: Text(name.split(' ').last[0])),
              title: Text('$name · $mssv'),
              subtitle: Text(role),
            ),
        ],
      ),
    );
  }
}
