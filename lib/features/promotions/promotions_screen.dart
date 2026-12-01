import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import 'promotion_editor_sheet.dart';

class PromotionsScreen extends StatelessWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final auth = AuthScope.of(context);
    final canManage = auth.can(Permission.managePromotions);
    final promos = store.promotions;
    final active = promos.where((p) => p.active && !p.expired).length;
    final redemptions = promos.fold<int>(0, (s, p) => s + p.used);

    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: !canManage
            ? RestrictedView(section: 'Promotions', role: auth.user!.role)
            : CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  PremiumSliverHeader(
                    title: 'Promotions',
                    subtitle: '$active live campaigns',
                    leading: CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
                    actions: [
                      CircleIconButton(
                        icon: Icons.add_rounded,
                        color: AppColors.secondary,
                        onTap: () => showGlassSheet(context, builder: (_) => const PromotionEditorSheet()),
                      ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                      child: Row(children: [
                        Expanded(child: Entry(child: _Kpi('Live', '$active', Icons.campaign_rounded, AppColors.palettes[1]))),
                        const SizedBox(width: 12),
                        Expanded(child: Entry(index: 1, child: _Kpi('Redeemed', compact(redemptions.toDouble()), Icons.confirmation_number_rounded, AppColors.palettes[0]))),
                        const SizedBox(width: 12),
                        Expanded(child: Entry(index: 2, child: _Kpi('Lift', '+23%', Icons.trending_up_rounded, AppColors.palettes[5]))),
                      ]),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
                      child: Row(children: [
                        Icon(Icons.touch_app_rounded, size: 16, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        Text('Tap a coupon to flip it and see performance', style: AppText.caption),
                      ]),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: promos.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, i) => Entry(
                        key: ValueKey(promos[i].id),
                        index: i,
                        child: PromoTicket(promo: promos[i], onToggle: () => store.togglePromotion(promos[i].id)),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 50)),
                ],
              ),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.label, this.value, this.icon, this.colors);
  final String label;
  final String value;
  final IconData icon;
  final List<Color> colors;
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(14),
        radius: 22,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GlowIcon(icon: icon, colors: colors, size: 32),
          const SizedBox(height: 12),
          Text(value, style: AppText.h2.copyWith(fontSize: 18)),
          Text(label, style: AppText.caption.copyWith(fontSize: 11)),
        ]),
      );
}

/// Ticket-shaped coupon that flips in 3D to reveal its stats.
class PromoTicket extends StatelessWidget {
  const PromoTicket({super.key, required this.promo, this.onToggle, this.interactive = true});
  final Promotion promo;
  final VoidCallback? onToggle;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final front = _front(context);
    if (!interactive) return front;
    return FlipCard(front: front, back: _back(context));
  }

  Widget _shell({required Widget child, required Gradient gradient}) => SizedBox(
        height: 150,
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [BoxShadow(color: promo.colors.first.withValues(alpha: promo.active ? 0.4 : 0.1), blurRadius: 30, offset: const Offset(0, 14), spreadRadius: -10)],
          ),
          child: ClipPath(
            clipper: _TicketClipper(),
            child: DecoratedBox(decoration: BoxDecoration(gradient: gradient), child: child),
          ),
        ),
      );

  Widget _front(BuildContext context) {
    final p = promo;
    final dim = !p.active || p.expired;
    return _shell(
      gradient: LinearGradient(
        colors: dim ? [AppColors.surfaceHigh, AppColors.surface] : p.colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Stack(children: [
        Positioned(right: -30, top: -40, child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)))),
        Row(children: [
          SizedBox(
            width: 118,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(p.headline, style: AppText.display.copyWith(color: Colors.white, fontSize: p.type == PromoType.freeShipping ? 26 : 36)),
              Text(p.subline, style: AppText.label.copyWith(color: Colors.white70, letterSpacing: 3)),
            ]),
          ),
          CustomPaint(size: const Size(1, 110), painter: _DashPainter()),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(p.title, style: AppText.title.copyWith(color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Icon(p.type.icon, color: Colors.white70, size: 18),
                ]),
                const SizedBox(height: 4),
                Text(p.expired ? 'Expired ${shortDate(p.end)}' : 'Ends ${shortDate(p.end)}', style: AppText.caption.copyWith(color: Colors.white70)),
                const Spacer(),
                Row(children: [
                  Pressable(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: p.code));
                      showToast(context, 'Code ${p.code} copied', icon: Icons.copy_rounded, color: AppColors.info);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(p.code, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 13)),
                        const SizedBox(width: 6),
                        const Icon(Icons.copy_rounded, color: Colors.white70, size: 14),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  if (p.expired)
                    const StatusChip(label: 'Ended', color: Colors.white70, dense: true)
                  else
                    StatusChip(label: p.active ? 'Live' : 'Paused', color: Colors.white, pulse: p.active, dense: true),
                ]),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _back(BuildContext context) {
    final p = promo;
    return _shell(
      gradient: LinearGradient(colors: [AppColors.surfaceHigh, Color.lerp(AppColors.surface, p.colors.first, 0.3)!]),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 18, 22, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('PERFORMANCE', style: AppText.label.copyWith(color: p.colors.last)),
            const Spacer(),
            if (onToggle != null && !p.expired)
              SizedBox(
                height: 28,
                child: Switch(value: p.active, onChanged: (_) => onToggle!()),
              ),
          ]),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(number(p.used), style: AppText.h1),
            Text('  / ${number(p.limit)} redemptions', style: AppText.caption),
          ]),
          const Spacer(),
          GlowProgressBar(value: p.usage, colors: p.colors, height: 8),
          const SizedBox(height: 8),
          Row(children: [
            Text('${(p.usage * 100).round()}% of cap', style: AppText.caption),
            const Spacer(),
            Text('${shortDate(p.start)} – ${shortDate(p.end)}', style: AppText.caption),
          ]),
        ]),
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    const r = 26.0, notch = 14.0, x = 118.0;
    final rect = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(r)));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: const Offset(x, 0), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(x, s.height), radius: notch));
    return Path.combine(PathOperation.difference, rect, holes);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..strokeWidth = 1.5;
    for (double y = 0; y < size.height; y += 9) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 5), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
