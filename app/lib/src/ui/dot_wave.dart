import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Voice activity as a dot-matrix glow along the bottom edge of the Jarvis bar
/// (design reference: owner's video 648). Colours come from the plant's world:
/// leaf green, turmeric, kumkum red and sky, not a generic rainbow.
enum WaveMode { idle, listening, thinking, speaking }

class DotWave extends StatefulWidget {
  const DotWave({super.key, required this.mode, this.height = 36});
  final WaveMode mode;
  final double height;

  @override
  State<DotWave> createState() => _DotWaveState();
}

class _DotWaveState extends State<DotWave> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(DotWave old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.mode == WaveMode.idle) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _DotPainter(mode: widget.mode, t: still ? 0.25 : _c.value),
          ),
        ),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({required this.mode, required this.t});
  final WaveMode mode;
  final double t;

  static const _palette = [
    Color(0xFF5BD27A), // leaf (bright, for dark panels)
    Color(0xFFE0B23A), // turmeric
    Color(0xFFD9534F), // kumkum
    Color(0xFF4FA3D9), // sky
    Color(0xFF5BD27A),
  ];

  Color _colorAt(double x) {
    final p = (x * (_palette.length - 1)).clamp(0.0, _palette.length - 1.001).toDouble();
    final i = p.floor();
    return Color.lerp(_palette[i], _palette[i + 1], p - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 5.0;
    final cols = (size.width / gap).floor();
    final rows = (size.height / gap).floor();
    final paint = Paint();
    final phase = t * math.pi * 2;
    for (var cx = 0; cx < cols; cx++) {
      final x = cx / math.max(1, cols - 1);
      // Wave height 0..1 per column, by mode.
      double h;
      switch (mode) {
        case WaveMode.idle:
          h = 0.22;
        case WaveMode.listening:
          h = 0.35 + 0.3 * math.sin(x * 9 + phase * 2) * math.sin(x * 3.1 - phase);
        case WaveMode.thinking:
          final center = (t * 1.4 - 0.2);
          h = 0.15 + 0.75 * math.exp(-math.pow((x - center) / 0.12, 2));
        case WaveMode.speaking:
          h = 0.25 + 0.55 * math.exp(-math.pow((x - 0.5) / 0.28, 2)) * (0.7 + 0.3 * math.sin(phase * 3));
      }
      h = h.clamp(0.05, 1.0);
      final color = _colorAt((x + (mode == WaveMode.idle ? 0 : t * 0.3)) % 1.0);
      for (var ry = 0; ry < rows; ry++) {
        final fromBottom = ry / math.max(1, rows - 1); // 0 = bottom row
        if (fromBottom > h) continue;
        final a = (1 - fromBottom / h) * (mode == WaveMode.idle ? 0.6 : 1.0);
        paint.color = color.withValues(alpha: a.clamp(0.0, 1.0));
        canvas.drawCircle(Offset(cx * gap + gap / 2, size.height - ry * gap - gap / 2), 1.6, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.t != t || old.mode != mode;
}
