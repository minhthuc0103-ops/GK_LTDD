// Kiểm thử phần lõi: mã hoá, tài khoản, đăng nhập, dữ liệu, tự khoá.
// Gồm các trường hợp đề xuất yêu cầu: sai mật khẩu, huỷ xác thực, thiết bị không
// hỗ trợ sinh trắc học, dữ liệu bị lỗi.

import 'dart:convert';
import 'dart:typed_data';

import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gk_ltdd/app_controller.dart';
import 'package:gk_ltdd/data/file_store.dart';
import 'package:gk_ltdd/models/vault_data.dart';
import 'package:gk_ltdd/security/crypto_service.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_biometric_service.dart';

const pinA = 'matkhau123';
const pinB = 'bimat456';

class Env {
  Env({CanAuthenticateResponse support = CanAuthenticateResponse.success})
    : service = FakeBiometricService(support: support) {
    c = AppController(
      service: service,
      crypto: CryptoService(pinIterations: 1000),
      files: files,
      gateway: gateway,
      face: face,
    );
  }

  final FakeBiometricService service;
  final files = MemoryFileStore();
  final gateway = FakeFileGateway();
  final face = FakeFaceUnlockService();
  late final AppController c;
}

Note note(AppController c, String title, {String content = ''}) {
  final now = DateTime.now();
  return Note(
    id: c.newId(),
    title: title,
    content: content,
    categoryId: 'study',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('CryptoService (AES-256-GCM)', () {
    final crypto = CryptoService(pinIterations: 1000);

    test('mã hoá rồi giải mã ra đúng dữ liệu', () async {
      final key = crypto.newDataKey();
      final cipher = await crypto.encryptString('xin chào', key);
      expect(await crypto.decryptString(cipher, key), 'xin chào');
    });

    test('mỗi lần mã hoá dùng nonce mới nên bản mã khác nhau', () async {
      final key = crypto.newDataKey();
      final a = await crypto.encryptString('giống nhau', key);
      final b = await crypto.encryptString('giống nhau', key);
      expect(a, isNot(b));
    });

    test('sai khoá hoặc dữ liệu bị sửa thì báo lỗi', () async {
      final key = crypto.newDataKey();
      final data = await crypto.encrypt(utf8.encode('bí mật'), key);
      expect(
        () => crypto.decrypt(data, crypto.newDataKey()),
        throwsA(isA<CryptoFailure>()),
      );
      final tampered = Uint8List.fromList(data)..[20] ^= 1;
      expect(
        () => crypto.decrypt(tampered, key),
        throwsA(isA<CryptoFailure>()),
      );
    });

    test('khoá từ mật khẩu phụ thuộc salt', () async {
      final k1 = await crypto.deriveKey(pinA, crypto.randomBytes(16));
      final k2 = await crypto.deriveKey(pinA, crypto.randomBytes(16));
      expect(k1, hasLength(32));
      expect(k1, isNot(k2));
    });
  });

  group('Tài khoản và đăng nhập', () {
    test('không lưu mật khẩu, ghi chú được mã hoá khi lưu', () async {
      final e = Env();
      expect(await e.c.createAccount('Tô Minh Thức', 'thuc', pinA), isNull);
      await e.c.saveNote(note(e.c, 'Mật khẩu wifi', content: 'abc123xyz'));

      final a = e.c.current!;
      expect(e.service.store['accounts'], isNot(contains(pinA)));
      expect(e.service.store[a.dataStorage], isNotNull);
      expect(e.service.store[a.dataStorage], isNot(contains('abc123xyz')));
      expect(e.service.store[a.dataStorage], isNot(contains('Mật khẩu')));
    });

    test(
      'sai mật khẩu thì từ chối, đúng mật khẩu thì mở được dữ liệu',
      () async {
        final e = Env();
        await e.c.createAccount('Thức', 'thuc', pinA);
        await e.c.saveNote(note(e.c, 'Ghi chú 1'));
        final a = e.c.current!;
        e.c.lock();
        expect(e.c.isUnlocked, isFalse);
        expect(e.c.data.notes, isEmpty);

        final wrong = await e.c.loginWithPassword(a, '000111');
        expect(wrong.isOk, isFalse);
        expect(wrong.error, contains('Sai mật khẩu'));
        expect(e.c.isUnlocked, isFalse);

        expect((await e.c.loginWithPassword(a, pinA)).isOk, isTrue);
        expect(e.c.data.activeNotes.single.title, 'Ghi chú 1');
      },
    );

    test('mỗi tài khoản chỉ thấy dữ liệu của mình', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      final thuc = e.c.current!;
      await e.c.saveNote(note(e.c, 'Của Thức'));
      await e.c.saveJournal(
        JournalEntry(
          id: e.c.newId(),
          date: DateTime(2026, 12, 9),
          content: 'Nhật ký của Thức',
          mood: 4,
          createdAt: DateTime.now(),
        ),
      );
      e.c.lock();

      expect(await e.c.createAccount('Phong', 'phong', pinB), isNull);
      expect(e.c.current!.name, 'Phong');
      expect(e.c.data.notes, isEmpty);
      expect(e.c.data.journals, isEmpty);
      final phong = e.c.current!;
      e.c.lock();

      // Mật khẩu của Phong không mở được tài khoản của Thức.
      expect((await e.c.loginWithPassword(thuc, pinB)).isOk, isFalse);
      expect((await e.c.loginWithPassword(thuc, pinA)).isOk, isTrue);
      expect(e.c.data.activeNotes.single.title, 'Của Thức');
      expect(e.c.data.journals.single.content, 'Nhật ký của Thức');
      expect(thuc.dataStorage, isNot(phong.dataStorage));
    });

    test('không cho trùng tên đăng nhập', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      e.c.lock();
      expect(
        await e.c.createAccount('Thức 2', 'THUC', pinB),
        'Tên đăng nhập này đã có người dùng',
      );
    });

    test('đăng ký kiểm tra tên đăng nhập và mật khẩu', () async {
      final e = Env();
      expect(await e.c.createAccount('Thức', 'ab', pinA), contains('3–30'));
      expect(
        await e.c.createAccount('Thức', 'thức', pinA),
        contains('chữ không dấu'),
      );
      expect(
        await e.c.createAccount('Thức', 'thuc', '12345'),
        contains('ít nhất 6'),
      );
      expect(await e.c.createAccount('', 'thuc', pinA), 'Hãy nhập họ tên');
      expect(e.c.accounts, isEmpty);
      expect(await e.c.createAccount('Thức', 'thuc', pinA), isNull);
      expect(e.c.findAccount(' THUC ')?.name, 'Thức');
    });

    test(
      'quên mật khẩu: đặt lại bằng sinh trắc học, dữ liệu còn nguyên',
      () async {
        final e = Env();
        await e.c.createAccount('Thức', 'thuc', pinA, enableBiometric: true);
        await e.c.saveNote(note(e.c, 'Bí mật'));
        final a = e.c.current!;
        e.c.lock();

        e.service.cancelNext = true;
        expect(await e.c.resetPasswordWithBiometric(a, pinB), isNotNull);
        expect((await e.c.loginWithPassword(a, pinA)).isOk, isTrue);
        e.c.lock();

        expect(await e.c.resetPasswordWithBiometric(a, pinB), isNull);
        expect(e.c.data.activeNotes.single.title, 'Bí mật');
        e.c.lock();
        expect((await e.c.loginWithPassword(a, pinA)).isOk, isFalse);
        expect((await e.c.loginWithPassword(a, pinB)).isOk, isTrue);
      },
    );

    test(
      'quên mật khẩu khi chưa bật sinh trắc học thì không đặt lại được',
      () async {
        final e = Env();
        await e.c.createAccount('Thức', 'thuc', pinA);
        final a = e.c.current!;
        e.c.lock();
        expect(
          await e.c.resetPasswordWithBiometric(a, pinB),
          contains('không thể đặt lại'),
        );
      },
    );

    test('chọn 1 trong 2: vân tay ↔ Face ID, huỷ thì giữ cách cũ', () async {
      final e = Env();
      await e.c.refreshSupport();
      await e.c.createAccount('Thức', 'thuc', pinA);
      expect(e.c.biometricMethod, BiometricMethod.none);

      expect(await e.c.setBiometricMethod(BiometricMethod.fingerprint), isNull);
      expect(e.c.biometricMethod, BiometricMethod.fingerprint);

      // Huỷ quét khuôn mặt: vẫn giữ vân tay.
      e.face.failNext = 'Bạn đã huỷ xác thực.';
      expect(await e.c.setBiometricMethod(BiometricMethod.face), isNotNull);
      expect(e.c.biometricMethod, BiometricMethod.fingerprint);

      expect(await e.c.setBiometricMethod(BiometricMethod.face), isNull);
      expect(e.c.current!.faceUnlockEnabled, isTrue);
      expect(e.c.current!.biometricEnabled, isFalse);

      expect(await e.c.setBiometricMethod(BiometricMethod.fingerprint), isNull);
      expect(e.c.current!.biometricEnabled, isTrue);
      expect(e.c.current!.faceUnlockEnabled, isFalse);

      expect(await e.c.setBiometricMethod(BiometricMethod.none), isNull);
      expect(e.c.biometricMethod, BiometricMethod.none);
    });

    test('khuôn mặt: máy không có vân tay vẫn bật và đăng nhập được', () async {
      final e = Env(support: CanAuthenticateResponse.errorNoBiometricEnrolled);
      await e.c.refreshSupport();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.saveNote(note(e.c, 'Bí mật'));
      expect(e.c.biometricAvailable, isFalse);
      expect(e.c.faceAvailable, isTrue);

      e.face.failNext = 'Bạn đã huỷ xác thực.';
      expect(await e.c.setFaceUnlock(true), 'Bạn đã huỷ xác thực.');
      expect(e.c.current!.faceUnlockEnabled, isFalse);

      expect(await e.c.setFaceUnlock(true), isNull);
      final a = e.c.current!;
      expect(a.faceUnlockEnabled, isTrue);
      expect(e.service.store[a.faceKeyStorage], isNotNull);
      e.c.lock();

      e.face.failNext = 'Không nhận diện được. Hãy thử lại.';
      expect(await e.c.loginWithFace(a), contains('Không nhận diện'));
      expect(e.c.isUnlocked, isFalse);

      expect(await e.c.loginWithFace(a), isNull);
      expect(e.c.data.activeNotes.single.title, 'Bí mật');
    });

    test('khuôn mặt: tắt thì xoá khoá, không đăng nhập được nữa', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.setFaceUnlock(true);
      final a = e.c.current!;
      expect(await e.c.setFaceUnlock(false), isNull);
      expect(e.service.store.containsKey(a.faceKeyStorage), isFalse);
      e.c.lock();
      expect(await e.c.loginWithFace(a), contains('Chưa bật'));
    });

    test('khuôn mặt: máy không cho dùng thì không bật được', () async {
      final e = Env();
      e.face.available = false;
      await e.c.refreshSupport();
      await e.c.createAccount('Thức', 'thuc', pinA);
      expect(await e.c.setFaceUnlock(true), contains('khuôn mặt'));
      expect(e.c.current!.faceUnlockEnabled, isFalse);
    });

    test('quên mật khẩu: đặt lại bằng khuôn mặt', () async {
      final e = Env(support: CanAuthenticateResponse.errorNoBiometricEnrolled);
      await e.c.refreshSupport();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.setFaceUnlock(true);
      final a = e.c.current!;
      e.c.lock();
      expect(await e.c.resetPasswordWithBiometric(a, pinB), isNull);
      e.c.lock();
      expect((await e.c.loginWithPassword(a, pinB)).isOk, isTrue);
    });

    test('xoá tài khoản xoá luôn khoá khuôn mặt', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.setFaceUnlock(true);
      final a = e.c.current!;
      expect(await e.c.deleteAccount(pinA), isNull);
      expect(e.service.store.containsKey(a.faceKeyStorage), isFalse);
    });

    test(
      'sai mật khẩu 5 lần thì khoá tạm, nhập đúng cũng không vào được',
      () async {
        final e = Env();
        await e.c.createAccount('Thức', 'thuc', pinA);
        final a = e.c.current!;
        e.c.lock();
        LoginResult r = const LoginResult.ok();
        for (var i = 0; i < AppController.maxAttempts; i++) {
          r = await e.c.loginWithPassword(a, '999888');
        }
        expect(r.lockedFor, isNotNull);
        final whileLocked = await e.c.loginWithPassword(a, pinA);
        expect(whileLocked.isOk, isFalse);
        expect(whileLocked.error, contains('Thử lại sau'));
      },
    );

    test('đăng nhập sinh trắc học; huỷ quét thì vẫn khoá', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA, enableBiometric: true);
      final a = e.c.current!;
      expect(a.biometricEnabled, isTrue);
      expect(e.service.store[a.bioKeyStorage], isNotNull);
      e.c.lock();

      e.service.cancelNext = true;
      expect(await e.c.loginWithBiometric(a), 'Bạn đã huỷ xác thực.');
      expect(e.c.isUnlocked, isFalse);

      expect(await e.c.loginWithBiometric(a), isNull);
      expect(e.c.isUnlocked, isTrue);
    });

    test('thiết bị không hỗ trợ sinh trắc học thì không bật được', () async {
      final e = Env(support: CanAuthenticateResponse.errorNoHardware);
      await e.c.refreshSupport();
      await e.c.createAccount('Thức', 'thuc', pinA, enableBiometric: true);
      expect(e.c.current!.biometricEnabled, isFalse);
      final err = await e.c.setBiometric(true);
      expect(err, contains('không có cảm biến'));
    });

    test('đổi mật khẩu: mật khẩu cũ hết dùng được, dữ liệu vẫn còn', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.saveNote(note(e.c, 'Còn nguyên'));
      expect(
        await e.c.changePassword('111222', pinB),
        'Mật khẩu hiện tại không đúng',
      );
      expect(await e.c.changePassword(pinA, pinB), isNull);
      final a = e.c.current!;
      e.c.lock();
      expect((await e.c.loginWithPassword(a, pinA)).isOk, isFalse);
      expect((await e.c.loginWithPassword(a, pinB)).isOk, isTrue);
      expect(e.c.data.activeNotes.single.title, 'Còn nguyên');
    });

    test('dữ liệu bị lỗi thì báo lỗi, không mở phiên', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.saveNote(note(e.c, 'x'));
      final a = e.c.current!;
      e.c.lock();
      e.service.store[a.dataStorage] = base64Encode(List.filled(60, 7));
      final r = await e.c.loginWithPassword(a, pinA);
      expect(r.isOk, isFalse);
      expect(r.error, contains('bị lỗi'));
      expect(e.c.isUnlocked, isFalse);
    });

    test('xoá tài khoản xoá luôn dữ liệu', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA, enableBiometric: true);
      final a = e.c.current!;
      await e.c.saveNote(note(e.c, 'x'));
      expect(await e.c.deleteAccount('000000'), 'Mật khẩu không đúng');
      expect(await e.c.deleteAccount(pinA), isNull);
      expect(e.c.accounts, isEmpty);
      expect(e.c.isUnlocked, isFalse);
      expect(e.service.store.containsKey(a.dataStorage), isFalse);
      expect(e.service.store.containsKey(a.bioKeyStorage), isFalse);
    });
  });

  group('Ghi chú, thùng rác, nhật ký, kho', () {
    test('thùng rác: xoá, khôi phục, xoá vĩnh viễn, dọn sạch', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      final n1 = note(e.c, 'Một');
      await e.c.saveNote(n1);
      final n2 = note(e.c, 'Hai');
      await e.c.saveNote(n2);
      await e.c.togglePin(n1.id);
      expect(e.c.data.pinned.single.id, n1.id);

      await e.c.moveToTrash(n1.id);
      expect(e.c.data.trash.single.id, n1.id);
      expect(e.c.data.activeNotes.map((n) => n.id), [n2.id]);
      expect(e.c.data.pinned, isEmpty, reason: 'vào thùng rác thì bỏ ghim');

      await e.c.restoreNote(n1.id);
      expect(e.c.data.trash, isEmpty);
      expect(e.c.data.activeNotes, hasLength(2));

      await e.c.moveToTrash(n1.id);
      await e.c.deleteForever(n1.id);
      expect(e.c.noteById(n1.id), isNull);

      await e.c.moveToTrash(n2.id);
      await e.c.emptyTrash();
      expect(e.c.data.notes, isEmpty);
    });

    test('kho: tệp được mã hoá trên máy, đọc lại đúng nội dung', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      final bytes = Uint8List.fromList(utf8.encode('nội dung tài liệu mật'));
      expect(
        await e.c.addFile(PickedFile('mat.txt', bytes), isImage: false),
        isNull,
      );
      final f = e.c.data.files.single;
      final onDisk = e.files.files[f.storedName]!;
      expect(
        utf8.decode(onDisk, allowMalformed: true),
        isNot(contains('tài liệu mật')),
      );
      expect(await e.c.readFile(f), bytes);

      expect(await e.c.exportFile(f), isNull);
      expect(e.gateway.saved['mat.txt'], bytes);

      await e.c.deleteFile(f);
      expect(e.c.data.files, isEmpty);
      expect(e.files.files, isEmpty);
    });

    test(
      'sao lưu rồi khôi phục sang tài khoản khác bằng mật khẩu gốc',
      () async {
        final e = Env();
        await e.c.createAccount('Thức', 'thuc', pinA);
        await e.c.saveNote(note(e.c, 'Sao lưu tôi'));
        expect(await e.c.exportBackup(), isNull);
        final backup = e.gateway.saved.values.single;
        expect(utf8.decode(backup), isNot(contains('Sao lưu tôi')));
        e.c.lock();

        await e.c.createAccount('Trọng', 'trong', pinB);
        expect(await e.c.restoreBackup(backup, pinB), contains('Sai mật khẩu'));
        expect(await e.c.restoreBackup(backup, pinA), isNull);
        expect(e.c.data.activeNotes.single.title, 'Sao lưu tôi');
        expect(
          await e.c.restoreBackup(Uint8List.fromList([1, 2, 3]), pinA),
          contains('không phải bản sao lưu'),
        );
      },
    );
  });

  group('Tự động khoá', () {
    test('khoá ngay khi rời app nếu chọn "Ngay khi rời ứng dụng"', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.setAutoLock(0);
      var lockedCalls = 0;
      e.c.onLocked = () => lockedCalls++;

      e.c.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(e.c.isUnlocked, isFalse);
      expect(lockedCalls, 1);
    });

    test('không khoá khi đang mở trình chọn tệp', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.setAutoLock(0);
      await e.c.withoutAutoLock(() async {
        e.c.didChangeAppLifecycleState(AppLifecycleState.paused);
        e.c.didChangeAppLifecycleState(AppLifecycleState.resumed);
      });
      expect(e.c.isUnlocked, isTrue);
      e.c.stopTimers();
    });

    test('"Không tự khoá" thì rời app vẫn mở', () async {
      final e = Env();
      await e.c.createAccount('Thức', 'thuc', pinA);
      await e.c.setAutoLock(-1);
      e.c.didChangeAppLifecycleState(AppLifecycleState.paused);
      e.c.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(e.c.isUnlocked, isTrue);
    });
  });
}
