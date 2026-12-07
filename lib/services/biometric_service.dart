// PHỤ TRÁCH: Phan Thanh Trọng
//
// Tầng service bọc package biometric_storage. Màn hình (UI) chỉ gọi các hàm
// ở đây, không gọi trực tiếp BiometricStorage để dễ thay thế và kiểm thử.

import 'package:biometric_storage/biometric_storage.dart';

/// Kết quả trả về cho UI, để UI không phải biết về AuthException.
class BiometricResult<T> {
  final T? data;
  final String? error;

  const BiometricResult.ok([this.data]) : error = null;
  const BiometricResult.fail(this.error) : data = null;

  bool get isOk => error == null;
}

class BiometricService {
  /// Tên "file" lưu trữ. Mỗi tên là một vùng mã hóa riêng.
  static const storageName = 'secret_note';

  /// Kiểm tra máy có dùng được vân tay / Face ID không.
  Future<CanAuthenticateResponse> checkSupport() {
    return BiometricStorage().canAuthenticate();
  }

  /// Chuyển mã CanAuthenticateResponse thành câu tiếng Việt cho UI.
  String describeSupport(CanAuthenticateResponse r) {
    // TODO(Trọng): bổ sung đủ các trường hợp và câu chữ thân thiện hơn.
    switch (r) {
      case CanAuthenticateResponse.success:
        return 'Thiết bị hỗ trợ sinh trắc học';
      case CanAuthenticateResponse.errorNoBiometricEnrolled:
        return 'Chưa đăng ký vân tay / Face ID trong Cài đặt';
      case CanAuthenticateResponse.errorNoHardware:
        return 'Thiết bị không có cảm biến sinh trắc học';
      default:
        return 'Không dùng được sinh trắc học (${r.name})';
    }
  }

  Future<BiometricStorageFile> _open({PromptInfo? promptInfo}) {
    // TODO(Trọng): thử các tuỳ chọn StorageFileInitOptions
    //  - authenticationValidityDurationSeconds: -1 (hỏi mỗi lần) hay 30 giây
    //  - androidBiometricOnly: chỉ vân tay hay cho phép cả PIN
    return BiometricStorage().getStorage(
      storageName,
      options: StorageFileInitOptions(),
      promptInfo: promptInfo ?? PromptInfo.defaultValues,
    );
  }

  /// Ghi dữ liệu (sẽ hiện hộp thoại quét vân tay).
  Future<BiometricResult<void>> save(String content, {PromptInfo? promptInfo}) {
    return _guard(() async {
      final file = await _open(promptInfo: promptInfo);
      await file.write(content);
    });
  }

  /// Đọc dữ liệu (sẽ hiện hộp thoại quét vân tay). Trả về null nếu chưa có.
  Future<BiometricResult<String?>> load({PromptInfo? promptInfo}) {
    return _guard(() async {
      final file = await _open(promptInfo: promptInfo);
      return file.read();
    });
  }

  /// Xoá dữ liệu.
  Future<BiometricResult<void>> delete({PromptInfo? promptInfo}) {
    return _guard(() async {
      final file = await _open(promptInfo: promptInfo);
      await file.delete();
    });
  }

  /// Bắt lỗi chung và đổi sang BiometricResult.
  Future<BiometricResult<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return BiometricResult.ok(await action());
    } on AuthException catch (e) {
      // TODO(Trọng): xử lý riêng từng mã: userCanceled, canceled, timeout...
      return BiometricResult.fail('Xác thực thất bại: ${e.code.name}');
    } catch (e) {
      return BiometricResult.fail('Lỗi: $e');
    }
  }
}
