// Kiểm thử giao diện: luồng Splash → đăng ký → Dashboard, đăng nhập bằng
// mật khẩu / sinh trắc học, đổi tài khoản, tạo ghi chú, tìm kiếm, nhật ký,
// kho, khoá ứng dụng.

import 'package:flutter_test/flutter_test.dart';
import 'package:gk_ltdd/app_controller.dart';
import 'package:gk_ltdd/main.dart';
import 'package:gk_ltdd/security/crypto_service.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_biometric_service.dart';

const pinA = 'matkhau123';

/// Có hiệu ứng lặp vô hạn nên không dùng pumpAndSettle.
Future<void> settle(WidgetTester tester, [int steps = 30]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

AppController newController() => AppController(
  service: FakeBiometricService(),
  crypto: CryptoService(pinIterations: 1000),
  files: MemoryFileStore(),
  gateway: FakeFileGateway(),
  face: FakeFaceUnlockService(),
);

Future<void> pumpApp(WidgetTester tester, AppController c) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(SecretNoteApp(controller: c));
  await settle(tester, 25); // qua Splash
}

/// Nhập mật khẩu rồi bấm "Đăng nhập".
Future<void> typePin(WidgetTester tester, String password) async {
  await tester.enterText(find.byKey(const Key('login_password')), password);
  await tester.tap(find.byKey(const Key('login_button')));
  await settle(tester, 10);
}

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await settle(tester, 5);
}

/// Tạo sẵn tài khoản rồi khoá lại, để app mở ra ở màn hình đăng nhập.
Future<AppController> withAccount(String name, [String? username]) async {
  final c = newController();
  final user = username ?? 'user${name.length}';
  expect(
    await c.createAccount(name, user, pinA, enableBiometric: true),
    isNull,
  );
  c.stopTimers();
  c.lock();
  return c;
}

void main() {
  testWidgets('Lần đầu: Splash → đăng ký → Dashboard', (tester) async {
    final c = newController();
    await pumpApp(tester, c);

    expect(find.text('Chào mừng đến Secret Note'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('reg_name')), 'Tô Minh Thức');
    await tester.enterText(find.byKey(const Key('reg_username')), 'minhthuc');
    await tester.enterText(find.byKey(const Key('reg_password')), '123');
    await tester.enterText(find.byKey(const Key('reg_confirm')), '123');
    await tester.tap(find.byKey(const Key('reg_submit')));
    await settle(tester, 5);
    expect(find.text('Mật khẩu phải có ít nhất 6 ký tự'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reg_password')), pinA);
    await tester.enterText(find.byKey(const Key('reg_confirm')), 'khac1234');
    await tester.tap(find.byKey(const Key('reg_submit')));
    await settle(tester, 5);
    expect(find.text('Hai mật khẩu không khớp'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reg_confirm')), pinA);
    await tester.tap(find.byKey(const Key('reg_submit')));
    await settle(tester, 20);

    expect(find.text('Tô Minh Thức'), findsOneWidget);
    expect(find.text('Ghi chú mới'), findsOneWidget);
    expect(c.isUnlocked, isTrue);
    expect(c.current!.username, 'minhthuc');
    expect(find.byKey(const Key('reg_biometric')), findsNothing);
    expect(c.current!.biometricEnabled, isFalse);
  });

  testWidgets('Đăng nhập: hiện sẵn tên, sai mật khẩu báo lỗi, đúng thì vào', (
    tester,
  ) async {
    final c = await withAccount('Phạm Thái Phong');
    await pumpApp(tester, c);

    expect(find.text('Xin chào,'), findsOneWidget);
    expect(find.text('PHẠM THÁI PHONG'), findsOneWidget);
    expect(find.byKey(const Key('login_username')), findsNothing);
    expect(find.text('Quên mật khẩu?'), findsOneWidget);

    await typePin(tester, 'sai-mat-khau');
    expect(find.text('Sai mật khẩu. Còn 4 lần thử.'), findsOneWidget);

    await typePin(tester, pinA);
    await settle(tester, 10);
    expect(find.text('Phạm Thái Phong'), findsOneWidget);
    expect(c.isUnlocked, isTrue);
  });

  testWidgets('Đăng nhập bằng sinh trắc học', (tester) async {
    final c = await withAccount('Phan Thanh Trọng');
    await pumpApp(tester, c);

    await tester.tap(find.byKey(const Key('login_biometric')));
    await settle(tester, 15);
    expect(find.text('Phan Thanh Trọng'), findsOneWidget);
    expect(c.isUnlocked, isTrue);
  });

  testWidgets('Đổi tài khoản: đăng nhập bằng tên đăng nhập của người khác', (
    tester,
  ) async {
    final c = await withAccount('Thức', 'thuc');
    expect(await c.createAccount('Trọng', 'trong', 'trong1234'), isNull);
    c.stopTimers();
    c.lock();
    await pumpApp(tester, c);

    expect(find.text('TRỌNG'), findsOneWidget); // tài khoản dùng gần nhất
    await tester.tap(find.byKey(const Key('switch_account')));
    await settle(tester, 5);

    await tester.enterText(find.byKey(const Key('login_username')), 'thuc');
    await typePin(tester, 'trong1234');
    expect(find.text('Sai mật khẩu. Còn 4 lần thử.'), findsOneWidget);

    await typePin(tester, pinA);
    await settle(tester, 10);
    expect(c.current!.username, 'thuc');
  });

  testWidgets('Tạo ghi chú, tìm kiếm, khoá ứng dụng', (tester) async {
    final c = await withAccount('Thức');
    await pumpApp(tester, c);
    await typePin(tester, pinA);
    await settle(tester, 10);

    await tester.tap(find.text('Ghi chú mới'));
    await settle(tester, 10);
    await tester.tap(find.byTooltip('Lưu'));
    await settle(tester, 5);
    expect(
      find.text('Ghi chú đang trống, hãy nhập tiêu đề hoặc nội dung'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('note_title')), 'Đề cương');
    await tester.enterText(
      find.byKey(const Key('note_content')),
      'Ôn chương biometric',
    );
    await tester.tap(find.text('Học tập'));
    await tester.tap(find.byTooltip('Ghim'));
    await tester.tap(find.byTooltip('Lưu'));
    await settle(tester, 15);

    expect(find.text('Đã ghim'), findsWidgets);
    expect(find.text('Đề cương'), findsOneWidget);
    expect(c.data.activeNotes.single.categoryId, 'study');

    await tester.enterText(find.byKey(const Key('search_field')), 'biometric');
    await settle(tester, 3);
    expect(find.text('Kết quả tìm kiếm (1)'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('search_field')), 'không có');
    await settle(tester, 3);
    expect(find.text('Không tìm thấy ghi chú phù hợp.'), findsOneWidget);

    await tester.tap(find.byTooltip('Khoá ngay'));
    await settle(tester, 15);
    expect(find.text('THỨC'), findsOneWidget);
    expect(c.isUnlocked, isFalse);
  });

  testWidgets('Nhật ký: viết nhật ký có tâm trạng', (tester) async {
    final c = await withAccount('Thức');
    await pumpApp(tester, c);
    await typePin(tester, pinA);
    await settle(tester, 10);

    await tapTab(tester, 'Nhật ký');
    expect(find.textContaining('Chưa có nhật ký nào'), findsOneWidget);

    await tester.tap(find.text('Viết nhật ký'));
    await settle(tester, 10);
    await tester.tap(find.text('😄'));
    await tester.enterText(
      find.byKey(const Key('journal_content')),
      'Hôm nay demo thành công',
    );
    await tester.tap(find.byTooltip('Lưu'));
    await settle(tester, 15);

    expect(find.text('Hôm nay demo thành công'), findsOneWidget);
    expect(c.data.journals.single.mood, 4);
  });

  testWidgets('Kho riêng tư: phải xác thực lại mới mở', (tester) async {
    final c = await withAccount('Thức');
    await pumpApp(tester, c);
    await typePin(tester, pinA);
    await settle(tester, 10);

    await tapTab(tester, 'Kho riêng');
    expect(find.text('Kho riêng tư đang được bảo vệ'), findsOneWidget);

    await tester.tap(find.text('Xác thực để mở kho'));
    await settle(tester, 15);
    expect(find.textContaining('Kho trống'), findsOneWidget);
    expect(find.text('Thêm tệp'), findsOneWidget);

    // Rời tab rồi quay lại thì kho đã khoá.
    await tapTab(tester, 'Trang chủ');
    await tapTab(tester, 'Kho riêng');
    expect(find.text('Kho riêng tư đang được bảo vệ'), findsOneWidget);
  });

  testWidgets('Cài đặt: có thùng rác, trung tâm bảo mật, giao diện', (
    tester,
  ) async {
    final c = await withAccount('Thức');
    await pumpApp(tester, c);
    await typePin(tester, pinA);
    await settle(tester, 10);

    await tapTab(tester, 'Cài đặt');
    expect(find.text('Trung tâm bảo mật'), findsOneWidget);
    expect(find.text('Thùng rác'), findsOneWidget);
    expect(find.text('Giới thiệu'), findsNothing);

    await tester.tap(find.text('Tối'));
    await settle(tester, 5);
    expect(c.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Trung tâm bảo mật'));
    await settle(tester, 10);
    expect(find.text('Mức bảo mật'), findsOneWidget);
    expect(find.text('AES-256-GCM'), findsOneWidget);
  });

  Future<void> deleteCurrentAccount(WidgetTester tester) async {
    await tapTab(tester, 'Cài đặt');
    await tester.scrollUntilVisible(find.text('Xoá tài khoản'), 200);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -300));
    await settle(tester, 5);
    await tester.tap(find.text('Xoá tài khoản'));
    await settle(tester, 10);
    await tester.tap(find.text('Tiếp tục'));
    await settle(tester, 10);
    await tester.enterText(find.byKey(const Key('ask_password')), 'sai-roi');
    await tester.tap(find.byKey(const Key('ask_password_ok')));
    await settle(tester, 10);
    expect(find.text('Mật khẩu không đúng'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ask_password')), pinA);
    await tester.tap(find.byKey(const Key('ask_password_ok')));
    await settle(tester, 20);
  }

  testWidgets('Xoá tài khoản: về màn đăng nhập, không bị màn hình đen', (
    tester,
  ) async {
    final c = await withAccount('Thức', 'thuc');
    expect(await c.createAccount('Trọng', 'trong', pinA), isNull);
    c.stopTimers();
    c.lock();
    await pumpApp(tester, c);
    await typePin(tester, pinA); // vào tài khoản Trọng
    await settle(tester, 10);

    await deleteCurrentAccount(tester);
    expect(c.accounts.map((a) => a.username), ['thuc']);
    expect(find.byKey(const Key('login_password')), findsOneWidget);
  });

  testWidgets('Xoá tài khoản cuối cùng thì về màn Đăng ký', (tester) async {
    final c = await withAccount('Thức', 'thuc');
    await pumpApp(tester, c);
    await typePin(tester, pinA);
    await settle(tester, 10);

    await deleteCurrentAccount(tester);
    expect(c.accounts, isEmpty);
    expect(find.text('Chào mừng đến Secret Note'), findsOneWidget);
  });

  testWidgets('Đăng nhập bằng khuôn mặt (Android)', (tester) async {
    final c = newController();
    expect(await c.createAccount('Phạm Thái Phong', 'phong', pinA), isNull);
    expect(await c.setFaceUnlock(true), isNull);
    c.stopTimers();
    c.lock();
    await pumpApp(tester, c);

    expect(find.byKey(const Key('login_biometric')), findsNothing);
    await tester.tap(find.byKey(const Key('login_face')));
    await settle(tester, 15);
    expect(c.isUnlocked, isTrue);
    expect(find.text('Phạm Thái Phong'), findsOneWidget);
  });

  testWidgets(
    'Cài đặt: chọn sinh trắc học, đổi vân tay sang Face ID và ngược lại',
    (tester) async {
      final c = newController();
      expect(await c.createAccount('Phan Thanh Trọng', 'trong', pinA), isNull);
      c.stopTimers();
      c.lock();
      await pumpApp(tester, c);
      await typePin(tester, pinA);
      await tapTab(tester, 'Cài đặt');
      final tile = find.byKey(const Key('biometric_method_tile'));
      await tester.scrollUntilVisible(tile, 200);
      expect(find.text('Đăng nhập bằng sinh trắc học'), findsOneWidget);

      await tester.tap(tile);
      await settle(tester, 10);
      expect(find.byKey(const Key('method_fingerprint')), findsOneWidget);
      expect(find.byKey(const Key('method_face')), findsOneWidget);
      await tester.tap(find.byKey(const Key('method_fingerprint')));
      await settle(tester, 15);
      expect(c.biometricMethod, BiometricMethod.fingerprint);

      await tester.tap(tile);
      await settle(tester, 10);
      await tester.tap(find.byKey(const Key('method_face')));
      await settle(tester, 10);
      await tester.tap(find.text('Vẫn dùng'));
      await settle(tester, 15);
      expect(c.biometricMethod, BiometricMethod.face);
      expect(c.current!.biometricEnabled, isFalse);
    },
  );
}
