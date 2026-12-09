// Giao diện dùng chung cho màn hình đăng nhập / đăng ký: nền tím đậm có
// lưới phối cảnh, ô nhập dạng kính mờ, nút chuyển màu xanh chanh và nút
// sinh trắc học tròn.

import 'package:material_ui/material_ui.dart';

const kAuthAccent = Color(0xFFC6F35E);
const kAuthText = Colors.white;
const kAuthMuted = Color(0xFFB9B4D9);

/// Nền tím đậm, có các đường lưới chạy về giữa màn hình.
class AuthBackground extends StatelessWidget {
  const AuthBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D0B33), Color(0xFF1D1466), Color(0xFF2A1A7A)],
          ),
        ),
        child: CustomPaint(painter: _GridPainter(), child: child),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x22A9A4FF)
      ..strokeWidth = 1;
    final glow = Paint()
      ..shader =
          RadialGradient(colors: const [Color(0x557C4DFF), Color(0x007C4DFF)])
              .createShader(
                Rect.fromCircle(
                  center: Offset(size.width / 2, size.height * 0.2),
                  radius: size.width * 0.8,
                ),
              );
    canvas.drawRect(Offset.zero & size, glow);

    // Đường dọc hội tụ về một điểm phía trên.
    final vanish = Offset(size.width / 2, -size.height * 0.2);
    for (var i = -6; i <= 6; i++) {
      canvas.drawLine(
        vanish,
        Offset(size.width / 2 + i * size.width / 5, size.height),
        line,
      );
    }
    // Đường ngang dày dần về phía dưới.
    for (var i = 1; i <= 12; i++) {
      final t = i / 12;
      final y = size.height * (t * t);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ô nhập dạng kính mờ, có biểu tượng phía trước. [obscure] = true thì có
/// nút con mắt để ẩn / hiện nội dung.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.textInputAction,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x40FFFFFF)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Icon(widget.icon, color: kAuthMuted),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.controller,
              obscureText: _hidden,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              autocorrect: false,
              enableSuggestions: !widget.obscure,
              textInputAction: widget.textInputAction,
              onSubmitted: widget.onSubmitted,
              cursorColor: kAuthAccent,
              style: const TextStyle(color: kAuthText, fontSize: 17),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: const TextStyle(color: kAuthMuted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
          if (widget.obscure)
            IconButton(
              tooltip: _hidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
              onPressed: () => setState(() => _hidden = !_hidden),
              icon: Icon(
                _hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: kAuthAccent,
              ),
            ),
        ],
      ),
    );
  }
}

/// Nút chính màu xanh chanh chuyển sắc.
class AuthButton extends StatelessWidget {
  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Opacity(
      opacity: enabled || busy ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFFC9F8C4), Color(0xFFB6EE57), Color(0xFFE9FB86)],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 62,
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFF1B1B1B),
                        ),
                      )
                    : Text(
                        label,
                        style: const TextStyle(
                          color: Color(0xFF1B1B1B),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút tròn quét sinh trắc học đặt cạnh nút đăng nhập.
class BiometricButton extends StatelessWidget {
  const BiometricButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0x33FFFFFF),
        shape: const CircleBorder(
          side: BorderSide(color: Color(0x40FFFFFF), width: 6),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 68,
            height: 68,
            child: Icon(
              icon,
              size: 32,
              color: onPressed == null ? kAuthMuted : kAuthAccent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Dòng báo lỗi màu đỏ nhạt dưới ô nhập.
class AuthError extends StatelessWidget {
  const AuthError(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFFF8A80), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message!,
              style: const TextStyle(color: Color(0xFFFF8A80)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút chữ trắng (Quên mật khẩu?, Đăng ký...).
class AuthLink extends StatelessWidget {
  const AuthLink(this.label, {super.key, required this.onTap, this.accent});

  final String label;
  final VoidCallback? onTap;
  final bool? accent;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text(
          label,
          style: TextStyle(
            color: accent == true ? kAuthAccent : kAuthText,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
