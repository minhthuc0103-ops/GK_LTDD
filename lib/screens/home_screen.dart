// PHỤ TRÁCH: Tô Minh Thức
//
// Trang chủ: giới thiệu đề tài, danh sách thư mục ghi chú của từng người
// (thêm được bao nhiêu người cũng được), nhóm thực hiện.

import 'package:biometric_storage/biometric_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../models/member.dart';
import '../models/profile.dart';
import '../services/biometric_service.dart';
import '../widgets/common_widgets.dart';
import 'folder_screen.dart';
import 'lock_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.service});

  final BiometricService service;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Profile> _profiles = [];
  bool _loading = true;

  BiometricService get _service => widget.service;

  /// Màu avatar khác nhau cho từng người.
  static const _avatarColors = [
    Color(0xFF5C6BC0),
    Color(0xFF26A69A),
    Color(0xFFEF6C00),
    Color(0xFFAB47BC),
    Color(0xFF42A5F5),
    Color(0xFFEC407A),
    Color(0xFF7CB342),
    Color(0xFF8D6E63),
  ];

  Color _colorOf(Profile p) =>
      _avatarColors[p.id.hashCode.abs() % _avatarColors.length];

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final r = await _service.loadPlain(BiometricService.usersStorage);
    if (!mounted) return;
    setState(() {
      _profiles = r.isOk ? Profile.decodeList(r.data) : [];
      _loading = false;
    });
    if (!r.isOk) _snack(r.error ?? 'Không đọc được danh sách người dùng');
  }

  Future<bool> _saveProfiles(List<Profile> next) async {
    final r = await _service.savePlain(
      BiometricService.usersStorage,
      Profile.encodeList(next),
    );
    if (!mounted) return false;
    if (!r.isOk) {
      _snack(r.error ?? 'Không lưu được danh sách người dùng');
      return false;
    }
    setState(() => _profiles = next);
    return true;
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
  }

  // ---------- Thêm người ----------
  Future<void> _addProfile() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _AddProfileDialog(
        existing: [for (final p in _profiles) p.name.toLowerCase()],
      ),
    );
    if (name == null) return;
    final profile = Profile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
    );
    if (await _saveProfiles([..._profiles, profile])) {
      _snack('Đã tạo thư mục cho ${profile.shortName}');
    }
  }

  // ---------- Xoá người: phải xác thực rồi mới xoá ----------
  Future<void> _removeProfile(Profile p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(ctx).colorScheme.error,
          size: 36,
        ),
        title: Text('Xoá thư mục của ${p.shortName}?'),
        content: const Text(
          'Toàn bộ ghi chú trong thư mục sẽ bị xoá vĩnh viễn. '
          'Bạn cần xác thực sinh trắc học để xoá.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final prompt = PromptInfo(
      androidPromptInfo: AndroidPromptInfo(
        title: 'Xoá thư mục của ${p.shortName}',
        subtitle: kAppName,
        negativeButton: 'Huỷ',
        confirmationRequired: false,
      ),
      iosPromptInfo: IosPromptInfo(
        accessTitle: 'Xác thực để xoá thư mục của ${p.shortName}',
        saveTitle: 'Xác thực để xoá thư mục của ${p.shortName}',
      ),
    );
    // Đọc thử trước để bắt buộc quét sinh trắc học, rồi mới xoá.
    final auth = await _service.load(name: p.storageName, promptInfo: prompt);
    if (!auth.isOk) return _snack(auth.error ?? 'Xác thực thất bại');
    final del = await _service.delete(name: p.storageName, promptInfo: prompt);
    if (!del.isOk) return _snack(del.error ?? 'Không xoá được thư mục');

    if (await _saveProfiles([
      for (final x in _profiles)
        if (x.id != p.id) x,
    ])) {
      _snack('Đã xoá thư mục của ${p.shortName}');
    }
  }

  void _openFolder(Profile p) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FolderScreen(service: _service, profile: p),
      ),
    );
  }

  void _lockApp() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => LockScreen(service: _service)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Trang chủ'),
        actions: [
          IconButton(
            tooltip: 'Khoá ứng dụng',
            icon: const Icon(Icons.lock_outline),
            onPressed: _lockApp,
          ),
        ],
      ),
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  // ---------- Tiêu đề ----------
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          size: 34,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kAppName,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Demo package biometric_storage',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ---------- Thư mục ghi chú ----------
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Thư mục ghi chú',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: _loading ? null : _addProfile,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Thêm người'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mỗi người một thư mục riêng, mã hoá và khoá bằng '
                    '$biometricName.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  _buildProfiles(theme),
                  const SizedBox(height: 28),

                  // ---------- Nhóm thực hiện ----------
                  Text(
                    'Nhóm thực hiện',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < kMembers.length; i++) ...[
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 4,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: scheme.primaryContainer,
                              foregroundColor: scheme.onPrimaryContainer,
                              child: Text(kMembers[i].initial),
                            ),
                            title: Text(
                              kMembers[i].name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'MSSV ${kMembers[i].mssv} · ${kMembers[i].role}',
                            ),
                          ),
                          if (i < kMembers.length - 1)
                            const Divider(height: 1, indent: 20, endIndent: 20),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      'Môn Lập trình di động · biometric_storage',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfiles(ThemeData theme) {
    final scheme = theme.colorScheme;
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_profiles.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.folder_off_outlined,
                  size: 48, color: scheme.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(
                'Chưa có thư mục nào.\nBấm "Thêm người" để tạo thư mục đầu tiên.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < _profiles.length; i++) ...[
            ListTile(
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 8, 4),
              leading: CircleAvatar(
                backgroundColor: _colorOf(_profiles[i]),
                foregroundColor: Colors.white,
                child: Text(_profiles[i].initial),
              ),
              title: Text(
                _profiles[i].name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('Khoá bằng $biometricName'),
              onTap: () => _openFolder(_profiles[i]),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Mở thư mục',
                    icon: const Icon(Icons.folder_open),
                    onPressed: () => _openFolder(_profiles[i]),
                  ),
                  IconButton(
                    tooltip: 'Xoá người dùng',
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                    onPressed: () => _removeProfile(_profiles[i]),
                  ),
                ],
              ),
            ),
            if (i < _profiles.length - 1)
              const Divider(height: 1, indent: 20, endIndent: 20),
          ],
        ],
      ),
    );
  }
}

/// Hộp thoại nhập tên người mới. Không cho trống, không cho trùng tên.
class _AddProfileDialog extends StatefulWidget {
  const _AddProfileDialog({required this.existing});

  final List<String> existing;

  @override
  State<_AddProfileDialog> createState() => _AddProfileDialogState();
}

class _AddProfileDialogState extends State<_AddProfileDialog> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) {
      setState(() => _error = 'Hãy nhập tên');
      return;
    }
    if (widget.existing.contains(name.toLowerCase())) {
      setState(() => _error = 'Tên này đã có thư mục');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Thêm người'),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(labelText: 'Họ và tên', errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _submit,
          child: const Text('Tạo'),
        ),
      ],
    );
  }
}
