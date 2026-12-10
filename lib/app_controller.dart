// Bộ điều khiển chung của app (SecurityManager trong đề xuất):
// tài khoản, phiên đăng nhập, tự động khoá, và mọi thao tác trên dữ liệu.
// Màn hình lấy nó qua AppScope.of(context) và tự vẽ lại khi dữ liệu đổi.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:biometric_storage/biometric_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'data/account_repository.dart';
import 'data/file_store.dart';
import 'models/account.dart';
import 'models/vault_data.dart';
import 'security/crypto_service.dart';
import 'services/biometric_service.dart';
import 'services/face_unlock_service.dart';

/// Kết quả đăng nhập bằng mật khẩu.
class LoginResult {
  const LoginResult.ok() : error = null, lockedFor = null;
  const LoginResult.fail(this.error, {this.lockedFor});

  final String? error;

  /// Còn bị khoá bao lâu (khi nhập sai quá nhiều lần).
  final Duration? lockedFor;

  bool get isOk => error == null;
}

/// Cách đăng nhập bằng sinh trắc học của một tài khoản (chọn 1 trong 2).
enum BiometricMethod { none, fingerprint, face }

class AppController extends ChangeNotifier with WidgetsBindingObserver {
  AppController({
    BiometricService? service,
    CryptoService? crypto,
    FileStore? files,
    FileGateway? gateway,
    FaceUnlockService? face,
  }) : service = service ?? BiometricService(),
       crypto = crypto ?? CryptoService(),
       files = files ?? DiskFileStore(),
       gateway = gateway ?? const FileGateway(),
       face = face ?? FaceUnlockService() {
    repo = AccountRepository(this.service, this.crypto);
  }

  final BiometricService service;
  final CryptoService crypto;
  final FileStore files;
  final FileGateway gateway;
  final FaceUnlockService face;
  late final AccountRepository repo;

  /// Máy cho ứng dụng dùng nhận diện khuôn mặt / sinh trắc học loại yếu
  /// (chỉ Android).
  bool faceAvailable = false;

  /// Số lần nhập sai mật khẩu liên tiếp thì bị khoá tạm.
  static const maxAttempts = 5;
  static const lockoutDuration = Duration(seconds: 30);

  /// Các mức tự khoá cho người dùng chọn.
  static const autoLockOptions = <int, String>{
    0: 'Ngay khi rời ứng dụng',
    30: 'Sau 30 giây',
    60: 'Sau 1 phút',
    300: 'Sau 5 phút',
    -1: 'Không tự khoá',
  };

  List<Account> accounts = [];
  String? lastAccountId;
  ThemeMode themeMode = ThemeMode.system;
  CanAuthenticateResponse support = CanAuthenticateResponse.statusUnknown;

  Account? _current;
  Uint8List? _key;
  VaultData _data = const VaultData();

  /// Gọi khi phiên bị khoá, để app quay về màn hình đăng nhập.
  VoidCallback? onLocked;

  Timer? _idleTimer;
  int _suspendLock = 0;
  bool _initialized = false;

  Account? get current => _current;
  VaultData get data => _data;
  bool get isUnlocked => _key != null && _current != null;
  bool get biometricAvailable => support == CanAuthenticateResponse.success;
  bool get initialized => _initialized;

  Account? get lastAccount {
    for (final a in accounts) {
      if (a.id == lastAccountId) return a;
    }
    return accounts.isEmpty ? null : accounts.first;
  }

  String newId() => uniqueId();

  // =========================================================================
  // Khởi động
  // =========================================================================
  Future<void> init() async {
    if (_initialized) return;
    accounts = await repo.loadAll();
    final settings = await repo.loadSettings();
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == settings['themeMode'],
      orElse: () => ThemeMode.system,
    );
    lastAccountId = settings['lastAccountId'] as String?;
    await refreshSupport();
    _initialized = true;
    notifyListeners();
  }

  Future<void> refreshSupport() async {
    support = await service.checkSupport();
    faceAvailable = await face.isAvailable();
    notifyListeners();
  }

  Future<void> _saveSettings() => repo.saveSettings({
    'themeMode': themeMode.name,
    'lastAccountId': lastAccountId,
  });

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _saveSettings();
  }

  // =========================================================================
  // Tài khoản và đăng nhập
  // =========================================================================
  Future<String?> _replaceAccount(Account a) async {
    final next = [
      for (final x in accounts)
        if (x.id == a.id) a else x,
    ];
    final err = await repo.saveAll(next);
    if (err != null) return err;
    accounts = next;
    if (_current?.id == a.id) _current = a;
    notifyListeners();
    return null;
  }

  static const minPasswordLength = 6;

  /// Kiểm tra tên đăng nhập; trả về câu lỗi hoặc null.
  String? validateUsername(String username, {String? exceptId}) {
    final u = username.trim();
    if (u.isEmpty) return 'Hãy nhập tên đăng nhập';
    if (!RegExp(r'^[a-zA-Z0-9_.]{3,30}$').hasMatch(u)) {
      return 'Tên đăng nhập 3–30 ký tự, chỉ gồm chữ không dấu, số, "_" và "."';
    }
    if (accounts.any(
      (a) => a.id != exceptId && a.username.toLowerCase() == u.toLowerCase(),
    )) {
      return 'Tên đăng nhập này đã có người dùng';
    }
    return null;
  }

  /// Kiểm tra mật khẩu mới; trả về câu lỗi hoặc null.
  static String? validatePassword(String password) {
    if (password.length < minPasswordLength) {
      return 'Mật khẩu phải có ít nhất $minPasswordLength ký tự';
    }
    if (password.trim().isEmpty) {
      return 'Mật khẩu không được chỉ có khoảng trắng';
    }
    return null;
  }

  /// Tìm tài khoản theo tên đăng nhập (không phân biệt hoa thường).
  Account? findAccount(String username) {
    final u = username.trim().toLowerCase();
    for (final a in accounts) {
      if (a.username.toLowerCase() == u) return a;
    }
    return null;
  }

  /// Đăng ký tài khoản mới rồi đăng nhập luôn. Trả về câu báo lỗi nếu có.
  Future<String?> createAccount(
    String name,
    String username,
    String password, {
    bool enableBiometric = false,
  }) async {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return 'Hãy nhập họ tên';
    final userErr = validateUsername(username);
    if (userErr != null) return userErr;
    final passErr = validatePassword(password);
    if (passErr != null) return passErr;
    final created = await repo.create(clean, username.trim(), password);
    var account = created.account;
    final err = await repo.saveAll([...accounts, account]);
    if (err != null) return err;
    accounts = [...accounts, account];

    final openErr = await _openSession(account, created.key);
    if (openErr != null) return openErr;

    if (enableBiometric && support == CanAuthenticateResponse.statusUnknown) {
      await refreshSupport();
    }
    if (enableBiometric && biometricAvailable) {
      // Lỗi bật sinh trắc học không chặn việc tạo tài khoản.
      await setBiometric(true);
    }
    return null;
  }

  Future<String?> _openSession(Account a, Uint8List key) async {
    final r = await repo.loadData(a, key);
    if (!r.isOk) return r.error;
    final logged = a.copyWith(
      lastLoginAt: DateTime.now(),
      failedAttempts: 0,
      clearLockedUntil: true,
    );
    _current = logged;
    _key = key;
    _data = r.data ?? const VaultData();
    lastAccountId = a.id;
    await _replaceAccount(logged);
    await _saveSettings();
    _restartIdleTimer();
    notifyListeners();
    return null;
  }

  Duration? lockRemaining(Account a) {
    final until = a.lockedUntil;
    if (until == null) return null;
    final left = until.difference(DateTime.now());
    return left.isNegative ? null : left;
  }

  Future<LoginResult> loginWithPassword(Account a, String password) async {
    a = accounts.firstWhere((x) => x.id == a.id, orElse: () => a);
    final locked = lockRemaining(a);
    if (locked != null) {
      return LoginResult.fail(
        'Nhập sai quá nhiều lần. Thử lại sau ${locked.inSeconds + 1} giây.',
        lockedFor: locked,
      );
    }
    final key = await repo.unwrapWithPassword(a, password);
    if (key == null) {
      final fails = a.failedAttempts + 1;
      final lock = fails % maxAttempts == 0;
      await _replaceAccount(
        a.copyWith(
          failedAttempts: fails,
          lockedUntil: lock ? DateTime.now().add(lockoutDuration) : null,
        ),
      );
      if (lock) {
        return const LoginResult.fail(
          'Sai mật khẩu $maxAttempts lần. Tạm khoá 30 giây.',
          lockedFor: lockoutDuration,
        );
      }
      final left = maxAttempts - fails % maxAttempts;
      return LoginResult.fail('Sai mật khẩu. Còn $left lần thử.');
    }
    final err = await _openSession(a, key);
    return err == null ? const LoginResult.ok() : LoginResult.fail(err);
  }

  /// Trả về câu báo lỗi, hoặc null nếu đăng nhập được.
  Future<String?> loginWithBiometric(Account a) async {
    final r = await repo.unwrapWithBiometric(a);
    if (!r.isOk) return r.error;
    return _openSession(a, r.data!);
  }

  /// Quên mật khẩu: dữ liệu mã hoá bằng mật khẩu nên chỉ đặt lại được nếu
  /// tài khoản đã bật sinh trắc học (khoá dữ liệu còn một bản trong
  /// Keystore / Keychain). Thành công thì đăng nhập luôn.
  Future<String?> resetPasswordWithBiometric(
    Account a,
    String newPassword,
  ) async {
    final passErr = validatePassword(newPassword);
    if (passErr != null) return passErr;
    a = accounts.firstWhere((x) => x.id == a.id, orElse: () => a);
    Uint8List key;
    if (a.biometricEnabled) {
      final r = await repo.unwrapWithBiometric(
        a,
        title: 'Xác thực để đặt lại mật khẩu',
      );
      if (!r.isOk) return r.error;
      key = r.data!;
    } else if (a.faceUnlockEnabled) {
      final faceKey = await _faceKey(
        a,
        'Xác thực khuôn mặt để đặt lại mật khẩu',
      );
      if (faceKey.error != null) return faceKey.error;
      key = faceKey.key!;
    } else {
      return 'Tài khoản chưa bật $_bioLabel nên không thể đặt lại mật khẩu.';
    }
    final updated = await repo.rewrap(a, key, newPassword);
    final err = await _replaceAccount(updated);
    if (err != null) return err;
    return _openSession(updated, key);
  }

  String get _bioLabel => 'đăng nhập sinh trắc học';

  // ---------- Khuôn mặt (Android, local_auth) ----------
  /// Quét khuôn mặt rồi lấy khoá dữ liệu đã cất cho đăng nhập khuôn mặt.
  Future<({Uint8List? key, String? error})> _faceKey(
    Account a,
    String reason,
  ) async {
    final err = await withoutAutoLock(() => face.authenticate(reason));
    if (err != null) return (key: null, error: err);
    final key = await repo.loadFaceKey(a);
    if (key == null) {
      return (
        key: null,
        error:
            'Chưa bật đăng nhập khuôn mặt cho tài khoản này. '
            'Hãy đăng nhập bằng mật khẩu.',
      );
    }
    return (key: key, error: null);
  }

  /// Trả về câu báo lỗi, hoặc null nếu đăng nhập được.
  Future<String?> loginWithFace(Account a) async {
    a = accounts.firstWhere((x) => x.id == a.id, orElse: () => a);
    final locked = lockRemaining(a);
    if (locked != null) {
      return 'Nhập sai quá nhiều lần. Thử lại sau ${locked.inSeconds + 1} giây.';
    }
    final r = await _faceKey(a, 'Đăng nhập Secret Note (${a.name})');
    if (r.error != null) return r.error;
    return _openSession(a, r.key!);
  }

  Future<String?> verifyFace() async {
    final a = _current;
    if (a == null) return 'Chưa đăng nhập';
    return withoutAutoLock(
      () => face.authenticate('Xác thực khuôn mặt để mở Kho riêng tư'),
    );
  }

  Future<String?> setFaceUnlock(bool enabled) async {
    final a = _current;
    final key = _key;
    if (a == null || key == null) return 'Chưa đăng nhập';
    if (enabled) {
      if (!faceAvailable) await refreshSupport();
      if (!faceAvailable) {
        return 'Máy chưa đăng ký khuôn mặt hoặc không cho ứng dụng dùng '
            'nhận diện khuôn mặt.';
      }
      // Quét thử một lần để xác nhận đúng chủ tài khoản đang bật.
      final err = await withoutAutoLock(
        () => face.authenticate('Xác thực để bật đăng nhập bằng khuôn mặt'),
      );
      if (err != null) return err;
      final saveErr = await repo.storeFaceKey(a, key);
      if (saveErr != null) return saveErr;
    } else {
      await repo.removeFaceKey(a);
    }
    return _replaceAccount(a.copyWith(faceUnlockEnabled: enabled));
  }

  /// Khoá phiên: xoá khoá và dữ liệu đã giải mã khỏi bộ nhớ.
  void lock() {
    if (!isUnlocked) return;
    _idleTimer?.cancel();
    _key = null;
    _data = const VaultData();
    _current = null;
    notifyListeners();
    onLocked?.call();
  }

  /// Xác nhận lại danh tính (mở Kho riêng tư, xoá tài khoản...).
  Future<bool> verifyPassword(String password) async {
    final a = _current;
    if (a == null) return false;
    return await repo.unwrapWithPassword(a, password) != null;
  }

  Future<String?> verifyBiometric() async {
    final a = _current;
    if (a == null) return 'Chưa đăng nhập';
    final r = await withoutAutoLock(
      () => repo.unwrapWithBiometric(a, title: 'Xác thực để mở Kho riêng tư'),
    );
    return r.error;
  }

  Future<String?> changePassword(String oldPassword, String newPassword) async {
    final a = _current;
    final key = _key;
    if (a == null || key == null) return 'Chưa đăng nhập';
    if (!await verifyPassword(oldPassword)) {
      return 'Mật khẩu hiện tại không đúng';
    }
    if (oldPassword == newPassword) return 'Mật khẩu mới phải khác mật khẩu cũ';
    final passErr = validatePassword(newPassword);
    if (passErr != null) return passErr;
    return _replaceAccount(await repo.rewrap(a, key, newPassword));
  }

  Future<String?> setBiometric(bool enabled) async {
    final a = _current;
    final key = _key;
    if (a == null || key == null) return 'Chưa đăng nhập';
    if (enabled) {
      if (!biometricAvailable) return service.describeSupport(support);
      final r = await withoutAutoLock(() => repo.storeBiometricKey(a, key));
      if (!r.isOk) return r.error;
    } else {
      await repo.removeBiometricKey(a);
    }
    return _replaceAccount(a.copyWith(biometricEnabled: enabled));
  }

  /// Cách sinh trắc học đang dùng của tài khoản hiện tại.
  BiometricMethod get biometricMethod {
    final a = _current;
    if (a == null) return BiometricMethod.none;
    if (a.biometricEnabled) return BiometricMethod.fingerprint;
    if (a.faceUnlockEnabled) return BiometricMethod.face;
    return BiometricMethod.none;
  }

  /// Chọn cách đăng nhập: bật cách mới trước (có quét xác nhận), thành công
  /// rồi mới tắt cách cũ, để lỡ huỷ giữa chừng vẫn giữ nguyên cách đang dùng.
  Future<String?> setBiometricMethod(BiometricMethod method) async {
    if (_current == null || _key == null) return 'Chưa đăng nhập';
    if (method == biometricMethod) return null;
    switch (method) {
      case BiometricMethod.fingerprint:
        final err = await setBiometric(true);
        if (err != null) return err;
        if (_current!.faceUnlockEnabled) return setFaceUnlock(false);
        return null;
      case BiometricMethod.face:
        final err = await setFaceUnlock(true);
        if (err != null) return err;
        if (_current!.biometricEnabled) return setBiometric(false);
        return null;
      case BiometricMethod.none:
        if (_current!.biometricEnabled) {
          final err = await setBiometric(false);
          if (err != null) return err;
        }
        if (_current!.faceUnlockEnabled) return setFaceUnlock(false);
        return null;
    }
  }

  Future<String?> setAutoLock(int seconds) async {
    final a = _current;
    if (a == null) return 'Chưa đăng nhập';
    final err = await _replaceAccount(a.copyWith(autoLockSeconds: seconds));
    _restartIdleTimer();
    return err;
  }

  Future<String?> renameAccount(String name) async {
    final a = _current;
    if (a == null) return 'Chưa đăng nhập';
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return 'Hãy nhập tên';
    return _replaceAccount(a.copyWith(name: clean));
  }

  /// Xoá tài khoản đang đăng nhập (phải nhập đúng mật khẩu).
  Future<String?> deleteAccount(String password) async {
    final a = _current;
    if (a == null) return 'Chưa đăng nhập';
    if (!await verifyPassword(password)) return 'Mật khẩu không đúng';
    for (final f in _data.files) {
      await files.delete(f.storedName);
    }
    await repo.deleteData(a);
    if (a.biometricEnabled) await repo.removeBiometricKey(a);
    await repo.removeFaceKey(a);
    final next = [
      for (final x in accounts)
        if (x.id != a.id) x,
    ];
    final err = await repo.saveAll(next);
    if (err != null) return err;
    accounts = next;
    if (lastAccountId == a.id) lastAccountId = null;
    await _saveSettings();
    lock();
    return null;
  }

  // =========================================================================
  // Lưu dữ liệu (luôn mã hoá trước khi ghi)
  // =========================================================================
  Future<String?> _persist(VaultData next) async {
    final a = _current;
    final key = _key;
    if (a == null || key == null) return 'Phiên đã bị khoá';
    final err = await repo.saveData(a, key, next);
    if (err != null) return err;
    _data = next;
    notifyListeners();
    return null;
  }

  // ---------- Ghi chú ----------
  Future<String?> saveNote(Note note) {
    final exists = _data.notes.any((n) => n.id == note.id);
    return _persist(
      _data.copyWith(
        notes: exists
            ? [
                for (final n in _data.notes)
                  if (n.id == note.id) note else n,
              ]
            : [note, ..._data.notes],
      ),
    );
  }

  Note? noteById(String id) {
    for (final n in _data.notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  Future<String?> _updateNote(String id, Note Function(Note) change) =>
      _persist(
        _data.copyWith(
          notes: [
            for (final n in _data.notes)
              if (n.id == id) change(n) else n,
          ],
        ),
      );

  Future<String?> togglePin(String id) =>
      _updateNote(id, (n) => n.copyWith(isPinned: !n.isPinned));

  Future<String?> moveToTrash(String id) => _updateNote(
    id,
    (n) => n.copyWith(deletedAt: DateTime.now(), isPinned: false),
  );

  Future<String?> restoreNote(String id) =>
      _updateNote(id, (n) => n.copyWith(restore: true));

  Future<String?> deleteForever(String id) => _persist(
    _data.copyWith(
      notes: [
        for (final n in _data.notes)
          if (n.id != id) n,
      ],
    ),
  );

  Future<String?> emptyTrash() => _persist(
    _data.copyWith(
      notes: [
        for (final n in _data.notes)
          if (!n.inTrash) n,
      ],
    ),
  );

  // ---------- Nhật ký ----------
  Future<String?> saveJournal(JournalEntry entry) {
    final exists = _data.journals.any((j) => j.id == entry.id);
    return _persist(
      _data.copyWith(
        journals: exists
            ? [
                for (final j in _data.journals)
                  if (j.id == entry.id) entry else j,
              ]
            : [entry, ..._data.journals],
      ),
    );
  }

  Future<String?> deleteJournal(String id) => _persist(
    _data.copyWith(
      journals: [
        for (final j in _data.journals)
          if (j.id != id) j,
      ],
    ),
  );

  // ---------- Kho riêng tư ----------
  Future<PickedFile?> pickFile({required bool imagesOnly}) =>
      withoutAutoLock(() => gateway.pick(imagesOnly: imagesOnly));

  Future<String?> addFile(PickedFile file, {required bool isImage}) async {
    final key = _key;
    if (key == null) return 'Phiên đã bị khoá';
    final id = newId();
    final stored = '${_current!.id}_$id.enc';
    await files.write(stored, await crypto.encrypt(file.bytes, key));
    final err = await _persist(
      _data.copyWith(
        files: [
          VaultFile(
            id: id,
            fileName: file.name,
            storedName: stored,
            isImage: isImage,
            size: file.bytes.length,
            createdAt: DateTime.now(),
          ),
          ..._data.files,
        ],
      ),
    );
    if (err != null) await files.delete(stored);
    return err;
  }

  /// Giải mã tệp trong kho (chỉ trong bộ nhớ, không ghi bản rõ ra máy).
  Future<Uint8List?> readFile(VaultFile f) async {
    final key = _key;
    if (key == null) return null;
    final bytes = await files.read(f.storedName);
    if (bytes == null) return null;
    try {
      return await crypto.decrypt(bytes, key);
    } on CryptoFailure {
      return null;
    }
  }

  Future<String?> deleteFile(VaultFile f) async {
    final err = await _persist(
      _data.copyWith(
        files: [
          for (final x in _data.files)
            if (x.id != f.id) x,
        ],
      ),
    );
    if (err == null) await files.delete(f.storedName);
    return err;
  }

  /// Xuất bản rõ của tệp ra nơi người dùng chọn.
  Future<String?> exportFile(VaultFile f) async {
    final bytes = await readFile(f);
    if (bytes == null) return 'Không đọc được tệp';
    final path = await withoutAutoLock(() => gateway.save(f.fileName, bytes));
    return path == null ? 'Đã huỷ xuất tệp' : null;
  }

  // =========================================================================
  // Sao lưu và khôi phục (ghi chú + nhật ký, không gồm tệp trong kho)
  // =========================================================================
  Future<String?> exportBackup() async {
    final a = _current;
    final key = _key;
    if (a == null || key == null) return 'Chưa đăng nhập';
    final payload = VaultData(notes: _data.notes, journals: _data.journals);
    final backup = jsonEncode({
      'app': 'secret_note',
      'version': 1,
      'name': a.name,
      'salt': a.salt,
      'iterations': a.iterations,
      'wrappedKey': a.wrappedKey,
      'data': await crypto.encryptString(jsonEncode(payload.toJson()), key),
    });
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final path = await withoutAutoLock(
      () => gateway.save(
        'secret_note_${a.shortName}_$day.snbackup',
        Uint8List.fromList(utf8.encode(backup)),
      ),
    );
    return path == null ? 'Đã huỷ sao lưu' : null;
  }

  /// Khôi phục từ tệp sao lưu, cần mật khẩu của tài khoản đã tạo tệp đó.
  /// Ghi chú / nhật ký trùng id sẽ được thay bằng bản trong tệp.
  Future<String?> restoreBackup(Uint8List fileBytes, String password) async {
    Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(fileBytes)) as Map<String, dynamic>;
      if (json['app'] != 'secret_note') throw const FormatException();
    } catch (_) {
      return 'Tệp không phải bản sao lưu của Secret Note';
    }
    try {
      final kek = await crypto.deriveKey(
        password,
        base64Decode(json['salt'] as String),
        iterations: json['iterations'] as int,
      );
      final backupKey = await crypto.decrypt(
        base64Decode(json['wrappedKey'] as String),
        kek,
      );
      final restored = VaultData.fromJson(
        jsonDecode(
          await crypto.decryptString(json['data'] as String, backupKey),
        ) as Map<String, dynamic>,
      );
      final noteIds = {for (final n in restored.notes) n.id};
      final journalIds = {for (final j in restored.journals) j.id};
      return await _persist(
        _data.copyWith(
          notes: [
            ...restored.notes,
            for (final n in _data.notes)
              if (!noteIds.contains(n.id)) n,
          ],
          journals: [
            ...restored.journals,
            for (final j in _data.journals)
              if (!journalIds.contains(j.id)) j,
          ],
        ),
      );
    } on CryptoFailure {
      return 'Sai mật khẩu của bản sao lưu hoặc tệp đã bị hỏng';
    } catch (_) {
      return 'Tệp sao lưu bị hỏng';
    }
  }

  // =========================================================================
  // Tự động khoá
  // =========================================================================
  /// Gọi mỗi khi người dùng chạm màn hình.
  void userActivity() {
    if (isUnlocked) _restartIdleTimer();
  }

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    final seconds = _current?.autoLockSeconds ?? -1;
    if (!isUnlocked || seconds <= 0) return;
    _idleTimer = Timer(Duration(seconds: seconds), () {
      if (_suspendLock == 0) lock();
    });
  }

  /// Tạm không tự khoá khi app mở màn hình hệ thống (chọn tệp, hộp thoại
  /// sinh trắc học...) vì lúc đó app tạm chuyển ra nền.
  Future<T> withoutAutoLock<T>(Future<T> Function() action) async {
    _suspendLock++;
    try {
      return await action();
    } finally {
      _suspendLock--;
      _pausedAt = null;
      _restartIdleTimer();
    }
  }

  DateTime? _pausedAt;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!isUnlocked || _suspendLock > 0) return;
    final seconds = _current!.autoLockSeconds;
    if (seconds < 0) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (seconds == 0) {
          lock();
        } else {
          _pausedAt ??= DateTime.now();
        }
      case AppLifecycleState.resumed:
        final at = _pausedAt;
        _pausedAt = null;
        if (at != null && DateTime.now().difference(at).inSeconds >= seconds) {
          lock();
        } else {
          _restartIdleTimer();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void stopTimers() => _idleTimer?.cancel();

  @override
  void dispose() {
    stopTimers();
    super.dispose();
  }
}

/// Đưa AppController xuống cây widget; widget nào gọi [of] sẽ tự vẽ lại khi
/// dữ liệu thay đổi.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Lấy controller mà không đăng ký vẽ lại (dùng trong hàm xử lý sự kiện).
  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
