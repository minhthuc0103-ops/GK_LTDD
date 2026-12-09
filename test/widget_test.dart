import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gk_ltdd/main.dart';
import 'package:gk_ltdd/services/biometric_service.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_biometric_service.dart';

/// Màn hình có hiệu ứng lặp vô hạn nên không dùng pumpAndSettle được,
/// thay vào đó cho thời gian chạy từng bước nhỏ.
Future<void> settle(WidgetTester tester, [int steps = 30]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('Khoá ứng dụng: xác thực thành công thì vào trang chủ', (
    tester,
  ) async {
    final service = FakeBiometricService();
    await tester.pumpWidget(GkLtddApp(service: service));
    await settle(tester);

    expect(find.text('Trang chủ'), findsOneWidget);
    // Lần đầu: đã ghi khoá mở app vào storage.
    expect(service.store[BiometricService.appLockStorage], 'unlocked');
  });

  testWidgets('Khoá ứng dụng: bấm huỷ thì ở lại, bấm Mở khoá thử lại được', (
    tester,
  ) async {
    final service = FakeBiometricService()..cancelNext = true;
    await tester.pumpWidget(GkLtddApp(service: service));
    await settle(tester, 5);

    expect(find.text('Bạn đã huỷ xác thực.'), findsOneWidget);
    expect(find.text('Trang chủ'), findsNothing);

    await tester.tap(find.text('Mở khoá'));
    await settle(tester);
    expect(find.text('Trang chủ'), findsOneWidget);
  });

  testWidgets('Khoá ứng dụng: máy không hỗ trợ thì cho vào bằng nút', (
    tester,
  ) async {
    final service = FakeBiometricService(
      support: CanAuthenticateResponse.errorNoBiometricEnrolled,
    );
    await tester.pumpWidget(GkLtddApp(service: service));
    await settle(tester, 5);

    expect(find.textContaining('chưa đăng ký vân tay'), findsOneWidget);
    expect(find.text('Vào ứng dụng'), findsOneWidget);

    await tester.tap(find.text('Vào ứng dụng'));
    await settle(tester);
    expect(find.text('Trang chủ'), findsOneWidget);
  });

  testWidgets('Trang chủ: hiện tên app và 3 thành viên', (tester) async {
    // Cửa sổ cao để danh sách thành viên (nằm dưới) được dựng ra.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(GkLtddApp(service: FakeBiometricService()));
    await settle(tester);

    expect(find.text('Biometric storage authentication'), findsWidgets);
    expect(find.text('Tô Minh Thức'), findsOneWidget);
    expect(find.text('Phan Thanh Trọng'), findsOneWidget);
    expect(find.text('Phạm Thái Phong'), findsOneWidget);
  });

  testWidgets('Trang chủ: nút khoá quay lại màn hình khoá', (tester) async {
    await tester.pumpWidget(GkLtddApp(service: FakeBiometricService()));
    await settle(tester);

    await tester.tap(find.byTooltip('Khoá ứng dụng'));
    await settle(tester, 40);
    // Khoá lại xong, xác thực tự chạy lại và vào được trang chủ lần nữa.
    expect(find.text('Trang chủ'), findsOneWidget);
  });

  group('Ghi chú bí mật', () {
    Future<FakeBiometricService> openNote(WidgetTester tester) async {
      final service = FakeBiometricService();
      await tester.pumpWidget(GkLtddApp(service: service));
      await settle(tester);
      await tester.tap(find.text('Mở Ghi chú bí mật'));
      await settle(tester, 10);
      return service;
    }

    testWidgets('mở màn hình thì đang khoá, mở khoá được', (tester) async {
      await openNote(tester);

      expect(find.text('Đang khoá'), findsOneWidget);
      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);

      expect(find.text('Đã mở khoá'), findsOneWidget);
      expect(find.text('Lưu'), findsOneWidget);
    });

    testWidgets('ô trống thì không cho lưu', (tester) async {
      final service = await openNote(tester);
      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);

      await tester.tap(find.text('Lưu'));
      await settle(tester, 5);

      expect(find.text('Ghi chú đang trống, không thể lưu'), findsOneWidget);
      expect(service.store.containsKey(BiometricService.storageName), isFalse);
    });

    testWidgets('lưu, khoá lại, mở lại thì ghi chú vẫn còn', (tester) async {
      final service = await openNote(tester);
      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);

      await tester.enterText(find.byType(TextField), 'bí mật của nhóm');
      await tester.tap(find.text('Lưu'));
      await settle(tester, 5);
      expect(service.store[BiometricService.storageName], 'bí mật của nhóm');

      await tester.tap(find.byTooltip('Khoá lại'));
      await settle(tester, 10);
      expect(find.text('Đang khoá'), findsOneWidget);
      expect(find.text('bí mật của nhóm'), findsNothing);

      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);
      expect(find.text('bí mật của nhóm'), findsOneWidget);
    });

    testWidgets('xoá phải xác nhận rồi mới xoá', (tester) async {
      final service = await openNote(tester);
      service.store[BiometricService.storageName] = 'sẽ bị xoá';
      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);

      // Bấm Huỷ trong hộp thoại: chưa xoá.
      await tester.tap(find.text('Xoá'));
      await settle(tester, 5);
      expect(find.text('Xoá ghi chú?'), findsOneWidget);
      await tester.tap(find.text('Huỷ'));
      await settle(tester, 5);
      expect(service.store.containsKey(BiometricService.storageName), isTrue);

      // Xác nhận xoá.
      await tester.tap(find.text('Xoá'));
      await settle(tester, 5);
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Xoá'),
      ));
      await settle(tester, 5);
      expect(service.store.containsKey(BiometricService.storageName), isFalse);
    });

    testWidgets('bấm huỷ lúc mở khoá thì vẫn khoá', (tester) async {
      final service = await openNote(tester);
      service.cancelNext = true;

      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);

      expect(find.text('Đang khoá'), findsOneWidget);
      expect(find.text('Bạn đã huỷ xác thực.'), findsOneWidget);
    });
  });
}
