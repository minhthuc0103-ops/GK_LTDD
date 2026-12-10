// Tài khoản người dùng. Mỗi tài khoản có kho dữ liệu riêng, mã hoá bằng khoá
// dữ liệu (DEK) riêng. DEK không bao giờ được lưu dạng thuần:
//  - [wrappedKey]: DEK mã hoá bằng khoá suy ra từ mật khẩu (PBKDF2 + [salt]).
//  - storage "bio_<id>" của biometric_storage: DEK được Keystore / Keychain
//    bảo vệ, chỉ đọc được sau khi quét sinh trắc học.

import 'dart:convert';

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.username,
    required this.salt,
    required this.wrappedKey,
    required this.iterations,
    required this.createdAt,
    this.biometricEnabled = false,
    this.faceUnlockEnabled = false,
    this.autoLockSeconds = 60,
    this.lastLoginAt,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  final String id;
  final String name;

  /// Tên đăng nhập (duy nhất, không phân biệt hoa thường).
  final String username;

  /// Salt của PBKDF2 (base64).
  final String salt;

  /// DEK đã mã hoá bằng khoá từ mật khẩu (base64).
  final String wrappedKey;
  final int iterations;
  final DateTime createdAt;
  final bool biometricEnabled;

  /// Đăng nhập bằng khuôn mặt (Android, local_auth, bảo mật thấp hơn).
  final bool faceUnlockEnabled;

  /// -1: không tự khoá; 0: khoá ngay khi rời app; > 0: số giây.
  final int autoLockSeconds;
  final DateTime? lastLoginAt;
  final int failedAttempts;
  final DateTime? lockedUntil;

  String get bioKeyStorage => 'bio_$id';
  String get dataStorage => 'data_$id';

  /// Khoá dữ liệu dùng cho đăng nhập khuôn mặt (storage chỉ mã hoá).
  String get faceKeyStorage => 'face_$id';

  String get shortName => name.trim().split(RegExp(r'\s+')).last;
  String get initial => shortName.isEmpty ? '?' : shortName[0].toUpperCase();

  Account copyWith({
    String? name,
    String? salt,
    String? wrappedKey,
    int? iterations,
    bool? biometricEnabled,
    bool? faceUnlockEnabled,
    int? autoLockSeconds,
    DateTime? lastLoginAt,
    int? failedAttempts,
    DateTime? lockedUntil,
    bool clearLockedUntil = false,
  }) => Account(
    id: id,
    name: name ?? this.name,
    username: username,
    salt: salt ?? this.salt,
    wrappedKey: wrappedKey ?? this.wrappedKey,
    iterations: iterations ?? this.iterations,
    createdAt: createdAt,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    faceUnlockEnabled: faceUnlockEnabled ?? this.faceUnlockEnabled,
    autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
    lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    failedAttempts: failedAttempts ?? this.failedAttempts,
    lockedUntil: clearLockedUntil ? null : (lockedUntil ?? this.lockedUntil),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'salt': salt,
    'wrappedKey': wrappedKey,
    'iterations': iterations,
    'createdAt': createdAt.toIso8601String(),
    'biometricEnabled': biometricEnabled,
    'faceUnlockEnabled': faceUnlockEnabled,
    'autoLockSeconds': autoLockSeconds,
    'lastLoginAt': lastLoginAt?.toIso8601String(),
    'failedAttempts': failedAttempts,
    'lockedUntil': lockedUntil?.toIso8601String(),
  };

  factory Account.fromJson(Map<String, dynamic> j) => Account(
    id: j['id'] as String,
    name: j['name'] as String,
    username: j['username'] as String? ?? (j['name'] as String),
    salt: j['salt'] as String,
    wrappedKey: j['wrappedKey'] as String,
    iterations: j['iterations'] as int,
    createdAt: DateTime.parse(j['createdAt'] as String),
    biometricEnabled: j['biometricEnabled'] as bool? ?? false,
    faceUnlockEnabled: j['faceUnlockEnabled'] as bool? ?? false,
    autoLockSeconds: j['autoLockSeconds'] as int? ?? 60,
    lastLoginAt: DateTime.tryParse(j['lastLoginAt'] as String? ?? ''),
    failedAttempts: j['failedAttempts'] as int? ?? 0,
    lockedUntil: DateTime.tryParse(j['lockedUntil'] as String? ?? ''),
  );

  static String encodeList(List<Account> list) =>
      jsonEncode([for (final a in list) a.toJson()]);

  static List<Account> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List<dynamic>)
          Account.fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      return [];
    }
  }
}
