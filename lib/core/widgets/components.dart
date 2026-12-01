import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'effects.dart';
import 'net_image.dart';

// ═══════════════════════════════ Routes & sheets ═══════════════════════════════

/// Depth transition: incoming page rises from slightly behind with a 3D swing.
Route<T> depthRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 620),
    reverseTransitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, anim, secondary, child) {
      final a = CurvedAnimation(parent: anim, curve: Curves.easeOutQuint, reverseCurve: Curves.easeInCubic);
      return AnimatedBuilder(
        animation: a,
        child: child,
        builder: (context, child) {
          final t = a.value;
          final m = Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..rotateX((1 - t) * 0.12);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1 - t) * 60),
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: m,
                child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
              ),
            ),
          );
        },
      );
    },
  );
}

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 900),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween(begin: 1.06, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );

Future<T?> showGlassSheet<T>(BuildContext context, {required WidgetBuilder builder, bool scrollable = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.surfaceHigh.withValues(alpha: 0.92), AppColors.bgElevated.withValues(alpha: 0.96)],
              ),
              border: Border(top: BorderSide(color: AppColors.strokeStrong)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(width: 42, height: 5, decoration: BoxDecoration(color: AppColors.strokeStrong, borderRadius: BorderRadius.circular(3))),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showToast(BuildContext context, String message, {IconData icon = Icons.check_circle_rounded, Color color = AppColors.success, SnackBarAction? action}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    duration: const Duration(milliseconds: 2800),
    action: action,
    content: Row(
      children: [
        TintIcon(icon: icon, color: color, size: 32),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: AppText.body.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600))),
      ],
    ),
  ));
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String confirm = 'Confirm', Color color = AppColors.danger, IconData icon = Icons.delete_forever_rounded}) async {
  final res = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.6),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (ctx, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Material(
          color: Colors.transparent,
          child: GlassCard(
            blur: true,
            radius: 30,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlowIcon(icon: icon, colors: [color, color.withValues(alpha: 0.6)], size: 60),
                const SizedBox(height: 18),
                Text(title, style: AppText.h2, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(message, style: AppText.body, textAlign: TextAlign.center),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(child: GhostButton(label: 'Cancel', onTap: () => Navigator.pop(ctx, false))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GradientButton(
                        label: confirm,
                        height: 50,
                        showSuccess: false,
                        colors: [color, color.withValues(alpha: 0.7)],
                        onPressed: () => Navigator.pop(ctx, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, anim, _, child) {
      final a = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
      return FadeTransition(opacity: anim, child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: child));
    },
  );
  return res ?? false;
}

// ═══════════════════════════════ Buttons ═══════════════════════════════

enum _BtnState { idle, loading, success }

/// Gradient CTA with a looping shine sweep that morphs into a spinner and
/// then a check mark while its async action runs.
class GradientButton extends StatefulWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.colors = const [AppColors.primary, AppColors.secondary],
    this.height = 58,
    this.showSuccess = true,
  });

  final String label;
  final IconData? icon;
  final FutureOr<void> Function()? onPressed;
  final List<Color> colors;
  final double height;
  final bool showSuccess;

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> with SingleTickerProviderStateMixin {
  var _state = _BtnState.idle;
  bool _down = false;
  late final _shine = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (_state != _BtnState.idle || widget.onPressed == null) return;
    HapticFeedback.mediumImpact();
    final result = widget.onPressed!();
    if (result is! Future) return;
    setState(() => _state = _BtnState.loading);
    try {
      await result;
      if (!mounted) return;
      if (widget.showSuccess) {
        HapticFeedback.lightImpact();
        setState(() => _state = _BtnState.success);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      }
    } catch (_) {
      // Caller surfaces the error; we just reset.
    } finally {
      if (mounted) setState(() => _state = _BtnState.idle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final h = widget.height;
    final colors = _state == _BtnState.success ? const [AppColors.success, Color(0xFF00B4DB)] : widget.colors;
    return LayoutBuilder(builder: (context, c) {
      final w = _state == _BtnState.idle ? c.maxWidth : h;
      return Center(
        child: GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          onTap: _run,
          child: AnimatedScale(
            scale: _down ? 0.96 : 1,
            duration: const Duration(milliseconds: 150),
            child: AnimatedOpacity(
              opacity: enabled ? 1 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeInOutCubic,
                width: w,
                height: h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(h / 2),
                  gradient: LinearGradient(colors: colors),
                  boxShadow: [
                    BoxShadow(color: colors.first.withValues(alpha: 0.5), blurRadius: 26, offset: const Offset(0, 12), spreadRadius: -6),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(h / 2),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_state == _BtnState.idle)
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _shine,
                            builder: (context, _) {
                              final x = _shine.value * 4 - 1.5;
                              return DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment(x - 0.4, -1),
                                    end: Alignment(x + 0.4, 1),
                                    colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.32), Colors.white.withValues(alpha: 0)],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: child)),
                        child: switch (_state) {
                          _BtnState.loading => const SizedBox(
                              key: ValueKey('l'),
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                            ),
                          _BtnState.success => const Icon(Icons.check_rounded, key: ValueKey('s'), color: Colors.white, size: 30),
                          _BtnState.idle => FittedBox(
                              key: const ValueKey('i'),
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 18),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (widget.icon != null) ...[
                                      Icon(widget.icon, color: Colors.white, size: 20),
                                      const SizedBox(width: 10),
                                    ],
                                    Text(widget.label,
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.2)),
                                  ],
                                ),
                              ),
                            ),
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, this.onTap, this.icon, this.color, this.height = 50});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.textPrimary;
    return Pressable(
        onTap: onTap,
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: color), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14))),
            ],
          ),
        ),
      );
  }
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, this.onTap, this.badge = 0, this.size = 44, this.color});
  final IconData icon;
  final VoidCallback? onTap;
  final int badge;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        scale: 0.9,
        child: SizedBox(
          width: size + 6,
          height: size + 6,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.overlay.withValues(alpha: 0.06),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Icon(icon, size: size * 0.46, color: color ?? AppColors.textPrimary),
              ),
              if (badge > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(badge),
                    tween: Tween(begin: 0.4, end: 1),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.elasticOut,
                    builder: (_, s, child) => Transform.scale(scale: s, child: child),
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.accent, AppColors.danger]),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.bg, width: 2),
                      ),
                      child: Text(badge > 99 ? '99+' : '$badge', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

// ═══════════════════════════════ Chips & badges ═══════════════════════════════

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, this.icon, this.pulse = false, this.dense = false});
  final String label;
  final Color color;
  final IconData? icon;
  final bool pulse;
  final bool dense;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 4 : 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pulse)
              PulseDot(color: color, size: 6)
            else if (icon != null)
              Icon(icon, size: dense ? 12 : 14, color: color)
            else
              Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            SizedBox(width: pulse ? 2 : 6),
            Text(label, style: TextStyle(color: color, fontSize: dense ? 11 : 12, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class DeltaBadge extends StatelessWidget {
  const DeltaBadge(this.value, {super.key, this.onDark = false});
  final double value;
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final up = value >= 0;
    final c = onDark ? Colors.white : (up ? AppColors.success : AppColors.danger);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: onDark ? 0.2 : 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 14, color: c),
        const SizedBox(width: 4),
        Text('${up ? '+' : ''}${value.toStringAsFixed(1)}%', style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

/// Horizontally scrolling filter pills with a gradient active state.
class FilterPills<T> extends StatelessWidget {
  const FilterPills({super.key, required this.items, required this.selected, required this.onChanged, required this.labelOf, this.countOf, this.colorOf});
  final List<T> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T) labelOf;
  final int Function(T)? countOf;
  final Color Function(T)? colorOf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final item = items[i];
          final active = item == selected;
          final accent = colorOf?.call(item);
          return Pressable(
            onTap: () => onChanged(item),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(21),
                gradient: active
                    ? LinearGradient(colors: accent != null ? [accent, accent.withValues(alpha: 0.65)] : const [AppColors.primary, AppColors.secondary])
                    : null,
                color: active ? null : AppColors.overlay.withValues(alpha: 0.05),
                border: Border.all(color: active ? Colors.transparent : AppColors.stroke),
                boxShadow: active
                    ? [BoxShadow(color: (accent ?? AppColors.primary).withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6), spreadRadius: -4)]
                    : null,
              ),
              child: Row(
                children: [
                  Text(labelOf(item),
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: active ? Colors.white : AppColors.textSecondary)),
                  if (countOf != null) ...[
                    const SizedBox(width: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: active ? Colors.white.withValues(alpha: 0.22) : AppColors.overlay.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${countOf!(item)}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: active ? Colors.white : AppColors.textMuted)),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// iOS-style segmented control with a sliding gradient thumb.
class SegmentedPills extends StatelessWidget {
  const SegmentedPills({super.key, required this.labels, required this.index, required this.onChanged, this.icons, this.height = 44});
  final List<String> labels;
  final List<IconData>? icons;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final n = labels.length;
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.overlay.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            alignment: Alignment(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(height / 2),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.45), blurRadius: 14, spreadRadius: -3)],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(i);
                    },
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: i == index ? Colors.white : AppColors.textSecondary,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icons != null) ...[
                              Icon(icons![i], size: 16, color: i == index ? Colors.white : AppColors.textMuted),
                              const SizedBox(width: 6),
                            ],
                            Flexible(child: Text(labels[i], overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════ Headers ═══════════════════════════════

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.trailing});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
        child: Row(
          children: [
            Expanded(child: Text(title, style: AppText.h2)),
            ?trailing,
            if (action != null)
              Pressable(
                onTap: onAction,
                child: Row(children: [
                  Text(action!, style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w700, fontSize: 13)),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.secondary, size: 18),
                ]),
              ),
          ],
        ),
      );
}

/// Large title that collapses into a frosted pinned bar while scrolling.
class PremiumSliverHeader extends StatelessWidget {
  const PremiumSliverHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.leading});
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
        pinned: true,
        delegate: _HeaderDelegate(
          top: MediaQuery.paddingOf(context).top,
          title: title,
          subtitle: subtitle,
          actions: actions,
          leading: leading,
        ),
      );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({required this.top, required this.title, this.subtitle, required this.actions, this.leading});
  final double top;
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;

  /// Captured so a theme switch forces the header to redraw.
  final bool dark = AppColors.isDark;

  @override
  double get maxExtent => top + 122;
  @override
  double get minExtent => top + 66;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final p = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final titleSize = lerpDouble(31, 19, p)!;
    final content = Container(
      decoration: BoxDecoration(
        color: AppColors.bg.withValues(alpha: 0.62 * p),
        border: Border(bottom: BorderSide(color: AppColors.stroke.withValues(alpha: p * 0.1))),
      ),
      // Buttons carry a 3px inset, so 17px puts their visible edge on the 20px gutter.
      padding: EdgeInsets.fromLTRB(leading != null ? 8 : 20, top, 17, 0),
      child: Stack(
        children: [
          Positioned(
            // Large title lines up with page content (20px); collapsed it sits beside the back button.
            left: leading != null ? lerpDouble(12, 54, p) : 0,
            right: 8 + actions.length * 50.0,
            // Keeps the title's centre level with the 50px buttons (centre 33px from the bottom).
            bottom: lerpDouble(16, 23, p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (subtitle != null)
                  Opacity(
                    opacity: (1 - p * 2.2).clamp(0.0, 1.0),
                    child: SizedBox(
                      height: 22 * (1 - p),
                      child: Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body.copyWith(fontSize: 13)),
                    ),
                  ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display.copyWith(fontSize: titleSize, letterSpacing: lerpDouble(-1.2, -0.4, p)),
                ),
              ],
            ),
          ),
          if (leading != null) Positioned(left: 0, top: lerpDouble(6, 8, p), child: leading!),
          Positioned(
            right: 0,
            bottom: 8,
            child: Row(children: actions),
          ),
        ],
      ),
    );
    if (p < 0.02) return content;
    return ClipRect(
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 20 * p, sigmaY: 20 * p), child: content),
    );
  }

  @override
  bool shouldRebuild(covariant _HeaderDelegate old) =>
      old.title != title || old.subtitle != subtitle || old.actions != actions || old.top != top || old.dark != dark;
}

// ═══════════════════════════════ Avatars & product art ═══════════════════════════════

class GradientAvatar extends StatelessWidget {
  const GradientAvatar({super.key, required this.name, required this.colors, this.size = 44, this.ring = false, this.online, this.imageUrl});
  final String name;
  final List<Color> colors;
  final double size;
  final bool ring;
  final bool? online;

  /// Profile photo; initials on a gradient are shown while loading or offline.
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final initials = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Text(initialsOf(name), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.36)),
    );
    Widget a = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6), spreadRadius: -4)],
      ),
      child: ClipOval(
        child: imageUrl == null ? initials : NetImage(url: imageUrl, width: size, fallback: initials),
      ),
    );
    if (ring) {
      a = Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [...colors, colors.first])),
        child: Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(color: AppColors.bg, shape: BoxShape.circle), child: a),
      );
    }
    if (online == null) return a;
    return Stack(clipBehavior: Clip.none, children: [
      a,
      Positioned(
        right: 0,
        bottom: 0,
        child: Container(
          width: size * 0.28,
          height: size * 0.28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: online! ? AppColors.success : AppColors.textMuted,
            border: Border.all(color: AppColors.bg, width: 2),
          ),
        ),
      ),
    ]);
  }
}

/// Product photo (picked, or loaded from the network and cached). Falls back
/// to generated art — layered gradient, orbit ring, glossy icon.
class ProductArt extends StatelessWidget {
  const ProductArt({super.key, required this.product, this.size = 64, this.radius, this.heroTag, this.iconScale = 0.46});
  final Product product;
  final double size;
  final double? radius;
  final Object? heroTag;
  final double iconScale;

  @override
  Widget build(BuildContext context) => ProductArtRaw(
        icon: product.icon,
        colors: product.colors,
        size: size,
        radius: radius,
        heroTag: heroTag,
        iconScale: iconScale,
        imageUrl: product.imageUrl,
        imageBytes: product.imageBytes,
      );
}

class ProductArtRaw extends StatelessWidget {
  const ProductArtRaw({
    super.key,
    required this.icon,
    required this.colors,
    this.size = 64,
    this.radius,
    this.heroTag,
    this.iconScale = 0.46,
    this.imageUrl,
    this.imageBytes,
  });
  final IconData icon;
  final List<Color> colors;
  final double size;
  final double? radius;
  final Object? heroTag;
  final double iconScale;
  final String? imageUrl;
  final Uint8List? imageBytes;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? size * 0.28;
    final generated = _generated();
    final hasPhoto = imageUrl != null || imageBytes != null;
    final art = SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: !hasPhoto
            ? generated
            : Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(url: imageUrl, bytes: imageBytes, width: size, fallback: generated),
                  // Soft glass sheen and a tinted edge keep photos on-brand.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Colors.white.withValues(alpha: 0.14), Colors.transparent, colors.last.withValues(alpha: 0.18)],
                        stops: const [0, 0.45, 1],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
    if (heroTag == null) return art;
    return Hero(tag: heroTag!, child: art);
  }

  Widget _generated() {
    return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [colors.first, colors.last], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
            ),
            Positioned(
              right: -size * 0.25,
              top: -size * 0.25,
              child: Container(
                width: size * 0.9,
                height: size * 0.9,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.13)),
              ),
            ),
            Positioned(
              left: -size * 0.2,
              bottom: -size * 0.35,
              child: Container(
                width: size * 0.8,
                height: size * 0.8,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: size * 0.02)),
              ),
            ),
            Center(
              child: Icon(
                icon,
                size: size * iconScale,
                color: Colors.white,
                shadows: [Shadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: size * 0.12, offset: Offset(0, size * 0.05))],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.center,
                  colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ],
        );
  }
}

// ═══════════════════════════════ Progress ═══════════════════════════════

class GlowProgressBar extends StatelessWidget {
  const GlowProgressBar({super.key, required this.value, this.colors = const [AppColors.primary, AppColors.secondary], this.height = 8, this.delay = Duration.zero});
  final double value;
  final List<Color> colors;
  final double height;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 1400) + delay,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Container(
        height: height,
        decoration: BoxDecoration(color: AppColors.overlay.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(height)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: math.max(v, 0.0001),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(height),
              boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.5), blurRadius: 10)],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════ Inputs ═══════════════════════════════

class GlassSearchField extends StatelessWidget {
  const GlassSearchField({super.key, required this.controller, required this.hint, this.onChanged});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search_rounded),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            suffixIcon: ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, v, _) => AnimatedScale(
                scale: v.text.isEmpty ? 0 : 1,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                ),
              ),
            ),
          ),
        ),
      );
}

// ═══════════════════════════════ Empty / restricted ═══════════════════════════════

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 50),
        child: Entry(
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1200),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: GlowIcon(icon: icon, colors: [AppColors.surfaceHigh, AppColors.surface], size: 76),
              ),
              const SizedBox(height: 18),
              Text(title, style: AppText.title, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(message, style: AppText.body, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class RestrictedView extends StatelessWidget {
  const RestrictedView({super.key, required this.section, required this.role});
  final String section;
  final UserRole role;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Entry(
            child: GlassCard(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GlowIcon(icon: Icons.lock_rounded, colors: [AppColors.danger, AppColors.accent], size: 68),
                  const SizedBox(height: 18),
                  Text('$section is restricted', style: AppText.h2, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text('Your ${role.label} role doesn\'t include access to this area. Ask an administrator to update your permissions.',
                      style: AppText.body, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Standard bottom padding so content clears the floating nav bar.
double navClearance(BuildContext context) => MediaQuery.paddingOf(context).bottom + 120;

// ═══════════════════════════════ Theme & credit ═══════════════════════════════

/// Sun / moon button that switches between the white and black themes.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context);
    final dark = theme.isDark;
    return Pressable(
      scale: 0.9,
      onTap: () {
        HapticFeedback.lightImpact();
        theme.toggle();
      },
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.overlay.withValues(alpha: 0.06),
          border: Border.all(color: AppColors.stroke),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, a) => RotationTransition(
            turns: Tween(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
            child: ScaleTransition(scale: a, child: child),
          ),
          child: Icon(
            dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            key: ValueKey(dark),
            size: size * 0.46,
            color: dark ? AppColors.warning : AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Two-option White / Black picker for settings.
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeScope.of(context);
    return SegmentedPills(
      labels: const ['White', 'Black'],
      icons: const [Icons.light_mode_rounded, Icons.dark_mode_rounded],
      index: theme.isDark ? 1 : 0,
      onChanged: (i) => theme.setDark(i == 1),
    );
  }
}

/// "Developed by D²" credit line.
class DevelopedBy extends StatelessWidget {
  const DevelopedBy({super.key, this.center = true});
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: center ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Text('Developed by ', style: AppText.caption),
        // Nudge up so the "D" sits on the same line as the caption text.
        Transform.translate(
          offset: const Offset(0, -2),
          child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => AppColors.primaryGradient.createShader(Offset.zero & r.size),
          child: const DPower2(size: 15, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// "D" with a clearly readable raised "2" (D to the power 2).
class DPower2 extends StatelessWidget {
  const DPower2({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: color, height: 1);
    // The "2" sits at the top and the "D" is pushed down, so the raised digit
    // stays inside the widget's bounds (a gradient mask would clip it otherwise).
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: EdgeInsets.only(top: size * 0.3), child: Text('D', style: style)),
        Padding(
          padding: EdgeInsets.only(left: size * 0.05),
          child: Text('2', style: style.copyWith(fontSize: size * 0.62)),
        ),
      ],
    );
  }
}
