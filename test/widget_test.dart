import 'package:flutter_test/flutter_test.dart';

import 'package:gk_ltdd/main.dart';

void main() {
  testWidgets('Mở khoá rồi vào màn hình chính', (tester) async {
    await tester.pumpWidget(const GkLtddApp());
    expect(find.text('Mở khoá'), findsOneWidget);

    await tester.tap(find.text('Mở khoá'));
    await tester.pumpAndSettle();

    expect(find.text('Xác thực vân tay / Face ID'), findsOneWidget);
    expect(find.text('Mở demo Ghi chú bí mật'), findsOneWidget);
  });
}
