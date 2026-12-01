import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/models.dart';
import '../orders/orders_screen.dart';
import 'customers_screen.dart';

class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final String customerId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final c = store.customers.where((e) => e.id == customerId).firstOrNull;
    if (c == null) return const Scaffold(body: SizedBox.shrink());
    final orders = store.ordersOf(c);
    final inquiries = store.inquiriesOf(c);
    final top = MediaQuery.paddingOf(context).top;
    final tierDark = c.tier == CustomerTier.silver || c.tier == CustomerTier.gold;
    final fg = tierDark ? const Color(0xFF14172B) : Colors.white;

    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, top + 8, 20, 40),
          children: [
            Row(children: [
              CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
              const Spacer(),
              CircleIconButton(icon: Icons.mail_outline_rounded, onTap: () => showToast(context, 'Email draft opened for ${c.name}', icon: Icons.mail_rounded, color: AppColors.info)),
              CircleIconButton(icon: Icons.call_outlined, onTap: () => showToast(context, 'Calling ${c.phone}', icon: Icons.call_rounded, color: AppColors.success)),
            ]),
            const SizedBox(height: 18),
            // 3D membership card
            Entry(
              child: TiltCard(
                radius: 28,
                shadowColor: c.tier.colors.first,
                child: AspectRatio(
                  aspectRatio: 1.62,
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(colors: c.tier.colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text('${c.tier.label.toUpperCase()} MEMBER', style: AppText.label.copyWith(color: fg.withValues(alpha: 0.8), letterSpacing: 2)),
                          const Spacer(),
                          Icon(Icons.workspace_premium_rounded, color: fg, size: 28),
                        ]),
                        const Spacer(),
                        GradientAvatar(imageUrl: c.avatarUrl, name: c.name, colors: c.colors, size: 46),
                        const SizedBox(height: 10),
                        Text(c.name, style: AppText.h2.copyWith(color: fg)),
                        Row(children: [
                          Text('Since ${shortDate(c.joined)} ${c.joined.year}', style: AppText.caption.copyWith(color: fg.withValues(alpha: 0.75))),
                          const Spacer(),
                          Text(c.id, style: AppText.caption.copyWith(color: fg.withValues(alpha: 0.75), letterSpacing: 2)),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Entry(
              index: 1,
              child: Row(children: [
                _stat('Lifetime', compactMoney(c.totalSpent), AppColors.success),
                const SizedBox(width: 10),
                _stat('Orders', '${c.orders}', AppColors.secondary),
                const SizedBox(width: 10),
                _stat('Avg. order', money(c.totalSpent / c.orders, decimals: 0), AppColors.accent),
              ]),
            ),
            const SizedBox(height: 14),
            Entry(
              index: 2,
              child: GlassCard(
                child: Column(children: [
                  _info(Icons.alternate_email_rounded, c.email),
                  _info(Icons.phone_rounded, c.phone),
                  _info(Icons.location_city_rounded, c.city),
                  _info(c.active ? Icons.verified_user_rounded : Icons.person_off_rounded, c.active ? 'Active account' : 'Inactive · no orders in 90 days'),
                ]),
              ),
            ),
            if (orders.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(4, 24, 0, 12), child: Text('Recent orders', style: AppText.h2)),
              for (var i = 0; i < orders.take(4).length; i++)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: Entry(index: i + 3, child: OrderCard(order: orders[i]))),
            ],
            if (inquiries.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(4, 16, 0, 12), child: Text('Inquiries', style: AppText.h2)),
              for (final q in inquiries) Padding(padding: const EdgeInsets.only(bottom: 10), child: Entry(index: 5, child: InquiryTile(inquiry: q))),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(String l, String v, Color c) => Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(14),
          radius: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 22, height: 4, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2), boxShadow: [BoxShadow(color: c, blurRadius: 8)])),
            const SizedBox(height: 12),
            Text(v, style: AppText.h2.copyWith(fontSize: 17), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(l, style: AppText.caption),
          ]),
        ),
      );

  Widget _info(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          TintIcon(icon: icon, color: AppColors.secondary, size: 34),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: AppText.body.copyWith(color: AppColors.textPrimary))),
        ]),
      );
}
