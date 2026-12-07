import 'package:flutter_test/flutter_test.dart';

import 'package:gk_ltdd/main.dart';

void main() {
  // Máy chạy test (Windows) không có sinh trắc học, nên màn hình khoá phải
  // báo không hỗ trợ và cho người dùng vào app bằng nút "Vào app".
  testWidgets('Máy không hỗ trợ sinh trắc học thì cho vào app', (tester) async {
    await tester.pumpWidget(const GkLtddApp());
    await tester.pumpAndSettle();

    expect(find.text('Vào app'), findsOneWidget);
    expect(find.textContaining('Không thể khoá ứng dụng'), findsOneWidget);

    await tester.tap(find.text('Vào app'));
    await tester.pumpAndSettle();

    expect(find.text('Xác thực vân tay / Face ID'), findsOneWidget);
    expect(find.text('Mở demo Ghi chú bí mật'), findsOneWidget);
  });
}
