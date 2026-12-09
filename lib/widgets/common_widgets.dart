// Các widget giao diện dùng chung: nền gradient, biểu tượng có vòng sóng,
// thanh trạng thái.

import 'package:material_ui/material_ui.dart';

/// Nền chuyển màu nhẹ từ màu chủ đạo xuống màu nền.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.primaryContainer, scheme.surface, scheme.surface],
            stops: const [0, 0.55, 1],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Biểu tượng tròn có vòng sóng lan ra (khi [pulsing] = true).
class PulseIcon extends StatefulWidget {
  const PulseIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 124,
    this.pulsing = true,
  });

  final IconData icon;
  final Color color;
  final double size;
  final bool pulsing;

  @override
  State<PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<PulseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.pulsing) _controller.repeat();
  }

  @override
  void didUpdateWidget(PulseIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulsing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.pulsing && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return SizedBox(
      width: size * 1.6,
      height: size * 1.6,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = widget.pulsing ? _controller.value : 0.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.pulsing)
                Container(
                  width: size * (1 + 0.55 * t),
                  height: size * (1 + 0.55 * t),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: 0.22 * (1 - t)),
                  ),
                ),
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.14),
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.45),
                    width: 2,
                  ),
                ),
                child: Icon(widget.icon, size: size * 0.5, color: widget.color),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Viên thuốc hiển thị trạng thái / thông báo ngắn.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = isError ? scheme.errorContainer : scheme.secondaryContainer;
    final fg = isError ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isError ? Icons.info_outline : Icons.check_circle_outline,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: fg, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo Secret Note: ổ khoá trên nền tím chuyển màu, góc bo tròn.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7E57C2), Color(0xFF311B92)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4527A0).withValues(alpha: 0.35),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Icon(Icons.lock_rounded, size: size * 0.5, color: Colors.white),
    );
  }
}

/// Avatar tròn chữ cái đầu, màu riêng theo id tài khoản.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    super.key,
    required this.id,
    required this.initial,
    this.radius = 24,
    this.selected = false,
  });

  final String id;
  final String initial;
  final double radius;
  final bool selected;

  static const _colors = [
    Color(0xFF7E57C2),
    Color(0xFF26A69A),
    Color(0xFFEF6C00),
    Color(0xFF42A5F5),
    Color(0xFFEC407A),
    Color(0xFF7CB342),
    Color(0xFF5C6BC0),
    Color(0xFF8D6E63),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _colors[id.hashCode.abs() % _colors.length];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Colors.transparent,
          width: 3,
        ),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        foregroundColor: Colors.white,
        child: Text(
          initial,
          style: TextStyle(
            fontSize: radius * 0.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
