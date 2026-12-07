// PHỤ TRÁCH: Tô Minh Thức
//
// Màn hình khoá ứng dụng: mở app phải quét vân tay / Face ID mới vào được
// HomeScreen. Dùng chung BiometricService của Trọng.

import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _status = 'Ứng dụng đang bị khoá';

  Future<void> _unlock() async {
    // TODO(Thức):
    //  1. Gọi BiometricService().checkSupport(). Nếu máy không hỗ trợ thì
    //     cho vào thẳng và báo lý do.
    //  2. Lần đầu: ghi một "khoá mở app" vào storage riêng (tên 'app_lock').
    //     Các lần sau: đọc storage đó, đọc được nghĩa là xác thực thành công.
    //  3. Thành công thì chuyển sang HomeScreen, thất bại thì hiện lỗi vào _status.
    //  (Có thể cần thêm vào BiometricService tham số tên storage, bàn với Trọng.)
    setState(() => _status = 'Chưa làm: tạm thời cho vào thẳng');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock, size: 96),
            const SizedBox(height: 16),
            Text(_status),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _unlock,
              icon: const Icon(Icons.fingerprint),
              label: const Text('Mở khoá'),
            ),
          ],
        ),
      ),
    );
  }
}
