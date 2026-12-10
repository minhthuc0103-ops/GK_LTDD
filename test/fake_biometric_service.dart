// Bản giả để test: không cần cảm biến thật, không ghi xuống máy.

import 'dart:typed_data';

import 'package:biometric_storage/biometric_storage.dart';
import 'package:gk_ltdd/data/file_store.dart';
import 'package:gk_ltdd/services/biometric_service.dart';
import 'package:gk_ltdd/services/face_unlock_service.dart';

class FakeBiometricService extends BiometricService {
  FakeBiometricService({this.support = CanAuthenticateResponse.success});

  CanAuthenticateResponse support;

  /// Lần quét sinh trắc học kế tiếp sẽ báo "người dùng huỷ".
  bool cancelNext = false;

  /// Số lần đã hiện hộp thoại sinh trắc học (đọc / ghi storage có xác thực).
  int prompts = 0;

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
    prompts++;
    return _canceled<String?>() ?? BiometricResult.ok(store[name]);
  }

  @override
  Future<BiometricResult<void>> save(
    String content, {
    String name = BiometricService.storageName,
    PromptInfo? promptInfo,
  }) async {
    prompts++;
    final canceled = _canceled<void>();
    if (canceled != null) return canceled;
    store[name] = content;
    return const BiometricResult.ok();
  }

  @override
  Future<BiometricResult<void>> delete({
    String name = BiometricService.storageName,
    PromptInfo? promptInfo,
  }) async {
    store.remove(name);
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
  Future<BiometricResult<void>> deletePlain(String name) async {
    store.remove(name);
    return const BiometricResult.ok();
  }
}

class MemoryFileStore implements FileStore {
  final Map<String, Uint8List> files = {};

  @override
  Future<void> write(String name, List<int> bytes) async =>
      files[name] = Uint8List.fromList(bytes);

  @override
  Future<Uint8List?> read(String name) async => files[name];

  @override
  Future<void> delete(String name) async => files.remove(name);
}

/// Chọn / xuất tệp giả: trả về tệp đặt sẵn, ghi lại tệp đã xuất.
class FakeFileGateway extends FileGateway {
  FakeFileGateway();

  PickedFile? nextPick;
  final Map<String, Uint8List> saved = {};

  @override
  Future<PickedFile?> pick({required bool imagesOnly}) async {
    final f = nextPick;
    nextPick = null;
    return f;
  }

  @override
  Future<String?> save(String fileName, Uint8List bytes) async {
    saved[fileName] = bytes;
    return '/fake/$fileName';
  }
}

/// Giả lập nhận diện khuôn mặt (local_auth) để test không cần camera.
class FakeFaceUnlockService extends FaceUnlockService {
  FakeFaceUnlockService({this.available = true});

  bool available;

  /// Lần quét tới trả về lỗi này (vd: huỷ, không nhận ra).
  String? failNext;
  int prompts = 0;

  @override
  bool get platformSupported => true;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String?> authenticate(String reason) async {
    prompts++;
    final err = failNext;
    failNext = null;
    return err;
  }
}
