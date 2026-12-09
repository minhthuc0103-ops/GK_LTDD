import 'package:material_ui/material_ui.dart';

import 'app_controller.dart';
import 'app_info.dart';
import 'screens/create_account_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(SecretNoteApp(controller: AppController()));
}

class SecretNoteApp extends StatefulWidget {
  /// [controller] cho phép test truyền bản dùng service giả.
  const SecretNoteApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<SecretNoteApp> createState() => _SecretNoteAppState();
}

class _SecretNoteAppState extends State<SecretNoteApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  AppController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_c);
    // Phiên bị khoá (tự khoá / bấm khoá) thì quay về màn hình đăng nhập;
    // không còn tài khoản nào (vừa xoá tài khoản cuối) thì về màn Đăng ký.
    _c.onLocked = () => _navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => _c.accounts.isEmpty
                ? const CreateAccountScreen(firstRun: true)
                : const LoginScreen(),
          ),
          (_) => false,
        );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_c);
    _c.stopTimers();
    _c.onLocked = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _c,
      child: ListenableBuilder(
        listenable: _c,
        builder: (_, _) => MaterialApp(
          navigatorKey: _navigatorKey,
          title: kAppName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _c.themeMode,
          // Mỗi lần chạm màn hình thì đếm lại thời gian tự khoá.
          builder: (_, child) => Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _c.userActivity(),
            child: child,
          ),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
