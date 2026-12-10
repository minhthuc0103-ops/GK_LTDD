import 'package:flutter_test/flutter_test.dart';
import 'package:gk_ltdd/services/biometric_service.dart';

void main() {
  test('máy chưa đăng ký vân tay: báo tiếng Việt, không hiện lỗi gốc', () {
    final msg = BiometricService().describePlatformError(
      'java.lang.IllegalStateException: At least one biometric must be '
      'enrolled to create keys requiring user authentication for every use',
    );
    expect(msg, contains('chưa đăng ký vân tay'));
    expect(msg, isNot(contains('IllegalStateException')));
  });
}
