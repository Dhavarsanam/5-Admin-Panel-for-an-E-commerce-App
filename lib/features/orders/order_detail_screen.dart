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
import '../customers/customer_detail_screen.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final o = store.orderById(orderId);
    final top = MediaQuery.paddingOf(context).top;
    if (o == null) return const Scaffold(body: SizedBox.shrink());
    final auth = AuthScope.of(context);
    final canManage = auth.can(Permission.manageOrders);
    final canCustomer = auth.can(Permission.viewCustomers);
    final next = o.status.next;
    final terminal = o.status == OrderStatus.cancelled || o.status == OrderStatus.refunded;

    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: Stack(
          children: [
            ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, top + 8, 20, MediaQuery.paddingOf(context).bottom + (canManage && next != null ? 110 : 30)),
              children: [
                Row(children: [
                  CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(o.id, style: AppText.h2),
                      Text('${longDate(o.createdAt)} · ${clock(o.createdAt)}', style: AppText.caption),
                    ]),
                  ),
                  if (canManage && !terminal)
                    PopupMenuButton<OrderStatus>(
                      color: AppColors.surfaceHigh,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (s) async {
                        final ok = await confirmDialog(context,
                            title: '${s.label} order?',
                            message: 'This will mark ${o.id} as ${s.label.toLowerCase()} and notify the customer.',
                            confirm: s.label,
                            icon: s.icon);
                        if (ok) store.updateOrderStatus(o.id, s);
                      },
                      itemBuilder: (_) => [
                        for (final s in [OrderStatus.cancelled, OrderStatus.refunded])
                          PopupMenuItem(value: s, child: Row(children: [Icon(s.icon, color: s.color, size: 18), const SizedBox(width: 10), Text(s.label)])),
                      ],
                    ),
                ]),
                const SizedBox(height: 20),
                Entry(
                  child: TiltCard(
                    radius: 28,
                    shadowColor: o.status.color,
                    maxTilt: 0.12,
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [o.status.color.withValues(alpha: 0.85), Color.lerp(o.status.color, const Color(0xFF14172B), 0.45)!],
                        ),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('ORDER TOTAL', style: AppText.label.copyWith(color: Colors.white70)),
                            const SizedBox(height: 6),
                            AnimatedCounter(value: o.total, format: money, style: AppText.display.copyWith(color: Colors.white, fontSize: 30)),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(o.status.icon, color: Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text(o.status.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                              ]),
                            ),
                          ]),
                        ),
                        TweenAnimationBuilder<double>(
                          key: ValueKey(o.status),
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.elasticOut,
                          builder: (_, v, child) => Transform.scale(scale: v, child: child),
                          child: Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.18), border: Border.all(color: Colors.white38)),
                            child: Icon(o.status.icon, color: Colors.white, size: 34),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                if (!terminal) Entry(index: 1, child: _Timeline(order: o)),
                const SizedBox(height: 22),
                Entry(
                  index: 2,
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Items', style: AppText.title),
                        const SizedBox(height: 12),
                        for (final it in o.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(children: [
                              ProductArt(product: it.product, size: 50),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(it.product.name, style: AppText.title.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text('${it.qty} × ${money(it.product.price)}', style: AppText.caption),
                                ]),
                              ),
                              Text(money(it.total), style: AppText.title.copyWith(fontSize: 14)),
                            ]),
                          ),
                        const Divider(height: 26),
                        _row('Subtotal', money(o.subtotal)),
                        _row('Tax (8%)', money(o.tax)),
                        _row('Shipping', o.shipping == 0 ? 'Free' : money(o.shipping)),
                        const SizedBox(height: 6),
                        Row(children: [
                          Text('Total', style: AppText.h2.copyWith(fontSize: 18)),
                          const Spacer(),
                          GradientText(money(o.total), style: AppText.h2.copyWith(fontSize: 18)),
                        ]),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Entry(
                  index: 3,
                  child: GlassCard(
                    onTap: canCustomer ? () => Navigator.push(context, depthRoute(CustomerDetailScreen(customerId: o.customer.id))) : null,
                    child: Column(children: [
                      Row(children: [
                        GradientAvatar(imageUrl: o.customer.avatarUrl, name: o.customer.name, colors: o.customer.colors, size: 48, ring: true),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(o.customer.name, style: AppText.title),
                            Text(o.customer.email, style: AppText.caption, overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                        if (canCustomer) Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                      ]),
                      const Divider(height: 26),
                      _info(Icons.location_on_rounded, o.address),
                      _info(Icons.credit_card_rounded, o.paymentMethod),
                      _info(Icons.phone_rounded, o.customer.phone),
                    ]),
                  ),
                ),
              ],
            ),
            if (canManage && next != null)
              Positioned(
                left: 20,
                right: 20,
                bottom: MediaQuery.paddingOf(context).bottom + 16,
                child: Entry(
                  index: 3,
                  offset: const Offset(0, 60),
                  child: GradientButton(
                    key: ValueKey(o.status),
                    label: 'Mark as ${next.label}',
                    icon: next.icon,
                    colors: [next.color, Color.lerp(next.color, AppColors.secondary, 0.5)!],
                    onPressed: () async {
                      await Future<void>.delayed(const Duration(milliseconds: 700));
                      HapticFeedback.heavyImpact();
                      store.updateOrderStatus(o.id, next);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [Text(l, style: AppText.body), const Spacer(), Text(v, style: AppText.body.copyWith(color: AppColors.textPrimary))]),
      );

  Widget _info(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.body)),
        ]),
      );
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    const steps = [OrderStatus.pending, OrderStatus.processing, OrderStatus.shipped, OrderStatus.delivered];
    const titles = ['Order placed', 'Packed & processing', 'Shipped with carrier', 'Delivered'];
    final cur = order.status.pipelineIndex;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fulfilment', style: AppText.title),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 34,
                    child: Column(children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: i <= cur ? 1 : 0),
                        duration: Duration(milliseconds: 500 + i * 220),
                        curve: Curves.easeOutBack,
                        builder: (_, v, _) => Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color.lerp(AppColors.surfaceHigh, steps[i].color, v),
                            border: Border.all(color: i == cur ? (AppColors.isDark ? Colors.white : AppColors.textPrimary) : Colors.transparent, width: 2),
                            boxShadow: v > 0.5 ? [BoxShadow(color: steps[i].color.withValues(alpha: 0.6), blurRadius: 14)] : null,
                          ),
                          child: Icon(i < cur ? Icons.check_rounded : steps[i].icon, size: 15, color: v > 0.5 ? Colors.white : AppColors.textMuted),
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: i < cur ? 1 : 0),
                              duration: Duration(milliseconds: 700 + i * 220),
                              curve: Curves.easeInOutCubic,
                              builder: (_, v, _) => Stack(children: [
                                Container(width: 2.5, color: AppColors.overlay.withValues(alpha: 0.08)),
                                FractionallySizedBox(
                                  heightFactor: v,
                                  child: Container(width: 2.5, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [steps[i].color, steps[i + 1].color]))),
                                ),
                              ]),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 22),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(titles[i], style: AppText.title.copyWith(fontSize: 14, color: i <= cur ? AppColors.textPrimary : AppColors.textMuted)),
                        const SizedBox(height: 2),
                        Text(
                          i <= cur ? '${shortDate(order.createdAt.add(Duration(hours: i * 9)))} · ${clock(order.createdAt.add(Duration(hours: i * 9)))}' : 'Pending',
                          style: AppText.caption,
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
