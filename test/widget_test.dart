import 'package:flutter_test/flutter_test.dart';

import 'package:phamthaiphong_2380601685/main.dart';

void main() {
  testWidgets('Màn hình Ghi chú bí mật hiện ở trạng thái khoá', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Ghi chú bí mật'), findsOneWidget);
    expect(find.text('Đang khoá'), findsOneWidget);
    expect(find.text('Mở khoá bằng vân tay'), findsOneWidget);
  });
}
