// Mã hoá dữ liệu bằng AES-256-GCM (mục 8 của đề xuất).
//
// - Mỗi lần mã hoá dùng một nonce/IV ngẫu nhiên mới, không bao giờ dùng lại.
// - GCM có MAC: sai khoá hoặc dữ liệu bị sửa thì giải mã báo lỗi ngay.
// - Khoá từ mật khẩu được suy ra bằng PBKDF2-HMAC-SHA256 có salt riêng, nên
//   không lưu mật khẩu hay khoá dưới dạng văn bản thuần.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Giải mã thất bại: sai khoá (sai mật khẩu) hoặc dữ liệu bị hỏng / bị sửa.
class CryptoFailure implements Exception {
  const CryptoFailure();

  @override
  String toString() => 'CryptoFailure';
}

class CryptoService {
  /// [pinIterations]: số vòng PBKDF2. Test dùng số nhỏ cho nhanh.
  CryptoService({this.pinIterations = 30000});

  final int pinIterations;
  final AesGcm _aes = AesGcm.with256bits();
  final Random _rng = Random.secure();

  Uint8List randomBytes(int length) =>
      Uint8List.fromList(List.generate(length, (_) => _rng.nextInt(256)));

  /// Khoá dữ liệu (DEK) 256 bit ngẫu nhiên cho mỗi tài khoản.
  Uint8List newDataKey() => randomBytes(32);

  /// Suy ra khoá 256 bit từ mật khẩu + salt.
  Future<Uint8List> deriveKey(
    String password,
    List<int> salt, {
    int? iterations,
  }) async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations ?? pinIterations,
      bits: 256,
    );
    final key = await kdf.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return Uint8List.fromList(await key.extractBytes());
  }

  /// Kết quả: nonce (12 byte) | bản mã | MAC (16 byte).
  Future<Uint8List> encrypt(List<int> clear, List<int> key) async {
    final box = await _aes.encrypt(
      clear,
      secretKey: SecretKey(key),
      nonce: _aes.newNonce(),
    );
    return box.concatenation();
  }

  /// Ném [CryptoFailure] nếu sai khoá hoặc dữ liệu bị hỏng.
  Future<Uint8List> decrypt(List<int> data, List<int> key) async {
    try {
      final box = SecretBox.fromConcatenation(
        data,
        nonceLength: _aes.nonceLength,
        macLength: _aes.macAlgorithm.macLength,
      );
      return Uint8List.fromList(
        await _aes.decrypt(box, secretKey: SecretKey(key)),
      );
    } catch (_) {
      throw const CryptoFailure();
    }
  }

  Future<String> encryptString(String clear, List<int> key) async =>
      base64Encode(await encrypt(utf8.encode(clear), key));

  Future<String> decryptString(String data, List<int> key) async {
    try {
      return utf8.decode(await decrypt(base64Decode(data), key));
    } on FormatException {
      throw const CryptoFailure();
    }
  }
}

int _idCounter = 0;

/// Id duy nhất: thời gian + bộ đếm + phần ngẫu nhiên (tránh trùng khi tạo
/// nhiều mục trong cùng một micro giây).
String uniqueId() {
  _idCounter = (_idCounter + 1) % 100000;
  final rand = Random.secure().nextInt(1 << 32).toRadixString(36);
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_idCounter.toRadixString(36)}$rand';
}
