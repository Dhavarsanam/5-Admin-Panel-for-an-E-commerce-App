import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// ═══════════════════════════════ Aurora background ═══════════════════════════════

/// Slowly drifting, glowing color fields over a subtle dot grid.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child, this.intensity = 1});
  final Widget child;
  final double intensity;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 26))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _AuroraPainter(_c, widget.intensity * AppColors.palette.auroraStrength)),
          ),
        ),
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _DotGridPainter(AppColors.overlay)))),
        widget.child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.anim, this.intensity) : super(repaint: anim);
  final Animation<double> anim;
  final double intensity;

  static const _blobs = [
    (AppColors.primary, 0.75, 0.0, 1.0, 1.0),
    (AppColors.secondary, 0.6, 2.1, -1.0, 2.0),
    (AppColors.accent, 0.55, 4.2, 2.0, -1.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.bg);
    final t = anim.value * 2 * math.pi;
    for (final (color, r, phase, sx, sy) in _blobs) {
      final center = Offset(
        size.width * (0.5 + 0.42 * math.sin(t * sx + phase)),
        size.height * (0.3 + 0.28 * math.cos(t * sy + phase)),
      );
      final radius = size.longestSide * r * 0.55;
      final paint = Paint()
        ..shader = RadialGradient(colors: [
          color.withValues(alpha: 0.26 * intensity),
          color.withValues(alpha: 0.08 * intensity),
          color.withValues(alpha: 0),
        ], stops: const [0, .45, 1])
            .createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
    // Bottom vignette to seat floating chrome.
    final vignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.bg.withValues(alpha: 0), AppColors.bg.withValues(alpha: 0.85)],
        stops: const [0.55, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.intensity != intensity;
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withValues(alpha: AppColors.isDark ? 0.035 : 0.06);
    const gap = 26.0;
    for (double y = gap / 2; y < size.height; y += gap) {
      for (double x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.9, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter old) => old.color != color;
}

// ═══════════════════════════════ Glass surface ═══════════════════════════════

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.blur = false,
    this.gradient,
    this.borderColor,
    this.onTap,
    this.glow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool blur;
  final Gradient? gradient;
  final Color? borderColor;
  final VoidCallback? onTap;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.glassTop, AppColors.glassBottom],
            ),
        border: Border.all(color: borderColor ?? AppColors.stroke),
      ),
      child: child,
    );
    Widget w = ClipRRect(
      borderRadius: br,
      child: blur ? BackdropFilter(filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22), child: content) : content,
    );
    if (glow != null) {
      w = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: br,
          boxShadow: [BoxShadow(color: glow!.withValues(alpha: 0.28), blurRadius: 32, spreadRadius: -6, offset: const Offset(0, 14))],
        ),
        child: w,
      );
    } else if (!AppColors.isDark) {
      // On white, cards lift off the page with a soft shadow instead of glow.
      w = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: br,
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 24, spreadRadius: -4, offset: const Offset(0, 10))],
        ),
        child: w,
      );
    }
    if (onTap != null) w = Pressable(onTap: onTap, child: w);
    return w;
  }
}

// ═══════════════════════════════ Press feedback ═══════════════════════════════

class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress, this.scale = 0.965});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ═══════════════════════════════ 3D tilt card ═══════════════════════════════

/// Perspective card that tilts toward the finger, with a moving specular
/// glare, a parallax shadow, an elastic spring-back and an idle "float".
class TiltCard extends StatefulWidget {
  const TiltCard({
    super.key,
    required this.child,
    this.maxTilt = 0.22,
    this.radius = 28,
    this.glare = true,
    this.ambient = true,
    this.shadowColor = AppColors.primary,
  });

  final Widget child;
  final double maxTilt;
  final double radius;
  final bool glare;
  final bool ambient;
  final Color shadowColor;

  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard> with TickerProviderStateMixin {
  Offset _tilt = Offset.zero;
  Offset _glare = const Offset(0.3, 0.2);
  bool _touching = false;
  late final _spring = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..addListener(() => setState(() => _tilt = _springAnim?.value ?? Offset.zero));
  late final _idle = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  Animation<Offset>? _springAnim;

  @override
  void initState() {
    super.initState();
    if (widget.ambient) _idle.repeat();
  }

  @override
  void dispose() {
    _spring.dispose();
    _idle.dispose();
    super.dispose();
  }

  void _track(Offset local) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final s = box.size;
    final nx = (local.dx / s.width).clamp(0.0, 1.0);
    final ny = (local.dy / s.height).clamp(0.0, 1.0);
    _spring.stop();
    setState(() {
      _touching = true;
      _tilt = Offset(nx * 2 - 1, ny * 2 - 1);
      _glare = Offset(nx, ny);
    });
  }

  void _release() {
    _touching = false;
    _springAnim = Tween(begin: _tilt, end: Offset.zero)
        .animate(CurvedAnimation(parent: _spring, curve: Curves.elasticOut));
    _spring.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (e) => _track(e.localPosition),
      onPointerMove: (e) => _track(e.localPosition),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: MouseRegion(
        onHover: (e) => _track(e.localPosition),
        onExit: (_) => _release(),
        child: AnimatedBuilder(
          animation: _idle,
          builder: (context, child) {
            final a = _idle.value * 2 * math.pi;
            final ambient = widget.ambient && !_touching ? Offset(math.sin(a) * 0.22, math.cos(a) * 0.16) : Offset.zero;
            final t = _tilt + ambient;
            final m = Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateX(-t.dy * widget.maxTilt)
              ..rotateY(t.dx * widget.maxTilt);
            final gx = _touching ? _glare.dx : 0.5 + ambient.dx;
            final gy = _touching ? _glare.dy : 0.3 + ambient.dy;
            return Transform(
              alignment: Alignment.center,
              transform: m,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  boxShadow: [
                    BoxShadow(
                      color: widget.shadowColor.withValues(alpha: 0.38),
                      blurRadius: 44,
                      spreadRadius: -10,
                      offset: Offset(-t.dx * 16, 24 - t.dy * 12),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    child!,
                    if (widget.glare)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(widget.radius),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment(gx * 2 - 1, gy * 2 - 1),
                                  radius: 1.1,
                                  colors: [
                                    Colors.white.withValues(alpha: _touching ? 0.26 : 0.14),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

// ═══════════════════════════════ Flip card ═══════════════════════════════

class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.front, required this.back, this.onFlip});
  final Widget front;
  final Widget back;
  final ValueChanged<bool>? onFlip;

  @override
  State<FlipCard> createState() => FlipCardState();
}

class FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  late final _anim = CurvedAnimation(parent: _c, curve: Curves.easeInOutBack);

  void flip() {
    HapticFeedback.lightImpact();
    if (_c.status == AnimationStatus.completed || _c.status == AnimationStatus.forward) {
      _c.reverse();
      widget.onFlip?.call(false);
    } else {
      _c.forward();
      widget.onFlip?.call(true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: flip,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final angle = _anim.value * math.pi;
          final showBack = angle > math.pi / 2;
          final lift = math.sin(_anim.value.clamp(0.0, 1.0) * math.pi);
          final m = Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(angle);
          return Transform.scale(
            scale: 1 - lift * 0.06,
            child: Transform(
              alignment: Alignment.center,
              transform: m,
              child: showBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: widget.back,
                    )
                  : widget.front,
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════ Entry animation ═══════════════════════════════

/// Fade + rise + settle, staggered by [index].
class Entry extends StatefulWidget {
  const Entry({
    super.key,
    required this.child,
    this.index = 0,
    this.step = 70,
    this.offset = const Offset(0, 26),
    this.duration = const Duration(milliseconds: 700),
    this.scale = 0.96,
  });

  final Widget child;
  final int index;
  final int step;
  final Offset offset;
  final Duration duration;
  final double scale;

  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: 30 + math.min(widget.index, 12) * widget.step), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_c.value);
        final s = Curves.easeOutBack.transform(_c.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: widget.offset * (1 - t),
            child: Transform.scale(scale: widget.scale + (1 - widget.scale) * s, child: child),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════ Shake ═══════════════════════════════

class Shake extends StatefulWidget {
  const Shake({super.key, required this.child});
  final Widget child;
  @override
  State<Shake> createState() => ShakeState();
}

class ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  void shake() {
    HapticFeedback.heavyImpact();
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final dx = math.sin(_c.value * math.pi * 6) * 12 * (1 - _c.value);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
      );
}

// ═══════════════════════════════ Animated numbers ═══════════════════════════════

class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = const Duration(milliseconds: 1500),
  });

  final double value;
  final String Function(double) format;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (_, v, _) => Text(format(v), style: style ?? AppText.number, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
    );
  }
}

// ═══════════════════════════════ Shimmer skeleton ═══════════════════════════════

class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) {
            final x = _c.value * 3 - 1;
            return LinearGradient(
              begin: Alignment(x - 1, -0.3),
              end: Alignment(x + 1, 0.3),
              colors: [
                AppColors.overlay.withValues(alpha: 0.05),
                AppColors.overlay.withValues(alpha: 0.16),
                AppColors.overlay.withValues(alpha: 0.05),
              ],
            ).createShader(rect);
          },
          child: child,
        ),
      );
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 18});
  final double? width;
  final double height;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: AppColors.overlay.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(radius)),
      );
}

// ═══════════════════════════════ Gradient text & icons ═══════════════════════════════

class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, required this.style, this.gradient = AppColors.primaryGradient, this.textAlign});
  final String text;
  final TextStyle style;
  final Gradient gradient;
  final TextAlign? textAlign;
  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => gradient.createShader(Offset.zero & r.size),
        child: Text(text, style: style, textAlign: textAlign),
      );
}

/// Squircle with gradient fill, inner highlight and glow — used for icons.
class GlowIcon extends StatelessWidget {
  const GlowIcon({super.key, required this.icon, required this.colors, this.size = 44, this.iconSize});
  final IconData icon;
  final List<Color> colors;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.45), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -4)],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size * 0.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(size * 0.34)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Icon(icon, color: Colors.white, size: iconSize ?? size * 0.5),
        ],
      ),
    );
  }
}

/// Soft tinted circle icon.
class TintIcon extends StatelessWidget {
  const TintIcon({super.key, required this.icon, required this.color, this.size = 40});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(size * 0.32),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: color, size: size * 0.5),
      );
}

// ═══════════════════════════════ Pulse dot ═══════════════════════════════

class PulseDot extends StatefulWidget {
  const PulseDot({super.key, this.color = AppColors.success, this.size = 8});
  final Color color;
  final double size;
  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.6,
      height: s * 2.6,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: s + s * 1.6 * _c.value,
              height: s + s * 1.6 * _c.value,
              decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withValues(alpha: 0.45 * (1 - _c.value))),
            ),
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                boxShadow: [BoxShadow(color: widget.color, blurRadius: 8)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
