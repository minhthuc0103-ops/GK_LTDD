// Mục "Đăng nhập bằng sinh trắc học" trong Cài đặt và Trung tâm bảo mật.
// Bấm vào hiện bảng chọn 1 trong 2 chế độ:
//  - Bảo mật cao (vân tay): biometric_storage, chỉ nhận sinh trắc học loại mạnh.
//  - Dễ dùng (cho phép khuôn mặt): local_auth, nhận cả khuôn mặt 2D (loại yếu).
// Android không cho app chọn cảm biến: hộp quét do hệ điều hành mở, máy tự
// chọn vân tay hay khuôn mặt. Hai chế độ chỉ khác nhau ở mức bảo mật.

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import 'ui_helpers.dart';

class BiometricMethodTile extends StatelessWidget {
  const BiometricMethodTile({super.key});

  static String label(BiometricMethod m) => switch (m) {
    BiometricMethod.fingerprint => 'Bảo mật cao (vân tay)',
    BiometricMethod.face => 'Dễ dùng (cho phép khuôn mặt)',
    BiometricMethod.none => 'Tắt',
  };

  static IconData icon(BiometricMethod m) => switch (m) {
    BiometricMethod.fingerprint => Icons.fingerprint,
    BiometricMethod.face => Icons.face_retouching_natural,
    BiometricMethod.none => Icons.fingerprint,
  };

  /// Hiện bảng chọn, rồi bật cách đã chọn (tắt cách còn lại).
  static Future<void> choose(BuildContext context) async {
    final c = AppScope.read(context);
    final current = c.biometricMethod;
    // Face ID của iPhone đi qua biometric_storage như vân tay, nên trên
    // iPhone chỉ có một lựa chọn; khuôn mặt riêng chỉ có trên Android.
    final faceOption = c.face.platformSupported;
    final picked = await showModalBottomSheet<BiometricMethod>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 4),
                child: Text(
                  'Chọn chế độ sinh trắc học',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
              if (faceOption)
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    'Máy sẽ tự chọn quét vân tay hay khuôn mặt, ứng dụng không '
                    'chọn được. Hai chế độ khác nhau ở mức bảo mật.',
                  ),
                ),
              _option(
                ctx,
                key: 'method_fingerprint',
                method: BiometricMethod.fingerprint,
                current: current,
                title: faceOption
                    ? label(BiometricMethod.fingerprint)
                    : 'Đăng nhập bằng $biometricName',
                iconData: faceOption ? Icons.fingerprint : biometricIcon,
                subtitle: c.biometricAvailable
                    ? faceOption
                          ? 'Chỉ nhận sinh trắc học loại mạnh (thường là vân tay). '
                                'Khoá nằm trong chip bảo mật.'
                          : 'Khoá nằm trong chip bảo mật của máy'
                    : c.service.describeSupport(c.support),
                enabled: c.biometricAvailable,
              ),
              if (faceOption)
                _option(
                  ctx,
                  key: 'method_face',
                  method: BiometricMethod.face,
                  current: current,
                  title: label(BiometricMethod.face),
                  iconData: Icons.face_retouching_natural,
                  subtitle: c.faceAvailable
                      ? 'Nhận cả khuôn mặt 2D, máy chọn vân tay hoặc khuôn mặt. '
                            'Bảo mật thấp hơn.'
                      : 'Máy chưa đăng ký sinh trắc học hoặc không cho ứng dụng dùng',
                  enabled: c.faceAvailable,
                ),
              if (current != BiometricMethod.none)
                ListTile(
                  key: const Key('method_none'),
                  leading: const Icon(Icons.block),
                  title: const Text('Tắt đăng nhập bằng sinh trắc học'),
                  subtitle: const Text('Chỉ đăng nhập bằng mật khẩu'),
                  onTap: () => Navigator.pop(ctx, BiometricMethod.none),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == current || !context.mounted) return;
    if (picked == BiometricMethod.face) {
      final ok = await confirmDialog(
        context,
        title: 'Dùng chế độ Dễ dùng?',
        message:
            'Chế độ này cho phép cả nhận diện khuôn mặt bằng camera thường (2D), '
            'bảo mật thấp hơn vân tay: người có khuôn mặt giống bạn hoặc '
            'ảnh chụp có thể mở được trên một số máy. Mật khẩu vẫn là lớp '
            'bảo vệ chính.',
        confirmText: 'Vẫn dùng',
      );
      if (!ok || !context.mounted) return;
    }
    final err = await c.setBiometricMethod(picked);
    if (context.mounted) {
      showResult(
        context,
        err,
        picked == BiometricMethod.none
            ? 'Đã tắt đăng nhập bằng sinh trắc học'
            : 'Đã chuyển sang: ${label(picked)}',
      );
    }
  }

  static Widget _option(
    BuildContext ctx, {
    required String key,
    required BiometricMethod method,
    required BiometricMethod current,
    required String title,
    required IconData iconData,
    required String subtitle,
    required bool enabled,
  }) {
    final selected = method == current;
    return ListTile(
      key: Key(key),
      leading: Icon(iconData),
      title: Text(title),
      subtitle: Text(subtitle),
      selected: selected,
      enabled: enabled || selected,
      trailing: selected
          ? const Icon(Icons.check_circle)
          : const Icon(Icons.radio_button_unchecked),
      onTap: () => Navigator.pop(ctx, method),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    if (c.current == null) return const SizedBox.shrink();
    final m = c.biometricMethod;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1),
        ListTile(
          key: const Key('biometric_method_tile'),
          leading: Icon(m == BiometricMethod.none ? biometricIcon : icon(m)),
          title: const Text('Đăng nhập bằng sinh trắc học'),
          subtitle: Text(
            m == BiometricMethod.none
                ? 'Đang tắt · bấm để chọn chế độ'
                : 'Đang dùng: ${label(m)} · bấm để đổi',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => choose(context),
        ),
      ],
    );
  }
}
