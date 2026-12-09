// Kiểm thử giao diện: luồng Splash → tạo tài khoản → Dashboard, đăng nhập,
// tạo ghi chú, tìm kiếm, nhật ký, kho, khoá ứng dụng.

import 'package:flutter_test/flutter_test.dart';
import 'package:gk_ltdd/app_controller.dart';
import 'package:gk_ltdd/main.dart';
import 'package:gk_ltdd/security/crypto_service.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_biometric_service.dart';

const pinA = '246810';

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
    );

Future<void> pumpApp(WidgetTester tester, AppController c) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(SecretNoteApp(controller: c));
  await settle(tester, 25); // qua Splash
}

Future<void> typePin(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.byKey(Key('pin_key_$d')));
    await tester.pump();
  }
  await settle(tester, 10);
}

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  ));
  await settle(tester, 5);
}

/// Tạo sẵn tài khoản rồi khoá lại, để app mở ra ở màn hình đăng nhập.
Future<AppController> withAccount(String name) async {
  final c = newController();
  await c.createAccount(name, pinA, enableBiometric: true);
  c.stopTimers();
  c.lock();
  return c;
}

void main() {
  testWidgets('Lần đầu: Splash → tạo tài khoản → Dashboard', (tester) async {
    final c = newController();
    await pumpApp(tester, c);

    expect(find.text('Chào mừng đến Secret Note'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('account_name')), 'Tô Minh Thức');
    await tester.tap(find.text('Tiếp tục'));
    await settle(tester, 5);

    expect(find.text('Đặt mã PIN 6 số'), findsOneWidget);
    await typePin(tester, '111111');
    expect(find.text('Mã PIN quá dễ đoán, hãy chọn mã khác'), findsOneWidget);

    await typePin(tester, pinA);
    expect(find.text('Nhập lại mã PIN'), findsOneWidget);
    await typePin(tester, pinA);
    await settle(tester, 10);

    expect(find.text('Tô Minh Thức'), findsOneWidget);
    expect(find.text('Ghi chú mới'), findsOneWidget);
    expect(c.isUnlocked, isTrue);
  });

  testWidgets('Đăng nhập: sai PIN báo lỗi, đúng PIN vào Dashboard', (
    tester,
  ) async {
    final c = await withAccount('Phạm Thái Phong');
    await pumpApp(tester, c);

    expect(find.text('Xin chào, Phong'), findsOneWidget);
    await typePin(tester, '000999');
    expect(find.text('Sai mã PIN. Còn 4 lần thử.'), findsOneWidget);

    await typePin(tester, pinA);
    await settle(tester, 10);
    expect(find.text('Phạm Thái Phong'), findsOneWidget);
    expect(c.isUnlocked, isTrue);
  });

  testWidgets('Đăng nhập bằng sinh trắc học', (tester) async {
    final c = await withAccount('Phan Thanh Trọng');
    await pumpApp(tester, c);

    await tester.tap(find.byKey(const Key('pin_biometric')));
    await settle(tester, 15);
    expect(find.text('Phan Thanh Trọng'), findsOneWidget);
    expect(c.isUnlocked, isTrue);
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
        find.byKey(const Key('note_content')), 'Ôn chương biometric');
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
    expect(find.text('Xin chào, Thức'), findsOneWidget);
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
        find.byKey(const Key('journal_content')), 'Hôm nay demo thành công');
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

    await tester.tap(find.text('Tối'));
    await settle(tester, 5);
    expect(c.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Trung tâm bảo mật'));
    await settle(tester, 10);
    expect(find.text('Mức bảo mật'), findsOneWidget);
    expect(find.text('AES-256-GCM'), findsOneWidget);
  });
}
