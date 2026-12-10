// Đăng nhập bằng khuôn mặt trên Android, dùng package local_auth.
//
// Nhận diện khuôn mặt của đa số máy Android (Samsung, OPPO...) chỉ dùng camera
// 2D nên Android xếp loại "sinh trắc học yếu" (BIOMETRIC_WEAK). Loại này
// KHÔNG được mở khoá Keystore, nên biometric_storage không dùng được. local_auth
// cho phép cả loại yếu, nhưng chỉ trả lời đúng / sai (không gắn với khoá mã
// hoá) -> bảo mật thấp hơn vân tay, app ghi rõ điều này cho người dùng.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

class FaceUnlockService {
  FaceUnlockService([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// Chỉ bật cho Android (iPhone đã dùng Face ID qua biometric_storage).
  bool get platformSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Máy có ít nhất một loại sinh trắc học (kể cả loại yếu như khuôn mặt) đã
  /// đăng ký và app được phép dùng.
  Future<bool> isAvailable() async {
    if (!platformSupported) return false;
    try {
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      // PlatformException, LocalAuthException, MissingPluginException...
      return false;
    }
  }

  /// Hiện hộp thoại quét. Trả về null nếu thành công, ngược lại là câu lỗi.
  Future<String?> authenticate(String reason) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        // Mặc định = true: nhận ra khuôn mặt rồi vẫn bắt bấm thêm "Xác nhận",
        // không bấm thì hết giờ và báo không xác thực được.
        sensitiveTransaction: false,
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'Xác thực Secret Note',
            signInHint: 'Nhìn vào camera trước hoặc chạm cảm biến vân tay',
            cancelButton: 'Huỷ',
          ),
        ],
      );
      return ok ? null : 'Không nhận diện được. Hãy thử lại.';
    } on LocalAuthException catch (e) {
      return describe(e.code);
    } on PlatformException catch (e) {
      return 'Lỗi xác thực: ${e.message ?? e.code}';
    }
  }

  static String describe(LocalAuthExceptionCode code) {
    switch (code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
      case LocalAuthExceptionCode.userRequestedFallback:
        return 'Bạn đã huỷ xác thực.';
      case LocalAuthExceptionCode.noBiometricsEnrolled:
        return 'Máy chưa đăng ký khuôn mặt / vân tay. '
            'Vào Cài đặt → Bảo mật → Sinh trắc học để thêm.';
      case LocalAuthExceptionCode.noCredentialsSet:
        return 'Máy chưa đặt mật khẩu / mã khoá màn hình.';
      case LocalAuthExceptionCode.noBiometricHardware:
        return 'Máy không hỗ trợ sinh trắc học cho ứng dụng.';
      case LocalAuthExceptionCode.temporaryLockout:
        return 'Thử sai quá nhiều lần, hãy đợi một lúc rồi thử lại.';
      case LocalAuthExceptionCode.biometricLockout:
        return 'Sinh trắc học đã bị khoá. Mở khoá màn hình máy bằng mật khẩu '
            'rồi thử lại.';
      case LocalAuthExceptionCode.timeout:
        return 'Hết thời gian quét. Hãy thử lại.';
      default:
        return 'Không xác thực được (${code.name}).';
    }
  }
}
