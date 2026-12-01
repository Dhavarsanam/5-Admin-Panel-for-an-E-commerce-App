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
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  OrderStatus? _status;
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final auth = AuthScope.of(context);
    if (!auth.can(Permission.viewOrders)) return RestrictedView(section: 'Orders', role: auth.user!.role);
    final canManage = auth.can(Permission.manageOrders);
    final counts = store.orderStatusCounts;
    final list = store.orders
        .where((o) => _status == null || o.status == _status)
        .where((o) => _q.isEmpty || o.id.toLowerCase().contains(_q) || o.customer.name.toLowerCase().contains(_q))
        .toList();
    final todayRevenue = store.orders
        .where((o) => DateTime.now().difference(o.createdAt).inHours < 24 && o.status != OrderStatus.cancelled)
        .fold<double>(0, (s, o) => s + o.total);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        PremiumSliverHeader(
          title: 'Orders',
          subtitle: '${store.pendingOrders} awaiting action',
          actions: [
            CircleIconButton(
              icon: Icons.file_download_outlined,
              onTap: () => showToast(context, 'Order report exported (CSV)', icon: Icons.description_rounded, color: AppColors.info),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(children: [
              Expanded(child: Entry(child: _MiniStat(label: 'Today', value: todayRevenue, money: true, icon: Icons.bolt_rounded, colors: AppColors.palettes[0]))),
              const SizedBox(width: 12),
              Expanded(child: Entry(index: 1, child: _MiniStat(label: 'Pending', value: counts[OrderStatus.pending]!.toDouble(), icon: Icons.hourglass_top_rounded, colors: AppColors.palettes[6]))),
              const SizedBox(width: 12),
              Expanded(child: Entry(index: 2, child: _MiniStat(label: 'Shipped', value: counts[OrderStatus.shipped]!.toDouble(), icon: Icons.local_shipping_rounded, colors: AppColors.palettes[2]))),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 14),
            child: GlassSearchField(controller: _search, hint: 'Search order # or customer', onChanged: (v) => setState(() => _q = v.trim().toLowerCase())),
          ),
        ),
        SliverToBoxAdapter(
          child: FilterPills<OrderStatus?>(
            items: [null, ...OrderStatus.values],
            selected: _status,
            labelOf: (s) => s?.label ?? 'All',
            countOf: (s) => s == null ? store.orders.length : counts[s]!,
            colorOf: (s) => s?.color ?? AppColors.primary,
            onChanged: (s) => setState(() => _status = s),
          ),
        ),
        if (canManage)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
              child: Row(children: [
                Icon(Icons.swipe_right_alt_rounded, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text('Swipe an order right to advance its status', style: AppText.caption),
              ]),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        if (list.isEmpty)
          const SliverToBoxAdapter(child: EmptyState(icon: Icons.receipt_long_rounded, title: 'No orders here', message: 'Orders matching this filter will appear in real time.'))
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final o = list[i];
                final card = Entry(key: ValueKey('o-${o.id}-$_status'), index: i, child: OrderCard(order: o));
                final next = o.status.next;
                if (!canManage || next == null) return card;
                return Dismissible(
                  key: ValueKey('sw-${o.id}-${o.status}'),
                  direction: DismissDirection.startToEnd,
                  dismissThresholds: const {DismissDirection.startToEnd: 0.35},
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(colors: [next.color.withValues(alpha: 0.85), next.color.withValues(alpha: 0.05)]),
                    ),
                    child: Row(children: [
                      Icon(next.icon, color: Colors.white),
                      const SizedBox(width: 10),
                      Text('Mark ${next.label}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  confirmDismiss: (_) async {
                    HapticFeedback.mediumImpact();
                    store.updateOrderStatus(o.id, next);
                    showToast(context, '${o.id} marked ${next.label.toLowerCase()}', icon: next.icon, color: next.color);
                    return false;
                  },
                  child: card,
                );
              },
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: navClearance(context))),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.icon, required this.colors, this.money = false});
  final String label;
  final double value;
  final IconData icon;
  final List<Color> colors;
  final bool money;

  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(14),
        radius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlowIcon(icon: icon, colors: colors, size: 32),
            const SizedBox(height: 12),
            AnimatedCounter(value: value, format: money ? compactMoney : number, style: AppText.h2.copyWith(fontSize: 18)),
            Text(label, style: AppText.caption.copyWith(fontSize: 11)),
          ],
        ),
      );
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context, depthRoute(OrderDetailScreen(orderId: o.id))),
      child: Column(
        children: [
          Row(children: [
            GradientAvatar(imageUrl: o.customer.avatarUrl, name: o.customer.name, colors: o.customer.colors, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.customer.name, style: AppText.title.copyWith(fontSize: 14.5)),
                const SizedBox(height: 2),
                Text('${o.id} · ${timeAgo(o.createdAt)}', style: AppText.caption),
              ]),
            ),
            StatusChip(label: o.status.label, color: o.status.color, icon: o.status.icon, pulse: o.status == OrderStatus.pending),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            SizedBox(
              height: 34,
              width: 34.0 + (o.items.length - 1) * 20,
              child: Stack(children: [
                for (var i = 0; i < o.items.length; i++)
                  Positioned(
                    left: i * 20.0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppColors.bgElevated, width: 2),
                      ),
                      child: ProductArt(product: o.items[i].product, size: 30, radius: 9),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text('${o.itemCount} item${o.itemCount == 1 ? '' : 's'} · ${o.paymentMethod}', style: AppText.caption, overflow: TextOverflow.ellipsis)),
            Text(money(o.total), style: AppText.title),
          ]),
          if (o.status.pipelineIndex >= 0) ...[
            const SizedBox(height: 12),
            Row(children: [
              for (var s = 0; s < 4; s++) ...[
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: s <= o.status.pipelineIndex ? 1 : 0),
                    duration: Duration(milliseconds: 500 + s * 150),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Container(
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: Color.lerp(AppColors.overlay.withValues(alpha: 0.07), o.status.color, v),
                        boxShadow: v > 0.5 ? [BoxShadow(color: o.status.color.withValues(alpha: 0.5), blurRadius: 6)] : null,
                      ),
                    ),
                  ),
                ),
                if (s < 3) const SizedBox(width: 5),
              ],
            ]),
          ],
        ],
      ),
    );
  }
}
