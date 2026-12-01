import 'dart:math' as math;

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
import '../analytics/analytics_screen.dart';
import '../more/profile_sheet.dart';
import '../products/product_detail_screen.dart';
import '../products/product_editor_screen.dart';
import '../promotions/promotion_editor_sheet.dart';
import '../shell/app_shell.dart';
import 'notifications_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  int _range = 1; // 0: 7D, 1: 30D, 2: 90D
  static const _days = [7, 30, 90];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = AuthScope.of(context).user!;
    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppColors.secondary,
      backgroundColor: AppColors.surfaceHigh,
      edgeOffset: MediaQuery.paddingOf(context).top + 60,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          PremiumSliverHeader(
            title: 'Hi, ${user.name.split(' ').first}',
            subtitle: '${greeting()} · ${shortDate(DateTime.now())}',
            actions: [
              const ThemeToggleButton(),
              CircleIconButton(
                icon: Icons.notifications_none_rounded,
                badge: store.unreadNotifications,
                onTap: () {
                  showGlassSheet(context, builder: (_) => const NotificationsSheet());
                  store.markNotificationsRead();
                },
              ),
              Pressable(
                onTap: () => showGlassSheet(context, builder: (_) => const ProfileSheet()),
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: GradientAvatar(imageUrl: user.avatarUrl, name: user.name, colors: user.role.colors, size: 42, ring: true),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              switchInCurve: Curves.easeOutCubic,
              child: _loading ? const _DashboardSkeleton() : _content(context, store, user),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: navClearance(context))),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, AdminStore store, AdminUser user) {
    final days = _days[_range];
    final series = store.sales.skip(store.sales.length - days).toList();
    final prev = store.sales.skip(math.max(0, store.sales.length - days * 2)).take(days).toList();
    final canAnalytics = context.can(Permission.viewAnalytics);
    final top = store.topProducts.take(5).toList();
    final cat = store.revenueByCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    const catColors = [AppColors.primary, AppColors.secondary, AppColors.accent, AppColors.warning, AppColors.success, AppColors.info];

    return Column(
      key: const ValueKey('content'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Entry(child: _RevenueHeroCard(store: store, days: days)),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _KpiGrid(store: store),
        ),
        _QuickActions(role: user.role),
        SectionHeader(
          'Sales performance',
          trailing: SizedBox(
            width: 150,
            child: SegmentedPills(labels: const ['7D', '30D', '90D'], index: _range, height: 36, onChanged: (i) => setState(() => _range = i)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Entry(
            index: 4,
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Revenue · last $days days', style: AppText.caption),
                            const SizedBox(height: 4),
                            AnimatedCounter(value: store.revenueFor(days), format: (v) => money(v, decimals: 0), style: AppText.h1),
                          ],
                        ),
                      ),
                      DeltaBadge(store.revenueGrowth(days)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    _legend(AppColors.secondary, 'This period'),
                    const SizedBox(width: 14),
                    _legend(Colors.white38, 'Previous'),
                    const Spacer(),
                    Text('Drag to explore', style: AppText.caption.copyWith(fontSize: 10)),
                  ]),
                  const SizedBox(height: 6),
                  AreaChart(
                    key: ValueKey(days),
                    values: [for (final p in series) p.revenue],
                    compare: prev.length == series.length ? [for (final p in prev) p.revenue] : null,
                    labels: [for (final p in series) shortDate(p.day)],
                    format: (v) => money(v, decimals: 0),
                  ),
                ],
              ),
            ),
          ),
        ),
        SectionHeader('Revenue by category',
            action: canAnalytics ? 'Analytics' : null,
            onAction: canAnalytics ? () => Navigator.push(context, depthRoute(const AnalyticsScreen())) : null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Entry(
            index: 5,
            child: GlassCard(
              child: Row(
                children: [
                  DonutChart(
                    size: 150,
                    thickness: 16,
                    centerTitle: 'Total',
                    centerValue: compactMoney(cat.fold(0.0, (s, e) => s + e.value)),
                    segments: [for (var i = 0; i < cat.length; i++) DonutSegment(cat[i].key, cat[i].value, catColors[i % catColors.length])],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      children: [
                        for (var i = 0; i < cat.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: catColors[i % catColors.length],
                                  borderRadius: BorderRadius.circular(3),
                                  boxShadow: [BoxShadow(color: catColors[i % catColors.length], blurRadius: 6)],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(cat[i].key, style: AppText.body.copyWith(fontSize: 12.5), overflow: TextOverflow.ellipsis)),
                              Text(compactMoney(cat[i].value), style: AppText.title.copyWith(fontSize: 12.5)),
                            ]),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SectionHeader('Popular products',
            action: context.can(Permission.manageProducts) ? 'Catalog' : null,
            onAction: () => ShellNav.maybeOf(context)?.goTo(AppTab.products)),
        SizedBox(
          height: 236,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: top.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) => Entry(
              index: i,
              offset: const Offset(40, 0),
              child: _PopularProductCard(product: top[i], rank: i + 1, maxRevenue: top.first.revenue),
            ),
          ),
        ),
        const SectionHeader('User activity'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const PulseDot(size: 7),
                    const SizedBox(width: 4),
                    AnimatedCounter(value: store.liveVisitors.toDouble(), format: number, style: AppText.h2, duration: const Duration(milliseconds: 900)),
                    const SizedBox(width: 6),
                    Text('shoppers online now', style: AppText.body.copyWith(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 16),
                BarChart(
                  values: [for (final p in store.sales.skip(store.sales.length - 7)) p.visitors.toDouble()],
                  labels: [for (final p in store.sales.skip(store.sales.length - 7)) weekdayShort(p.day)],
                  format: (v) => compact(v),
                  highlight: 6,
                ),
              ],
            ),
          ),
        ),
        SectionHeader('Live activity', trailing: const Padding(padding: EdgeInsets.only(right: 4), child: StatusChip(label: 'LIVE', color: AppColors.success, pulse: true, dense: true))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  for (final e in store.activity.take(6))
                    Entry(key: ValueKey(e.id), offset: const Offset(-30, 0), child: _ActivityTile(event: e)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _legend(Color c, String l) => Row(children: [
        Container(width: 14, height: 3, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(l, style: AppText.caption.copyWith(fontSize: 11)),
      ]);
}

// ─────────────────────────── Holographic 3D revenue card ───────────────────────────

class _RevenueHeroCard extends StatefulWidget {
  const _RevenueHeroCard({required this.store, required this.days});
  final AdminStore store;
  final int days;
  @override
  State<_RevenueHeroCard> createState() => _RevenueHeroCardState();
}

class _RevenueHeroCardState extends State<_RevenueHeroCard> with SingleTickerProviderStateMixin {
  late final _holo = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

  @override
  void dispose() {
    _holo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final today = s.sales.last;
    return TiltCard(
      radius: 30,
      child: AnimatedBuilder(
        animation: _holo,
        builder: (context, child) {
          final a = _holo.value * 2 * math.pi;
          return Container(
            height: 214,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: LinearGradient(
                begin: Alignment(math.cos(a), math.sin(a)),
                end: Alignment(-math.cos(a), -math.sin(a)),
                colors: const [Color(0xFF5B2EFF), Color(0xFF8E3DFF), Color(0xFFE0479E), Color(0xFF00B8E6)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: child,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            children: [
              Positioned(right: -40, top: -50, child: _orb(170, 0.14)),
              Positioned(right: 40, bottom: -70, child: _orb(140, 0.09)),
              Positioned(
                right: 18,
                top: 18,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 22),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TOTAL REVENUE · 30 DAYS', style: AppText.label.copyWith(color: Colors.white70)),
                    const SizedBox(height: 8),
                    AnimatedCounter(
                      value: s.revenueFor(30),
                      format: (v) => money(v),
                      style: AppText.display.copyWith(color: Colors.white, fontSize: 32),
                      duration: const Duration(milliseconds: 2000),
                    ),
                    const SizedBox(height: 8),
                    Row(children: [
                      DeltaBadge(s.revenueGrowth(30), onDark: true),
                      const SizedBox(width: 8),
                      Text('vs previous 30 days', style: AppText.caption.copyWith(color: Colors.white70)),
                    ]),
                    const Spacer(),
                    Row(
                      children: [
                        _stat('Today', compactMoney(today.revenue)),
                        _divider(),
                        _stat('Avg. order', money(s.averageOrderValue, decimals: 0)),
                        _divider(),
                        _stat('Conversion', percent(s.conversionRate, decimals: 2)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orb(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [Colors.white.withValues(alpha: alpha * 1.6), Colors.white.withValues(alpha: 0)]),
          border: Border.all(color: Colors.white.withValues(alpha: alpha)),
        ),
      );

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.caption.copyWith(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 2),
            Text(value, style: AppText.title.copyWith(color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 30, margin: const EdgeInsets.symmetric(horizontal: 10), color: Colors.white24);
}

// ─────────────────────────── KPI grid ───────────────────────────

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.store});
  final AdminStore store;

  @override
  Widget build(BuildContext context) {
    final last14 = store.sales.skip(store.sales.length - 14).toList();
    final items = [
      (Icons.shopping_bag_rounded, 'Orders today', store.ordersToday.toDouble(), [AppColors.primary, AppColors.secondary], [for (final p in last14) p.orders.toDouble()], 12.4, AppTab.orders),
      (Icons.people_alt_rounded, 'Visitors', store.visitorsFor(1).toDouble(), [AppColors.accent, AppColors.warning], [for (final p in last14) p.visitors.toDouble()], 8.1, null),
      (Icons.inventory_rounded, 'Low stock', store.lowStock.length.toDouble(), [AppColors.warning, AppColors.danger], [9.0, 8, 8, 7, 9, 10, 8, 7, 6, 7, 8, 9, 8, store.lowStock.length.toDouble()], -3.2, AppTab.inventory),
      (Icons.forum_rounded, 'Open tickets', store.openInquiries.toDouble(), [AppColors.success, AppColors.info], [4.0, 6, 5, 7, 6, 8, 7, 5, 6, 4, 5, 7, 6, store.openInquiries.toDouble()], -5.6, AppTab.customers),
    ];
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth - 14) / 2;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (var i = 0; i < items.length; i++)
            SizedBox(
              width: w,
              child: Entry(
                index: i + 1,
                child: GlassCard(
                  padding: const EdgeInsets.all(16),
                  onTap: items[i].$7 == null ? null : () => ShellNav.maybeOf(context)?.goTo(items[i].$7!),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        GlowIcon(icon: items[i].$1, colors: items[i].$4, size: 38),
                        const Spacer(),
                        Text('${items[i].$6 >= 0 ? '↑' : '↓'} ${items[i].$6.abs()}%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: (items[i].$6 >= 0) == (i < 2) ? AppColors.success : AppColors.danger,
                            )),
                      ]),
                      const SizedBox(height: 14),
                      AnimatedCounter(value: items[i].$3, format: number),
                      Text(items[i].$2, style: AppText.caption),
                      const SizedBox(height: 10),
                      Sparkline(values: [for (final v in items[i].$5) v.toDouble()], color: items[i].$4.last, height: 30),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

// ─────────────────────────── Quick actions ───────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.role});
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, List<Color>, VoidCallback)>[
      if (context.can(Permission.manageProducts))
        (Icons.add_box_rounded, 'Add product', AppColors.palettes[0], () => Navigator.push(context, depthRoute(const ProductEditorScreen()))),
      if (context.can(Permission.managePromotions))
        (Icons.local_offer_rounded, 'New promo', AppColors.palettes[1], () => showGlassSheet(context, builder: (_) => const PromotionEditorSheet())),
      if (context.can(Permission.viewOrders))
        (Icons.local_shipping_rounded, 'Fulfil orders', AppColors.palettes[2], () => ShellNav.maybeOf(context)?.goTo(AppTab.orders)),
      if (context.can(Permission.manageInquiries))
        (Icons.support_agent_rounded, 'Reply tickets', AppColors.palettes[5], () => ShellNav.maybeOf(context)?.goTo(role == UserRole.support ? AppTab.inquiries : AppTab.customers)),
      if (context.can(Permission.viewAnalytics))
        (Icons.insights_rounded, 'Reports', AppColors.palettes[4], () => Navigator.push(context, depthRoute(const AnalyticsScreen()))),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: actions.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final a = actions[i];
            return Entry(
              index: i + 3,
              child: Pressable(
                onTap: a.$4,
                child: SizedBox(
                  width: 78,
                  child: Column(children: [
                    GlowIcon(icon: a.$1, colors: a.$3, size: 58),
                    const SizedBox(height: 8),
                    Text(a.$2, style: AppText.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────── Popular product card ───────────────────────────

class _PopularProductCard extends StatelessWidget {
  const _PopularProductCard({required this.product, required this.rank, required this.maxRevenue});
  final Product product;
  final int rank;
  final double maxRevenue;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        onTap: () => Navigator.push(context, depthRoute(ProductDetailScreen(productId: product.id, heroPrefix: 'pop'))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(children: [
              ProductArt(product: product, size: 144, radius: 18, heroTag: 'pop-${product.id}'),
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(10)),
                  child: Text('#$rank', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Text(product.name, style: AppText.title.copyWith(fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(children: [
              Text(compactMoney(product.revenue), style: AppText.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('${product.sold} sold', style: AppText.caption.copyWith(fontSize: 11)),
            ]),
            const SizedBox(height: 6),
            GlowProgressBar(value: product.revenue / maxRevenue, colors: product.colors, height: 5),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.event});
  final ActivityEvent event;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            TintIcon(icon: event.icon, color: event.color, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title, style: AppText.title.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(event.subtitle, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Text(timeAgo(event.at), style: AppText.caption.copyWith(fontSize: 11)),
          ],
        ),
      );
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();
  @override
  Widget build(BuildContext context) => Padding(
        key: const ValueKey('skeleton'),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBox(height: 214, radius: 30),
              const SizedBox(height: 18),
              Row(children: const [
                Expanded(child: SkeletonBox(height: 150, radius: 24)),
                SizedBox(width: 14),
                Expanded(child: SkeletonBox(height: 150, radius: 24)),
              ]),
              const SizedBox(height: 14),
              Row(children: const [
                Expanded(child: SkeletonBox(height: 150, radius: 24)),
                SizedBox(width: 14),
                Expanded(child: SkeletonBox(height: 150, radius: 24)),
              ]),
              const SizedBox(height: 28),
              const SkeletonBox(width: 180, height: 22, radius: 8),
              const SizedBox(height: 14),
              const SkeletonBox(height: 260, radius: 24),
            ],
          ),
        ),
      );
}
