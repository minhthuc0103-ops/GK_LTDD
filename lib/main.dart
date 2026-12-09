import 'package:material_ui/material_ui.dart';

import 'app_info.dart';
import 'screens/lock_screen.dart';
import 'services/biometric_service.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(GkLtddApp());
}

class GkLtddApp extends StatelessWidget {
  /// [service] cho phép thay bằng bản giả khi viết test.
  GkLtddApp({super.key, BiometricService? service})
      : service = service ?? BiometricService();

  final BiometricService service;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: LockScreen(service: service),
    );
  }
}
