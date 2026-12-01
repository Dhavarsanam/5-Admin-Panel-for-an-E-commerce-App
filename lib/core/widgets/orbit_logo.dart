import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 3D brand mark: a glowing core sphere wrapped in three gyroscope rings
/// rotating on independent axes, each carrying a comet with a fading trail.
class OrbitLogo extends StatefulWidget {
  const OrbitLogo({super.key, this.size = 150, this.icon = Icons.blur_on_rounded});
  final double size;
  final IconData icon;

  @override
  State<OrbitLogo> createState() => _OrbitLogoState();
}

class _OrbitLogoState extends State<OrbitLogo> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    const ringColors = [AppColors.secondary, AppColors.accent, AppColors.primary];
    return SizedBox.square(
      dimension: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 2 * math.pi;
          final breathe = 1 + math.sin(t * 3) * 0.035;
          Widget ring(int i, {required bool front}) {
            final m = Matrix4.identity()
              ..setEntry(3, 2, 0.0022)
              ..rotateX(1.15 + i * 0.32)
              ..rotateY(t + i * 2.09)
              ..rotateZ(t * 0.6 + i * 1.3);
            return Transform(
              alignment: Alignment.center,
              transform: m,
              child: CustomPaint(
                size: Size.square(s * 0.86),
                painter: _RingPainter(color: ringColors[i], head: t * 2.4 + i * 2, front: front),
              ),
            );
          }

          return Stack(
            alignment: Alignment.center,
            children: [
              // Halo
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.primary.withValues(alpha: 0.5),
                    AppColors.secondary.withValues(alpha: 0.12),
                    Colors.transparent,
                  ], stops: const [0, 0.5, 1]),
                ),
              ),
              for (var i = 0; i < 3; i++) ring(i, front: false),
              // Core sphere with specular highlight
              Transform.scale(
                scale: breathe,
                child: Container(
                  width: s * 0.4,
                  height: s * 0.4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.4, -0.45),
                      radius: 1.0,
                      colors: [Colors.white, Color(0xFF9FE9FF), AppColors.secondary, AppColors.primary, Color(0xFF2A1880)],
                      stops: [0, 0.12, 0.35, 0.7, 1],
                    ),
                    boxShadow: [
                      BoxShadow(color: AppColors.secondary.withValues(alpha: 0.6), blurRadius: 30),
                      BoxShadow(color: AppColors.primary.withValues(alpha: 0.7), blurRadius: 60, spreadRadius: 4),
                    ],
                  ),
                  child: Icon(widget.icon, color: Colors.white.withValues(alpha: 0.9), size: s * 0.2),
                ),
              ),
              for (var i = 0; i < 3; i++) ring(i, front: true),
            ],
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.color, required this.head, required this.front});
  final Color color;
  final double head;
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    // Back pass draws the full faint ring; front pass draws only the comet.
    if (!front) {
      canvas.drawCircle(c, r, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: 0.35));
      return;
    }
    const trail = 2.2;
    canvas.drawArc(rect, head - trail, trail, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: trail,
        colors: [color.withValues(alpha: 0), color],
        transform: GradientRotation(head - trail),
      ).createShader(rect));
    final p = c + Offset(math.cos(head), math.sin(head)) * r;
    canvas.drawCircle(p, 7, Paint()..color = color.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawCircle(p, 3.4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.head != head;
}
