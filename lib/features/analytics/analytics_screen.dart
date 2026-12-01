import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _metric = 0; // revenue / orders / visitors

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final auth = AuthScope.of(context);
    if (!auth.can(Permission.viewAnalytics)) {
      return Scaffold(body: AuroraBackground(child: RestrictedView(section: 'Analytics', role: auth.user!.role)));
    }
    final s = store.sales.skip(store.sales.length - 30).toList();
    final values = [for (final p in s) _metric == 0 ? p.revenue : (_metric == 1 ? p.orders.toDouble() : p.visitors.toDouble())];
    final fmt = _metric == 0 ? (double v) => money(v, decimals: 0) : (double v) => number(v);
    final visitors = store.visitorsFor(30).toDouble();
    final funnel = [
      ('Visitors', visitors, AppColors.primary),
      ('Product views', visitors * 0.62, const Color(0xFF6A6CFF)),
      ('Added to cart', visitors * 0.19, AppColors.info),
      ('Checkout', visitors * 0.072, AppColors.secondary),
      ('Purchased', store.ordersFor(30).toDouble(), AppColors.success),
    ];
    const regions = [('North America', 0.42), ('Europe', 0.28), ('Asia Pacific', 0.19), ('Middle East', 0.07), ('Other', 0.04)];

    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            PremiumSliverHeader(
              title: 'Analytics',
              subtitle: 'Last 30 days · updated live',
              leading: CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
              actions: [
                CircleIconButton(icon: Icons.ios_share_rounded, onTap: () => showToast(context, 'PDF report generated', icon: Icons.picture_as_pdf_rounded, color: AppColors.accent)),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(children: [
                  Entry(
                    child: Row(children: [
                      Expanded(child: _Kpi('Revenue', compactMoney(store.revenueFor(30)), store.revenueGrowth(30), Icons.payments_rounded, AppColors.palettes[0])),
                      const SizedBox(width: 12),
                      Expanded(child: _Kpi('Orders', number(store.ordersFor(30)), 9.3, Icons.shopping_bag_rounded, AppColors.palettes[1])),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Entry(
                    index: 1,
                    child: Row(children: [
                      Expanded(child: _Kpi('AOV', money(store.averageOrderValue, decimals: 0), 3.1, Icons.receipt_rounded, AppColors.palettes[2])),
                      const SizedBox(width: 12),
                      Expanded(child: _Kpi('Conversion', percent(store.conversionRate, decimals: 2), 0.6, Icons.track_changes_rounded, AppColors.palettes[5])),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  SegmentedPills(labels: const ['Revenue', 'Orders', 'Visitors'], index: _metric, onChanged: (i) => setState(() => _metric = i)),
                  const SizedBox(height: 14),
                  Entry(
                    index: 2,
                    child: GlassCard(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                      child: AreaChart(
                        key: ValueKey(_metric),
                        values: values,
                        labels: [for (final p in s) shortDate(p.day)],
                        format: fmt,
                        height: 230,
                        colors: [
                          [AppColors.primary, AppColors.secondary],
                          [AppColors.accent, AppColors.warning],
                          [AppColors.success, AppColors.info],
                        ][_metric],
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SliverToBoxAdapter(child: SectionHeader('Conversion funnel')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GlassCard(
                  child: Column(children: [
                    for (var i = 0; i < funnel.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Entry(
                          index: i,
                          offset: const Offset(-30, 0),
                          child: Row(children: [
                            SizedBox(width: 100, child: Text(funnel[i].$1, style: AppText.body.copyWith(fontSize: 12.5))),
                            Expanded(
                              child: Center(
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1 - i * 0.17),
                                  duration: Duration(milliseconds: 900 + i * 150),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, v, _) => FractionallySizedBox(
                                    widthFactor: v,
                                    child: Container(
                                      height: 30,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        gradient: LinearGradient(colors: [funnel[i].$3.withValues(alpha: 0.9), funnel[i].$3.withValues(alpha: 0.55)]),
                                        boxShadow: [BoxShadow(color: funnel[i].$3.withValues(alpha: 0.4), blurRadius: 12, spreadRadius: -3)],
                                      ),
                                      child: Text(compact(funnel[i].$2), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              child: Text(
                                percent(funnel[i].$2 / visitors * 100, decimals: i == 0 ? 0 : 1),
                                textAlign: TextAlign.right,
                                style: AppText.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SectionHeader('Peak shopping hours')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GlassCard(child: Heatmap(data: store.heatmap, rowLabels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])),
              ),
            ),
            const SliverToBoxAdapter(child: SectionHeader('Sales by region')),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GlassCard(
                  child: Column(children: [
                    for (var i = 0; i < regions.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(children: [
                          Row(children: [
                            Text(regions[i].$1, style: AppText.title.copyWith(fontSize: 13.5)),
                            const Spacer(),
                            Text(compactMoney(store.revenueFor(30) * regions[i].$2), style: AppText.caption.copyWith(color: AppColors.textSecondary)),
                            const SizedBox(width: 10),
                            Text(percent(regions[i].$2 * 100, decimals: 0), style: AppText.title.copyWith(fontSize: 13.5)),
                          ]),
                          const SizedBox(height: 8),
                          GlowProgressBar(value: regions[i].$2 / regions.first.$2, colors: AppColors.palettes[i], height: 6, delay: Duration(milliseconds: i * 120)),
                        ]),
                      ),
                  ]),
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
  const _Kpi(this.label, this.value, this.delta, this.icon, this.colors);
  final String label;
  final String value;
  final double delta;
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [GlowIcon(icon: icon, colors: colors, size: 34), const Spacer(), DeltaBadge(delta)]),
          const SizedBox(height: 14),
          Text(value, style: AppText.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(label, style: AppText.caption),
        ]),
      );
}
