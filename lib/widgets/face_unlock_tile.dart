// Công tắc "Đăng nhập bằng khuôn mặt" (chỉ hiện trên Android). Dùng ở
// Cài đặt và Trung tâm bảo mật.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import 'ui_helpers.dart';

class FaceUnlockTile extends StatelessWidget {
  const FaceUnlockTile({super.key, this.showDivider = true});

  final bool showDivider;

  static Future<void> toggle(BuildContext context, bool on) async {
    final c = AppScope.read(context);
    if (on) {
      final ok = await confirmDialog(
        context,
        title: 'Bật đăng nhập bằng khuôn mặt?',
        message: 'Nhận diện khuôn mặt trên Android dùng camera thường (2D), '
            'bảo mật thấp hơn vân tay: người có khuôn mặt giống bạn hoặc '
            'ảnh chụp có thể mở được trên một số máy. Mật khẩu vẫn là lớp '
            'bảo vệ chính.',
        confirmText: 'Vẫn bật',
      );
      if (!ok || !context.mounted) return;
    }
    final err = await c.setFaceUnlock(on);
    if (context.mounted) {
      showResult(
        context,
        err,
        on ? 'Đã bật đăng nhập bằng khuôn mặt' : 'Đã tắt đăng nhập bằng khuôn mặt',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final a = c.current;
    if (a == null || !c.face.platformSupported) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDivider) const Divider(height: 1),
        SwitchListTile(
          key: const Key('face_unlock_switch'),
          secondary: const Icon(Icons.face_retouching_natural),
          title: const Text('Đăng nhập bằng khuôn mặt'),
          subtitle: Text(
            c.faceAvailable || a.faceUnlockEnabled
                ? 'Bảo mật thấp hơn vân tay · '
                      '${a.faceUnlockEnabled ? 'Đang bật' : 'Đang tắt'}'
                : 'Máy chưa đăng ký khuôn mặt hoặc không cho ứng dụng dùng',
          ),
          value: a.faceUnlockEnabled,
          onChanged: c.faceAvailable || a.faceUnlockEnabled
              ? (v) => toggle(context, v)
              : null,
        ),
      ],
    );
  }
}
