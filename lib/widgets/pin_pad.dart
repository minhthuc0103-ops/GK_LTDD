// Bàn phím nhập mã PIN 6 số: chấm tròn, phím số, phím xoá và phím sinh trắc
// học (nếu có). Nhập đủ số thì gọi [onCompleted] rồi tự xoá để nhập lại.

import 'package:material_ui/material_ui.dart';

const kPinLength = 6;

class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onCompleted,
    this.error,
    this.enabled = true,
    this.onBiometric,
    this.biometricIcon = Icons.fingerprint,
  });

  final ValueChanged<String> onCompleted;
  final String? error;
  final bool enabled;

  /// Khác null thì hiện phím sinh trắc học ở góc trái dưới.
  final VoidCallback? onBiometric;
  final IconData biometricIcon;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  String _pin = '';
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(PinPad old) {
    super.didUpdateWidget(old);
    if (widget.error != null && widget.error != old.error) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _press(String digit) {
    if (!widget.enabled || _pin.length >= kPinLength) return;
    setState(() => _pin += digit);
    if (_pin.length == kPinLength) {
      final pin = _pin;
      setState(() => _pin = '');
      widget.onCompleted(pin);
    }
  }

  void _backspace() {
    if (!widget.enabled || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) {
            final t = _shake.value;
            final dx = (1 - t) * 12 * ((t * 8).floor().isEven ? 1 : -1);
            return Transform.translate(
              offset: Offset(_shake.isAnimating ? dx : 0, 0),
              child: child,
            );
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < kPinLength; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length
                        ? scheme.primary
                        : scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 40,
          child: Center(
            child: widget.error == null
                ? null
                : Text(
                    widget.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final d in row) _digit(d)],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _key(
              key: const Key('pin_biometric'),
              onTap: widget.onBiometric,
              child: widget.onBiometric == null
                  ? null
                  : Icon(widget.biometricIcon, size: 30, color: scheme.primary),
              filled: false,
            ),
            _digit('0'),
            _key(
              key: const Key('pin_backspace'),
              onTap: _backspace,
              child: Icon(Icons.backspace_outlined, color: scheme.onSurface),
              filled: false,
            ),
          ],
        ),
      ],
    );
  }

  Widget _digit(String d) => _key(
        key: Key('pin_key_$d'),
        onTap: () => _press(d),
        child: Text(
          d,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
        ),
      );

  Widget _key({
    required Key key,
    required VoidCallback? onTap,
    required Widget? child,
    bool filled = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: 72,
        height: 72,
        child: child == null
            ? null
            : Material(
                key: key,
                color: filled
                    ? scheme.surfaceContainerHighest.withValues(alpha: 0.7)
                    : Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: widget.enabled ? onTap : null,
                  child: Center(child: child),
                ),
              ),
      ),
    );
  }
}
