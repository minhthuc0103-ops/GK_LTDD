// Lưu tài khoản và dữ liệu đã mã hoá xuống máy thông qua biometric_storage.
//
//  - "accounts", "app_settings", "data_<id>": storage chỉ mã hoá
//    (authenticationRequired = false). Nội dung "data_<id>" còn được mã hoá
//    thêm một lớp AES-256-GCM bằng khoá dữ liệu của tài khoản.
//  - "bio_<id>": khoá dữ liệu, chỉ đọc được sau khi quét sinh trắc học.

import 'dart:convert';
import 'dart:typed_data';

import 'package:biometric_storage/biometric_storage.dart';

import '../models/account.dart';
import '../models/vault_data.dart';
import '../security/crypto_service.dart';
import '../services/biometric_service.dart';

class AccountRepository {
  AccountRepository(this.service, this.crypto);

  final BiometricService service;
  final CryptoService crypto;

  static const accountsStorage = 'accounts';
  static const settingsStorage = 'app_settings';

  // ---------- Danh sách tài khoản ----------
  Future<List<Account>> loadAll() async {
    final r = await service.loadPlain(accountsStorage);
    return r.isOk ? Account.decodeList(r.data) : [];
  }

  /// Trả về câu báo lỗi, hoặc null nếu lưu được.
  Future<String?> saveAll(List<Account> list) async {
    final r = await service.savePlain(
      accountsStorage,
      Account.encodeList(list),
    );
    return r.error;
  }

  // ---------- Cài đặt chung của app (không nhạy cảm) ----------
  Future<Map<String, dynamic>> loadSettings() async {
    final r = await service.loadPlain(settingsStorage);
    if (!r.isOk || r.data == null) return {};
    try {
      return jsonDecode(r.data!) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveSettings(Map<String, dynamic> settings) =>
      service.savePlain(settingsStorage, jsonEncode(settings));

  // ---------- Khoá dữ liệu ----------
  /// Tạo tài khoản mới: sinh khoá dữ liệu ngẫu nhiên, bọc bằng khoá từ mật khẩu.
  Future<({Account account, Uint8List key})> create(
    String name,
    String username,
    String password,
  ) async {
    final key = crypto.newDataKey();
    final account = await _wrap(
      Account(
        id: uniqueId(),
        name: name,
        username: username,
        salt: '',
        wrappedKey: '',
        iterations: crypto.pinIterations,
        createdAt: DateTime.now(),
      ),
      key,
      password,
    );
    return (account: account, key: key);
  }

  /// Bọc lại khoá dữ liệu bằng mật khẩu (dùng khi tạo tài khoản, đổi và đặt lại mật khẩu).
  Future<Account> rewrap(Account a, Uint8List key, String password) =>
      _wrap(a, key, password);

  Future<Account> _wrap(Account a, Uint8List key, String password) async {
    final salt = crypto.randomBytes(16);
    final kek = await crypto.deriveKey(password, salt);
    final wrapped = await crypto.encrypt(key, kek);
    return a.copyWith(
      salt: base64Encode(salt),
      wrappedKey: base64Encode(wrapped),
      iterations: crypto.pinIterations,
    );
  }

  /// Mở khoá dữ liệu bằng mật khẩu. Sai mật khẩu thì trả về null (MAC của GCM sai).
  Future<Uint8List?> unwrapWithPassword(Account a, String password) async {
    try {
      final kek = await crypto.deriveKey(
        password,
        base64Decode(a.salt),
        iterations: a.iterations,
      );
      return await crypto.decrypt(base64Decode(a.wrappedKey), kek);
    } on CryptoFailure {
      return null;
    } on FormatException {
      return null;
    }
  }

  PromptInfo _prompt(String title, String name) => PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: title,
      subtitle: 'Secret Note · $name',
      negativeButton: 'Dùng mật khẩu',
      confirmationRequired: false,
    ),
    iosPromptInfo: IosPromptInfo(
      accessTitle: '$title ($name)',
      saveTitle: 'Bật đăng nhập sinh trắc học cho $name',
    ),
  );

  /// Đọc khoá dữ liệu sau khi quét sinh trắc học.
  Future<BiometricResult<Uint8List>> unwrapWithBiometric(
    Account a, {
    String title = 'Đăng nhập Secret Note',
  }) async {
    final r = await service.load(
      name: a.bioKeyStorage,
      promptInfo: _prompt(title, a.name),
    );
    if (!r.isOk) return BiometricResult.fail(r.error, canceled: r.canceled);
    final raw = r.data;
    if (raw == null || raw.isEmpty) {
      return const BiometricResult.fail(
        'Chưa bật đăng nhập sinh trắc học cho tài khoản này. Hãy đăng nhập bằng mật khẩu.',
      );
    }
    try {
      return BiometricResult.ok(base64Decode(raw));
    } on FormatException {
      return const BiometricResult.fail('Khoá sinh trắc học bị hỏng.');
    }
  }

  Future<BiometricResult<void>> storeBiometricKey(Account a, Uint8List key) =>
      service.save(
        base64Encode(key),
        name: a.bioKeyStorage,
        promptInfo: _prompt('Bật đăng nhập sinh trắc học', a.name),
      );

  Future<void> removeBiometricKey(Account a) =>
      service.delete(name: a.bioKeyStorage);

  // ---------- Khoá cho đăng nhập khuôn mặt (Android) ----------
  // Khuôn mặt là sinh trắc học "yếu", không mở được Keystore, nên khoá dữ liệu
  // được cất trong storage chỉ mã hoá; app chỉ đưa ra sau khi local_auth báo
  // nhận diện đúng.
  Future<String?> storeFaceKey(Account a, Uint8List key) async {
    final r = await service.savePlain(a.faceKeyStorage, base64Encode(key));
    return r.error;
  }

  Future<Uint8List?> loadFaceKey(Account a) async {
    final r = await service.loadPlain(a.faceKeyStorage);
    if (!r.isOk || r.data == null || r.data!.isEmpty) return null;
    try {
      return base64Decode(r.data!);
    } on FormatException {
      return null;
    }
  }

  Future<void> removeFaceKey(Account a) =>
      service.deletePlain(a.faceKeyStorage);

  // ---------- Dữ liệu của tài khoản ----------
  Future<BiometricResult<VaultData>> loadData(Account a, Uint8List key) async {
    final r = await service.loadPlain(a.dataStorage);
    if (!r.isOk) return BiometricResult.fail(r.error);
    if (r.data == null || r.data!.isEmpty) {
      return const BiometricResult.ok(VaultData());
    }
    try {
      final json = await crypto.decryptString(r.data!, key);
      return BiometricResult.ok(
        VaultData.fromJson(jsonDecode(json) as Map<String, dynamic>),
      );
    } catch (_) {
      return const BiometricResult.fail(
        'Dữ liệu của tài khoản bị lỗi hoặc đã bị sửa, không giải mã được.',
      );
    }
  }

  Future<String?> saveData(Account a, Uint8List key, VaultData data) async {
    final cipher = await crypto.encryptString(jsonEncode(data.toJson()), key);
    final r = await service.savePlain(a.dataStorage, cipher);
    return r.error;
  }

  Future<void> deleteData(Account a) => service.deletePlain(a.dataStorage);
}
