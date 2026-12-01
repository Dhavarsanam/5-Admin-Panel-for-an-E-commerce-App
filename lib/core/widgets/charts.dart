import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

TextPainter _tp(String text, TextStyle style) =>
    TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();

Path _smoothPath(List<Offset> pts) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length; i++) {
    final p0 = pts[i - 1];
    final p1 = pts[i];
    final mx = (p0.dx + p1.dx) / 2;
    path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
  }
  return path;
}

// ═══════════════════════════════ Area chart ═══════════════════════════════

/// Smooth gradient area chart with a reveal animation, glow line and a
/// scrubbable crosshair tooltip.
class AreaChart extends StatefulWidget {
  const AreaChart({
    super.key,
    required this.values,
    required this.labels,
    required this.format,
    this.colors = const [AppColors.primary, AppColors.secondary],
    this.height = 210,
    this.compare,
  });

  final List<double> values;
  final List<String> labels;
  final String Function(double) format;
  final List<Color> colors;
  final double height;

  /// Optional ghost series (e.g. previous period).
  final List<double>? compare;

  @override
  State<AreaChart> createState() => _AreaChartState();
}

class _AreaChartState extends State<AreaChart> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
  int? _touch;

  @override
  void didUpdateWidget(covariant AreaChart old) {
    super.didUpdateWidget(old);
    if (old.values.length != widget.values.length) {
      _touch = null;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _scrub(Offset local, double width) {
    final n = widget.values.length;
    if (n < 2) return;
    final i = ((local.dx / width) * (n - 1)).round().clamp(0, n - 1);
    if (i != _touch) {
      HapticFeedback.selectionClick();
      setState(() => _touch = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return GestureDetector(
        onTapDown: (d) => _scrub(d.localPosition, w),
        onHorizontalDragStart: (d) => _scrub(d.localPosition, w),
        onHorizontalDragUpdate: (d) => _scrub(d.localPosition, w),
        onHorizontalDragEnd: (_) => setState(() => _touch = null),
        onTapUp: (_) => Future.delayed(const Duration(milliseconds: 1400), () {
          if (mounted) setState(() => _touch = null);
        }),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            size: Size(w, widget.height),
            painter: _AreaPainter(
              values: widget.values,
              compare: widget.compare,
              labels: widget.labels,
              progress: Curves.easeInOutCubic.transform(_c.value),
              touch: _touch,
              colors: widget.colors,
              format: widget.format,
            ),
          ),
        ),
      );
    });
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter({
    required this.values,
    required this.labels,
    required this.progress,
    required this.touch,
    required this.colors,
    required this.format,
    this.compare,
  });

  final List<double> values;
  final List<double>? compare;
  final List<String> labels;
  final double progress;
  final int? touch;
  final List<Color> colors;
  final String Function(double) format;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    const top = 30.0, bottom = 24.0;
    final h = size.height - top - bottom;
    final all = [...values, ...?compare];
    final maxV = all.reduce(math.max) * 1.08;
    final minV = all.reduce(math.min) * 0.82;
    final range = (maxV - minV) == 0 ? 1 : maxV - minV;

    Offset pt(int i, double v, int n) => Offset(size.width * i / (n - 1), top + h * (1 - (v - minV) / range));

    // Grid
    final grid = Paint()
      ..color = AppColors.overlay.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    for (var g = 0; g <= 3; g++) {
      final y = top + h * g / 3;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), grid);
      }
    }

    final pts = [for (var i = 0; i < values.length; i++) pt(i, values[i], values.length)];
    final line = _smoothPath(pts);

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    if (compare != null && compare!.length >= 2) {
      final cp = [for (var i = 0; i < compare!.length; i++) pt(i, compare![i], compare!.length)];
      canvas.drawPath(
        _smoothPath(cp),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = AppColors.overlay.withValues(alpha: 0.18),
      );
    }

    final fill = Path.from(line)
      ..lineTo(pts.last.dx, top + h)
      ..lineTo(pts.first.dx, top + h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.first.withValues(alpha: 0.42), colors.last.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, top, size.width, h)),
    );
    final lineShader = LinearGradient(colors: colors).createShader(Offset.zero & size);
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..shader = lineShader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
        ..color = Colors.white.withValues(alpha: 0.6),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = lineShader,
    );
    canvas.restore();

    // Leading dot
    final headIndex = ((values.length - 1) * progress).floor().clamp(0, values.length - 1);
    if (touch == null) {
      final head = pts[headIndex];
      canvas.drawCircle(head, 10, Paint()..color = colors.last.withValues(alpha: 0.25));
      canvas.drawCircle(head, 5, Paint()..color = Colors.white);
    }

    // X labels
    final step = math.max(1, (labels.length / 6).ceil());
    for (var i = 0; i < labels.length; i += step) {
      final tp = _tp(labels[i], AppText.caption.copyWith(fontSize: 10));
      final x = (size.width * i / (labels.length - 1) - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(x, size.height - tp.height));
    }

    // Crosshair tooltip
    if (touch != null) {
      final p = pts[touch!];
      canvas.drawLine(
        Offset(p.dx, top - 6),
        Offset(p.dx, top + h),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.overlay.withValues(alpha: 0.0), AppColors.overlay.withValues(alpha: 0.5), AppColors.overlay.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(p.dx, top, 1, h))
          ..strokeWidth = 1.4,
      );
      canvas.drawCircle(p, 14, Paint()..color = colors.last.withValues(alpha: 0.22));
      canvas.drawCircle(p, 7, Paint()..color = Colors.white);
      canvas.drawCircle(p, 4, Paint()..color = colors.first);

      final value = _tp(format(values[touch!]), const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13));
      final label = _tp(labels[touch!], const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 10));
      final bw = math.max(value.width, label.width) + 22;
      const bh = 44.0;
      final bx = (p.dx - bw / 2).clamp(0.0, size.width - bw);
      final by = math.max(0.0, p.dy - bh - 18);
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, bw, bh), const Radius.circular(14));
      canvas.drawRRect(rect.shift(const Offset(0, 6)), Paint()..color = Colors.black.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.drawRRect(rect, Paint()..shader = LinearGradient(colors: colors).createShader(rect.outerRect));
      value.paint(canvas, Offset(bx + 11, by + 7));
      label.paint(canvas, Offset(bx + 11, by + 7 + value.height + 1));
    }
  }

  @override
  bool shouldRepaint(covariant _AreaPainter old) =>
      old.progress != progress || old.touch != touch || old.values != values;
}

// ═══════════════════════════════ Donut chart ═══════════════════════════════

class DonutSegment {
  const DonutSegment(this.label, this.value, this.color);
  final String label;
  final double value;
  final Color color;
}

class DonutChart extends StatefulWidget {
  const DonutChart({super.key, required this.segments, this.size = 176, this.thickness = 20, required this.centerTitle, required this.centerValue, this.onSelect});
  final List<DonutSegment> segments;
  final double size;
  final double thickness;
  final String centerTitle;
  final String centerValue;
  final ValueChanged<int?>? onSelect;

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();
  int? _sel;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap(Offset local) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final d = local - center;
    final r = d.distance;
    if (r < widget.size / 2 - widget.thickness * 2 || r > widget.size / 2 + 6) {
      setState(() => _sel = null);
      widget.onSelect?.call(null);
      return;
    }
    var angle = math.atan2(d.dy, d.dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    final total = widget.segments.fold<double>(0, (s, e) => s + e.value);
    var acc = 0.0;
    for (var i = 0; i < widget.segments.length; i++) {
      acc += widget.segments[i].value / total * 2 * math.pi;
      if (angle <= acc) {
        HapticFeedback.selectionClick();
        setState(() => _sel = _sel == i ? null : i);
        widget.onSelect?.call(_sel);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.segments.fold<double>(0, (s, e) => s + e.value);
    final sel = _sel;
    return GestureDetector(
      onTapDown: (d) => _tap(d.localPosition),
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                size: Size.square(widget.size),
                painter: _DonutPainter(
                  segments: widget.segments,
                  progress: Curves.easeOutQuart.transform(_c.value),
                  thickness: widget.thickness,
                  selected: sel,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
              child: Column(
                key: ValueKey(sel),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(sel == null ? widget.centerTitle : widget.segments[sel].label, style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(
                    sel == null ? widget.centerValue : '${(widget.segments[sel].value / total * 100).toStringAsFixed(1)}%',
                    style: AppText.h2.copyWith(color: sel == null ? AppColors.textPrimary : widget.segments[sel].color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.segments, required this.progress, required this.thickness, this.selected});
  final List<DonutSegment> segments;
  final double progress;
  final double thickness;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - thickness / 2 - 6;
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = AppColors.overlay.withValues(alpha: 0.04));
    final gap = (thickness / radius) + 0.05;
    var start = -math.pi / 2;
    for (var i = 0; i < segments.length; i++) {
      final full = segments[i].value / total * 2 * math.pi;
      final sweep = math.max(0.0, full * progress - gap);
      final isSel = selected == i;
      final dim = selected != null && !isSel;
      final r = isSel ? radius + 4 : radius;
      final rect = Rect.fromCircle(center: center, radius: r);
      final color = segments[i].color.withValues(alpha: dim ? 0.35 : 1);
      if (isSel) {
        canvas.drawArc(rect, start + gap / 2, sweep, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 10
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      }
      canvas.drawArc(rect, start + gap / 2, sweep, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSel ? thickness + 6 : thickness
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + full + 0.001,
          colors: [color, Color.lerp(color, Colors.white, 0.25)!],
          transform: const GradientRotation(0),
        ).createShader(rect));
      start += full * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.progress != progress || old.selected != selected;
}

// ═══════════════════════════════ Bar chart ═══════════════════════════════

class BarChart extends StatefulWidget {
  const BarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.format,
    this.colors = const [AppColors.secondary, AppColors.primary],
    this.height = 170,
    this.highlight,
  });

  final List<double> values;
  final List<String> labels;
  final String Function(double) format;
  final List<Color> colors;
  final double height;
  final int? highlight;

  @override
  State<BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<BarChart> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  int? _sel;

  @override
  void initState() {
    super.initState();
    _sel = widget.highlight;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxV = widget.values.reduce(math.max);
    final n = widget.values.length;
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < n; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _sel = i);
                  },
                  child: _bar(i, maxV, n),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bar(int i, double maxV, int n) {
    final start = (i / n) * 0.45;
    final t = Curves.easeOutBack.transform(((_c.value - start) / 0.55).clamp(0.0, 1.0));
    final sel = _sel == i;
    final frac = (widget.values[i] / maxV) * t;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        AnimatedOpacity(
          opacity: sel ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(color: AppColors.textPrimary, borderRadius: BorderRadius.circular(8)),
              child: Text(widget.format(widget.values[i]), style: TextStyle(color: AppColors.bg, fontSize: 10, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: frac.clamp(0.02, 1.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: EdgeInsets.symmetric(horizontal: n > 10 ? 2.5 : 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: sel
                        ? widget.colors
                        : [widget.colors.first.withValues(alpha: 0.42), widget.colors.last.withValues(alpha: 0.12)],
                  ),
                  boxShadow: sel ? [BoxShadow(color: widget.colors.first.withValues(alpha: 0.55), blurRadius: 16, spreadRadius: -2)] : null,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(widget.labels[i],
            style: AppText.caption.copyWith(fontSize: 10, color: sel ? AppColors.textPrimary : AppColors.textMuted, fontWeight: sel ? FontWeight.w800 : FontWeight.w500)),
      ],
    );
  }
}

// ═══════════════════════════════ Sparkline ═══════════════════════════════

class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.color = AppColors.secondary, this.height = 36, this.fill = true});
  final List<double> values;
  final Color color;
  final double height;
  final bool fill;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => CustomPaint(
          size: Size(double.infinity, height),
          painter: _SparkPainter(values, color, t, fill),
        ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.t, this.fill);
  final List<double> values;
  final Color color;
  final double t;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.reduce(math.max), minV = values.reduce(math.min);
    final r = maxV - minV == 0 ? 1 : maxV - minV;
    final pts = [
      for (var i = 0; i < values.length; i++)
        Offset(size.width * i / (values.length - 1), 3 + (size.height - 6) * (1 - (values[i] - minV) / r)),
    ];
    final line = _smoothPath(pts);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
    if (fill) {
      final area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)]).createShader(Offset.zero & size));
    }
    canvas.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.t != t || old.values != values;
}

// ═══════════════════════════════ Ring progress ═══════════════════════════════

class RingProgress extends StatelessWidget {
  const RingProgress({super.key, required this.value, this.size = 120, this.thickness = 12, this.colors = const [AppColors.primary, AppColors.secondary, AppColors.success], this.child});
  final double value;
  final double size;
  final double thickness;
  final List<Color> colors;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 1800),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(v, thickness, colors),
            child: Center(child: child),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.thickness, this.colors);
  final double v;
  final double thickness;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - thickness / 2;
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = AppColors.overlay.withValues(alpha: 0.06));
    if (v <= 0) return;
    final rect = Rect.fromCircle(center: c, radius: r);
    final shader = SweepGradient(colors: [...colors, colors.first], transform: const GradientRotation(-math.pi / 2)).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * v, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness + 6
      ..strokeCap = StrokeCap.round
      ..shader = shader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * v, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..shader = shader);
    final a = -math.pi / 2 + 2 * math.pi * v;
    canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, thickness * 0.32, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v;
}

// ═══════════════════════════════ Heatmap ═══════════════════════════════

class Heatmap extends StatelessWidget {
  const Heatmap({super.key, required this.data, required this.rowLabels});
  final List<List<double>> data;
  final List<String> rowLabels;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var r = 0; r < data.length; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                SizedBox(width: 30, child: Text(rowLabels[r], style: AppText.caption.copyWith(fontSize: 10))),
                for (var c = 0; c < data[r].length; c++)
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: data[r][c]),
                      duration: Duration(milliseconds: 500 + (r * 24 + c) * 9),
                      curve: Curves.easeOut,
                      builder: (_, v, _) => AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          margin: const EdgeInsets.all(1.2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: Color.lerp(AppColors.primary.withValues(alpha: 0.08), AppColors.secondary, v),
                            boxShadow: v > 0.8 ? [BoxShadow(color: AppColors.secondary.withValues(alpha: 0.5), blurRadius: 6)] : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(left: 30, top: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final l in ['12a', '6a', '12p', '6p', '11p']) Text(l, style: AppText.caption.copyWith(fontSize: 10))],
          ),
        ),
      ],
    );
  }
}
