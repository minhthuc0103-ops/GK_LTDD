// Màn hình 2 - Lock Screen: chọn tài khoản, nhập mã PIN hoặc quét sinh trắc
// học. Sai thì yêu cầu nhập lại; sai 5 lần thì khoá tạm 30 giây.
// Đúng thì vào Dashboard của đúng tài khoản đó.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../app_info.dart';
import '../models/account.dart';
import '../widgets/common_widgets.dart';
import '../widgets/pin_pad.dart';
import 'create_account_screen.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String? _selectedId;
  String? _error;
  bool _busy = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Đếm ngược khi tài khoản đang bị khoá tạm.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final a = _account(AppScope.read(context));
      if (a != null && a.lockedUntil != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Account? _account(AppController c) {
    for (final a in c.accounts) {
      if (a.id == _selectedId) return a;
    }
    return c.lastAccount;
  }

  void _select(Account a) {
    setState(() {
      _selectedId = a.id;
      _error = null;
    });
  }

  void _enter() {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const MainShell(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
      (_) => false,
    );
  }

  Future<void> _loginPin(Account a, String pin) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await AppScope.read(context).loginWithPin(a, pin);
    if (!mounted) return;
    if (r.isOk) return _enter();
    setState(() {
      _busy = false;
      _error = r.error;
    });
  }

  Future<void> _loginBiometric(Account a) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).loginWithBiometric(a);
    if (!mounted) return;
    if (err == null) return _enter();
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = AppScope.of(context);
    final account = _account(c);
    final locked = account == null ? null : c.lockRemaining(account);
    final canBio =
        account != null && account.biometricEnabled && c.biometricAvailable;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    const AppLogo(size: 64),
                    const SizedBox(height: 12),
                    Text(
                      kAppName,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 20),

                    // ---------- Chọn tài khoản ----------
                    SizedBox(
                      height: 104,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        shrinkWrap: true,
                        children: [
                          for (final a in c.accounts)
                            _AccountChip(
                              account: a,
                              selected: a.id == account?.id,
                              onTap: _busy ? null : () => _select(a),
                            ),
                          _AddChip(
                            onTap: _busy
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const CreateAccountScreen(),
                                      ),
                                    ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (account != null) ...[
                      Text(
                        'Xin chào, ${account.shortName}',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        canBio
                            ? 'Nhập mã PIN hoặc dùng $biometricName'
                            : 'Nhập mã PIN để mở khoá',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 20),
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: LinearProgressIndicator(),
                        ),
                      PinPad(
                        key: ValueKey('pin_${account.id}'),
                        enabled: !_busy && locked == null,
                        error: locked != null
                            ? 'Tạm khoá. Thử lại sau ${locked.inSeconds + 1} giây.'
                            : _error,
                        onCompleted: (pin) => _loginPin(account, pin),
                        biometricIcon: biometricIcon,
                        onBiometric: canBio && locked == null
                            ? () => _loginBiometric(account)
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountChip extends StatelessWidget {
  const _AccountChip({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final Account account;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            AccountAvatar(
              id: account.id,
              initial: account.initial,
              radius: 28,
              selected: selected,
            ),
            const SizedBox(height: 6),
            Text(
              account.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  const _AddChip({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(3),
              child: CircleAvatar(
                radius: 28,
                backgroundColor: scheme.surfaceContainerHighest,
                child: Icon(Icons.person_add_alt_1, color: scheme.primary),
              ),
            ),
            const SizedBox(height: 6),
            const Text('Thêm'),
          ],
        ),
      ),
    );
  }
}
