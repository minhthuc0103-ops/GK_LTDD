// Service giả để test giao diện mà không cần cảm biến vân tay thật.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:gk_ltdd/services/biometric_service.dart';

class FakeBiometricService extends BiometricService {
  FakeBiometricService({this.support = CanAuthenticateResponse.success});

  CanAuthenticateResponse support;

  /// Lần đọc/ghi/xoá kế tiếp sẽ báo "người dùng huỷ".
  bool cancelNext = false;

  /// Dữ liệu giả, theo tên storage.
  final Map<String, String> store = {};

  BiometricResult<T>? _canceled<T>() {
    if (!cancelNext) return null;
    cancelNext = false;
    return const BiometricResult.fail('Bạn đã huỷ xác thực.', canceled: true);
  }

  @override
  Future<CanAuthenticateResponse> checkSupport() async => support;

  @override
  Future<BiometricResult<String?>> load({
    String name = BiometricService.storageName,
    PromptInfo? promptInfo,
  }) async {
    return _canceled<String?>() ?? BiometricResult.ok(store[name]);
  }

  @override
  Future<BiometricResult<void>> save(
    String content, {
    String name = BiometricService.storageName,
    PromptInfo? promptInfo,
  }) async {
    final canceled = _canceled<void>();
    if (canceled != null) return canceled;
    if (content.trim().isEmpty) {
      return const BiometricResult.fail('Nội dung trống, không có gì để lưu.');
    }
    store[name] = content;
    return const BiometricResult.ok();
  }

  @override
  Future<BiometricResult<String?>> loadPlain(String name) async =>
      BiometricResult.ok(store[name]);

  @override
  Future<BiometricResult<void>> savePlain(String name, String content) async {
    store[name] = content;
    return const BiometricResult.ok();
  }

  @override
  Future<BiometricResult<void>> delete({
    String name = BiometricService.storageName,
    PromptInfo? promptInfo,
  }) async {
    final canceled = _canceled<void>();
    if (canceled != null) return canceled;
    store.remove(name);
    return const BiometricResult.ok();
  }
}
