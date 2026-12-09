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

  group('Người dùng (không giới hạn)', () {
    Future<FakeBiometricService> home(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final service = FakeBiometricService();
      await tester.pumpWidget(GkLtddApp(service: service));
      await settle(tester);
      return service;
    }

    Future<void> addPerson(WidgetTester tester, String name) async {
      await tester.tap(find.text('Thêm người'));
      await settle(tester, 5);
      await tester.enterText(find.widgetWithText(TextField, 'Họ và tên'), name);
      await tester.tap(find.text('Tạo'));
      await settle(tester, 5);
    }

    testWidgets('lúc đầu chưa có thư mục nào', (tester) async {
      await home(tester);
      expect(find.textContaining('Chưa có thư mục nào'), findsOneWidget);
    });

    testWidgets('thêm được nhiều người, lưu lại danh sách', (tester) async {
      final service = await home(tester);
      for (final n in ['Nguyễn An', 'Lê Bình', 'Trần Chi', 'Võ Dũng', 'Hồ Em']) {
        await addPerson(tester, n);
      }
      expect(find.byTooltip('Mở thư mục'), findsNWidgets(5));
      expect(find.text('Võ Dũng'), findsOneWidget);
      expect(service.store[BiometricService.usersStorage], contains('Hồ Em'));
    });

    testWidgets('không cho tên trống hoặc trùng', (tester) async {
      await home(tester);
      await addPerson(tester, 'Nguyễn An');

      await addPerson(tester, '   ');
      expect(find.text('Hãy nhập tên'), findsOneWidget);
      await tester.enterText(
          find.widgetWithText(TextField, 'Họ và tên'), 'nguyễn an');
      await tester.tap(find.text('Tạo'));
      await settle(tester, 5);
      expect(find.text('Tên này đã có thư mục'), findsOneWidget);
    });

    testWidgets('mỗi người một storage riêng, xoá người thì xoá thư mục', (
      tester,
    ) async {
      final service = await home(tester);
      await addPerson(tester, 'Nguyễn An');
      await addPerson(tester, 'Lê Bình');

      // Thêm ghi chú vào thư mục của An.
      await tester.tap(find.byTooltip('Mở thư mục').first);
      await settle(tester, 10);
      expect(find.text('Thư mục của An'), findsOneWidget);
      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);
      await tester.tap(find.text('Thêm ghi chú'));
      await settle(tester, 5);
      await tester.enterText(find.widgetWithText(TextField, 'Tiêu đề'), 'Của An');
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Lưu'),
      ));
      await settle(tester, 8);

      final folders =
          service.store.keys.where((k) => k.startsWith('folder_')).toList();
      expect(folders, hasLength(1)); // chỉ thư mục của An có dữ liệu
      final anFolder = folders.single;
      expect(service.store[anFolder], contains('Của An'));

      // Quay về trang chủ, xoá An.
      await tester.pageBack();
      await settle(tester, 10);
      await tester.tap(find.byTooltip('Xoá người dùng').first);
      await settle(tester, 5);
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Xoá'),
      ));
      await settle(tester, 8);

      expect(find.text('Nguyễn An'), findsNothing);
      expect(find.text('Lê Bình'), findsOneWidget);
      expect(service.store.containsKey(anFolder), isFalse);
    });

    testWidgets('huỷ quét khi xoá thì không xoá', (tester) async {
      final service = await home(tester);
      await addPerson(tester, 'Nguyễn An');
      service.cancelNext = true;

      await tester.tap(find.byTooltip('Xoá người dùng'));
      await settle(tester, 5);
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Xoá'),
      ));
      await settle(tester, 8);
      expect(find.text('Nguyễn An'), findsOneWidget);
    });
  });

  group('Thư mục ghi chú', () {
    const key = 'folder_thuc';

    Future<FakeBiometricService> openFolder(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final service = FakeBiometricService();
      service.store[BiometricService.usersStorage] =
          '[{"id":"thuc","name":"Tô Minh Thức"}]';
      await tester.pumpWidget(GkLtddApp(service: service));
      await settle(tester);
      await tester.tap(find.byTooltip('Mở thư mục'));
      await settle(tester, 10);
      return service;
    }

    Future<void> unlock(WidgetTester tester) async {
      await tester.tap(find.textContaining('Mở khoá bằng'));
      await settle(tester, 10);
    }

    Future<void> addNote(WidgetTester tester, String title, String body) async {
      await tester.tap(find.text('Thêm ghi chú'));
      await settle(tester, 5);
      await tester.enterText(find.widgetWithText(TextField, 'Tiêu đề'), title);
      await tester.enterText(find.widgetWithText(TextField, 'Nội dung'), body);
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Lưu'),
      ));
      await settle(tester, 8);
    }

    testWidgets('mở thư mục thì đang khoá, mở khoá được', (tester) async {
      await openFolder(tester);
      expect(find.text('Thư mục của Thức'), findsOneWidget);
      expect(find.text('Đang khoá'), findsOneWidget);

      await unlock(tester);
      expect(find.text('Đã mở khoá'), findsOneWidget);
      expect(find.text('Thêm ghi chú'), findsOneWidget);
    });

    testWidgets('thêm ghi chú: lưu mã hoá vào storage của Thức', (tester) async {
      final service = await openFolder(tester);
      await unlock(tester);
      await addNote(tester, 'Mật khẩu wifi', 'abc123');

      expect(find.text('Mật khẩu wifi'), findsOneWidget);
      expect(service.store[key], contains('Mật khẩu wifi'));
      // Không đụng tới storage của người khác.
      expect(service.store.containsKey('folder_trong'), isFalse);
      expect(service.store.containsKey('folder_phong'), isFalse);
    });

    testWidgets('hộp thoại trống thì không cho lưu', (tester) async {
      final service = await openFolder(tester);
      await unlock(tester);

      await tester.tap(find.text('Thêm ghi chú'));
      await settle(tester, 5);
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Lưu'),
      ));
      await settle(tester, 5);

      expect(find.text('Hãy nhập tiêu đề hoặc nội dung'), findsOneWidget);
      expect(service.store.containsKey(key), isFalse);
    });

    testWidgets('sửa ghi chú', (tester) async {
      final service = await openFolder(tester);
      await unlock(tester);
      await addNote(tester, 'Cũ', 'nội dung cũ');

      await tester.tap(find.text('Cũ'));
      await settle(tester, 5);
      await tester.enterText(find.widgetWithText(TextField, 'Tiêu đề'), 'Mới');
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Lưu'),
      ));
      await settle(tester, 8);

      expect(find.text('Mới'), findsOneWidget);
      expect(find.text('Cũ'), findsNothing);
      expect(service.store[key], contains('Mới'));
    });

    testWidgets('xoá ghi chú phải xác nhận', (tester) async {
      final service = await openFolder(tester);
      await unlock(tester);
      await addNote(tester, 'Sẽ xoá', 'x');

      await tester.tap(find.byTooltip('Xoá ghi chú'));
      await settle(tester, 5);
      await tester.tap(find.text('Huỷ'));
      await settle(tester, 5);
      expect(find.text('Sẽ xoá'), findsOneWidget);

      await tester.tap(find.byTooltip('Xoá ghi chú'));
      await settle(tester, 5);
      await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Xoá'),
      ));
      await settle(tester, 8);

      expect(find.text('Sẽ xoá'), findsNothing);
      expect(find.textContaining('Thư mục trống'), findsOneWidget);
      expect(service.store[key], '[]');
    });

    testWidgets('khoá lại rồi mở lại thì ghi chú vẫn còn', (tester) async {
      await openFolder(tester);
      await unlock(tester);
      await addNote(tester, 'Giữ lại', 'abc');

      await tester.tap(find.byTooltip('Khoá lại'));
      await settle(tester, 10);
      expect(find.text('Đang khoá'), findsOneWidget);
      expect(find.text('Giữ lại'), findsNothing);

      await unlock(tester);
      expect(find.text('Giữ lại'), findsOneWidget);
    });

    testWidgets('bấm huỷ lúc mở khoá thì vẫn khoá', (tester) async {
      final service = await openFolder(tester);
      service.cancelNext = true;
      await unlock(tester);

      expect(find.text('Đang khoá'), findsOneWidget);
      expect(find.text('Bạn đã huỷ xác thực.'), findsOneWidget);
    });
  });
}
