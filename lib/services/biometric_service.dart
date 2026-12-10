// PHỤ TRÁCH: Phan Thanh Trọng
//
// Tầng service bọc package biometric_storage. Màn hình (UI) chỉ gọi các hàm
// ở đây, không gọi trực tiếp BiometricStorage để dễ thay thế và kiểm thử.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Kết quả trả về cho UI, để UI không phải biết về AuthException.
class BiometricResult<T> {
  final T? data;
  final String? error;

  /// true nếu người dùng tự bấm Huỷ: UI có thể bỏ qua, không cần báo lỗi đỏ.
  final bool canceled;

  const BiometricResult.ok([this.data]) : error = null, canceled = false;
  const BiometricResult.fail(this.error, {this.canceled = false}) : data = null;

  bool get isOk => error == null;
}

class BiometricService {
  /// Tên storage mặc định: ghi chú bí mật (màn hình của Phong).
  static const storageName = 'secret_note';

  /// Tên storage dùng cho khoá ứng dụng (màn hình của Thức).
  static const appLockStorage = 'app_lock';

  /// Tuỳ chọn khi mở storage. Kết quả thử nghiệm:
  ///  - authenticationValidityDurationSeconds = -1: mỗi lần đọc/ghi đều phải
  ///    quét vân tay (an toàn nhất, hợp với demo). Nếu đặt 30 thì trong 30 giây
  ///    sau lần quét đầu sẽ không hỏi lại, nhưng trên Android khi đó KHÔNG hiện
  ///    hộp thoại tuỳ chỉnh được (dùng màn hình khoá hệ thống).
  ///  - androidBiometricOnly = true: chỉ cho vân tay / khuôn mặt, không cho
  ///    dùng PIN/mật khẩu thay thế. Đặt false thì máy không có vân tay vẫn
  ///    dùng được bằng PIN.
  ///  - authenticationRequired = false: chỉ mã hoá, KHÔNG hỏi vân tay
  ///    (không dùng trong đề tài này).
  static final _options = StorageFileInitOptions(
    authenticationValidityDurationSeconds: -1,
    androidBiometricOnly: true,
    darwinBiometricOnly: true,
  );

  /// Tên storage chứa danh sách người dùng (tên + id, không bí mật).
  static const usersStorage = 'users';

  /// authenticationRequired = false: vẫn mã hoá bằng Keystore / Keychain nhưng
  /// KHÔNG hỏi vân tay. Dùng cho danh sách người dùng để trang chủ hiện ngay.
  static final _plainOptions = StorageFileInitOptions(
    authenticationRequired: false,
  );

  /// Đọc storage chỉ mã hoá (không hỏi sinh trắc học).
  Future<BiometricResult<String?>> loadPlain(String name) {
    return _guard(() async {
      final file = await BiometricStorage().getStorage(
        name,
        options: _plainOptions,
      );
      return file.read();
    });
  }

  /// Ghi storage chỉ mã hoá (không hỏi sinh trắc học).
  Future<BiometricResult<void>> savePlain(String name, String content) {
    return _guard(() async {
      final file = await BiometricStorage().getStorage(
        name,
        options: _plainOptions,
      );
      await file.write(content);
    });
  }

  /// Xoá storage chỉ mã hoá.
  Future<BiometricResult<void>> deletePlain(String name) {
    return _guard(() async {
      final file = await BiometricStorage().getStorage(
        name,
        options: _plainOptions,
      );
      await file.delete();
    });
  }

  /// Kiểm tra máy có dùng được vân tay / Face ID không.
  Future<CanAuthenticateResponse> checkSupport() {
    return BiometricStorage().canAuthenticate();
  }

  /// true nếu máy dùng được sinh trắc học ngay.
  Future<bool> isSupported() async =>
      await checkSupport() == CanAuthenticateResponse.success;

  /// Chuyển mã CanAuthenticateResponse thành câu tiếng Việt cho UI.
  String describeSupport(CanAuthenticateResponse r) {
    switch (r) {
      case CanAuthenticateResponse.success:
        return 'Thiết bị hỗ trợ vân tay / Face ID. Sẵn sàng!';
      case CanAuthenticateResponse.errorHwUnavailable:
        return 'Cảm biến sinh trắc học đang bận hoặc tạm thời không dùng được. '
            'Hãy thử lại sau.';
      case CanAuthenticateResponse.errorNoBiometricEnrolled:
        return 'Máy chưa đăng ký vân tay / Face ID. '
            'Vào Cài đặt → Bảo mật để thêm.';
      case CanAuthenticateResponse.errorNoHardware:
        return 'Thiết bị này không có cảm biến vân tay / Face ID.';
      case CanAuthenticateResponse.errorPasscodeNotSet:
        return 'Máy chưa đặt mật khẩu / mã PIN khoá màn hình. '
            'Hãy đặt mã khoá trước khi dùng sinh trắc học.';
      case CanAuthenticateResponse.statusUnknown:
        return 'Không xác định được trạng thái sinh trắc học của máy.';
      case CanAuthenticateResponse.unsupported:
        return 'Nền tảng này không hỗ trợ biometric_storage.';
    }
  }

  Future<BiometricStorageFile> _open(String name, PromptInfo? promptInfo) {
    return BiometricStorage().getStorage(
      name,
      options: _options,
      promptInfo: promptInfo ?? PromptInfo.defaultValues,
    );
  }

  /// Ghi dữ liệu (sẽ hiện hộp thoại quét vân tay).
  Future<BiometricResult<void>> save(
    String content, {
    String name = storageName,
    PromptInfo? promptInfo,
  }) {
    if (content.trim().isEmpty) {
      return Future.value(
        const BiometricResult.fail('Nội dung trống, không có gì để lưu.'),
      );
    }
    return _guard(() async {
      final file = await _open(name, promptInfo);
      await file.write(content);
    });
  }

  /// Đọc dữ liệu (sẽ hiện hộp thoại quét vân tay). Trả về null nếu chưa có.
  Future<BiometricResult<String?>> load({
    String name = storageName,
    PromptInfo? promptInfo,
  }) {
    return _guard(() async {
      final file = await _open(name, promptInfo);
      return file.read();
    });
  }

  /// Xoá dữ liệu.
  Future<BiometricResult<void>> delete({
    String name = storageName,
    PromptInfo? promptInfo,
  }) {
    return _guard(() async {
      final file = await _open(name, promptInfo);
      await file.delete();
    });
  }

  /// Bắt lỗi chung và đổi sang BiometricResult với câu tiếng Việt.
  Future<BiometricResult<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return BiometricResult.ok(await action());
    } on AuthException catch (e) {
      return BiometricResult.fail(
        describeAuthError(e.code),
        canceled: e.code == AuthExceptionCode.userCanceled,
      );
    } on BiometricStorageException catch (e) {
      return BiometricResult.fail('Lỗi bộ lưu trữ bảo mật: ${e.message}');
    } on PlatformException catch (e) {
      return BiometricResult.fail(_describePlatformError(e));
    } catch (e) {
      return BiometricResult.fail('Lỗi không xác định: $e');
    }
  }

  /// Chuyển mã lỗi xác thực thành câu tiếng Việt.
  String describeAuthError(AuthExceptionCode code) {
    switch (code) {
      case AuthExceptionCode.userCanceled:
        return 'Bạn đã huỷ xác thực.';
      case AuthExceptionCode.canceled:
        return 'Xác thực bị gián đoạn (chuyển ứng dụng, tắt màn hình...). '
            'Hãy thử lại.';
      case AuthExceptionCode.timeout:
        return 'Hết thời gian chờ quét vân tay. Hãy thử lại.';
      case AuthExceptionCode.linuxAppArmorDenied:
        return 'Hệ thống (AppArmor) chặn truy cập kho khoá.';
      case AuthExceptionCode.unknown:
        return 'Xác thực thất bại vì lỗi không rõ. Hãy thử lại.';
    }
  }

  String _describePlatformError(PlatformException e) =>
      describePlatformError('${e.code} ${e.message ?? ''}');

  /// Đổi thông báo lỗi gốc của Android / iOS thành câu tiếng Việt.
  @visibleForTesting
  String describePlatformError(String msg) {
    // Trên một số máy Android, canAuthenticate() vẫn báo "hỗ trợ" dù máy chưa
    // đăng ký vân tay nào; tới lúc tạo khoá Android mới từ chối.
    if (msg.contains('must be enrolled') ||
        msg.contains('No biometrics enrolled') ||
        msg.contains('NoBiometricEnrolled')) {
      return 'Máy chưa đăng ký vân tay (hoặc không có cảm biến vân tay). '
          'Vào Cài đặt điện thoại → Bảo mật → Vân tay để thêm, rồi bật lại.';
    }
    // Khoá bị vô hiệu khi người dùng thêm/xoá vân tay sau khi đã lưu dữ liệu.
    if (msg.contains('KeyPermanentlyInvalidated')) {
      return 'Vân tay trên máy đã thay đổi nên khoá cũ không còn hợp lệ. '
          'Hãy xoá dữ liệu cũ và lưu lại.';
    }
    if (msg.contains('Lockout') || msg.contains('lockout')) {
      return 'Quét sai quá nhiều lần, cảm biến đang bị khoá tạm thời.';
    }
    return 'Lỗi nền tảng: ${msg.trim()}';
  }
}
