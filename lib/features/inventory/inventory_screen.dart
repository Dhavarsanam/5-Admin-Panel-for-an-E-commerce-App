import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import '../products/product_detail_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, this.standalone = false});
  final bool standalone;
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  StockLevel? _filter;

  void _restock(BuildContext context, Product p) {
    showGlassSheet(context, builder: (_) => _RestockSheet(product: p));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final auth = AuthScope.of(context);
    if (!auth.can(Permission.manageInventory)) {
      return _wrap(context, RestrictedView(section: 'Inventory', role: auth.user!.role));
    }
    final all = store.products;
    final healthy = all.where((p) => p.stockLevel == StockLevel.healthy).length;
    final low = all.where((p) => p.stockLevel == StockLevel.low).length;
    final out = all.where((p) => p.stockLevel == StockLevel.out).length;
    final units = all.fold<int>(0, (s, p) => s + p.stock);
    final list = [...all.where((p) => _filter == null || p.stockLevel == _filter)]..sort((a, b) => a.stock.compareTo(b.stock));

    final body = CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        PremiumSliverHeader(
          title: 'Inventory',
          subtitle: '${all.length} SKUs tracked in real time',
          leading: widget.standalone ? CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)) : null,
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Entry(
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                glow: AppColors.primary,
                child: Row(
                  children: [
                    RingProgress(
                      value: healthy / all.length,
                      size: 118,
                      thickness: 11,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedCounter(value: healthy / all.length * 100, format: (v) => '${v.round()}%', style: AppText.h1),
                        Text('healthy', style: AppText.caption),
                      ]),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _metric('Units on hand', '$units', AppColors.textPrimary),
                          const SizedBox(height: 10),
                          _bar('In stock', healthy, all.length, AppColors.success),
                          _bar('Low stock', low, all.length, AppColors.warning),
                          _bar('Out of stock', out, all.length, AppColors.danger),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 14),
            child: FilterPills<StockLevel?>(
              items: const [null, StockLevel.low, StockLevel.out, StockLevel.healthy],
              selected: _filter,
              labelOf: (s) => s?.label ?? 'All',
              countOf: (s) => s == null ? all.length : all.where((p) => p.stockLevel == s).length,
              colorOf: (s) => s?.color ?? AppColors.primary,
              onChanged: (s) => setState(() => _filter = s),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final p = list[i];
              return Entry(
                key: ValueKey('inv-${p.id}-$_filter'),
                index: i,
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  radius: 22,
                  borderColor: p.stockLevel == StockLevel.healthy ? null : p.stockLevel.color.withValues(alpha: 0.3),
                  onTap: () => Navigator.push(context, depthRoute(ProductDetailScreen(productId: p.id, heroPrefix: 'inv'))),
                  child: Column(
                    children: [
                      Row(children: [
                        ProductArt(product: p, size: 52, heroTag: 'inv-${p.id}'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.name, style: AppText.title.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            StatusChip(label: p.stockLevel.label, color: p.stockLevel.color, dense: true, pulse: p.stockLevel == StockLevel.out),
                          ]),
                        ),
                        _Stepper(
                          value: p.stock,
                          onChanged: (v) => store.setStock(p.id, v, log: false),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: GlowProgressBar(
                            value: math.min(1, p.stock / 200),
                            colors: [p.stockLevel.color, p.stockLevel.color.withValues(alpha: 0.5)],
                            height: 6,
                          ),
                        ),
                        if (p.stockLevel != StockLevel.healthy) ...[
                          const SizedBox(width: 12),
                          Pressable(
                            onTap: () => _restock(context, p),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Row(children: [
                                Icon(Icons.add_shopping_cart_rounded, size: 14, color: Colors.white),
                                SizedBox(width: 6),
                                Text('Restock', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                              ]),
                            ),
                          ),
                        ],
                      ]),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: widget.standalone ? 40 : navClearance(context))),
      ],
    );
    return _wrap(context, body);
  }

  Widget _wrap(BuildContext context, Widget child) =>
      widget.standalone ? Scaffold(body: AuroraBackground(intensity: 0.6, child: child)) : child;

  Widget _metric(String l, String v, Color c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l, style: AppText.caption),
        AnimatedCounter(value: double.parse(v), format: (x) => x.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ','), style: AppText.h2.copyWith(color: c)),
      ]);

  Widget _bar(String l, int n, int total, Color c) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          SizedBox(width: 78, child: Text(l, style: AppText.caption.copyWith(fontSize: 11))),
          Expanded(child: GlowProgressBar(value: n / total, colors: [c, c.withValues(alpha: 0.6)], height: 5)),
          SizedBox(width: 24, child: Text('$n', textAlign: TextAlign.right, style: AppText.caption.copyWith(color: c, fontWeight: FontWeight.w800))),
        ]),
      );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.overlay.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _btn(Icons.remove_rounded, value > 0 ? () => onChanged(value - 1) : null),
          SizedBox(
            width: 38,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text('$value', key: ValueKey(value), textAlign: TextAlign.center, style: AppText.title.copyWith(fontSize: 14)),
            ),
          ),
          _btn(Icons.add_rounded, () => onChanged(value + 1)),
        ]),
      );

  Widget _btn(IconData icon, VoidCallback? onTap) => Pressable(
        onTap: onTap,
        scale: 0.8,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18, color: onTap == null ? AppColors.textMuted : AppColors.textPrimary),
        ),
      );
}

class _RestockSheet extends StatefulWidget {
  const _RestockSheet({required this.product});
  final Product product;
  @override
  State<_RestockSheet> createState() => _RestockSheetState();
}

class _RestockSheetState extends State<_RestockSheet> {
  double _qty = 50;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            ProductArt(product: p, size: 60),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Restock', style: AppText.label),
                Text(p.name, style: AppText.title),
                Text('Currently ${p.stock} units', style: AppText.caption),
              ]),
            ),
          ]),
          const SizedBox(height: 26),
          TweenAnimationBuilder<double>(
            tween: Tween(end: _qty),
            duration: const Duration(milliseconds: 300),
            builder: (_, v, _) => GradientText('+${v.round()}', style: AppText.display.copyWith(fontSize: 56)),
          ),
          Text('units → ${p.stock + _qty.round()} total', style: AppText.body),
          const SizedBox(height: 14),
          Slider(
            value: _qty,
            min: 10,
            max: 500,
            divisions: 49,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() => _qty = v);
            },
          ),
          const SizedBox(height: 6),
          Row(children: [
            for (final q in [25, 100, 250]) ...[
              Expanded(child: GhostButton(label: '+$q', height: 42, onTap: () => setState(() => _qty = q.toDouble()))),
              if (q != 250) const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Confirm restock',
            icon: Icons.local_shipping_rounded,
            onPressed: () async {
              await Future<void>.delayed(const Duration(milliseconds: 800));
              if (!context.mounted) return;
              StoreScope.read(context).setStock(p.id, p.stock + _qty.round());
              Future.delayed(const Duration(milliseconds: 900), () {
                if (context.mounted) Navigator.pop(context);
              });
            },
          ),
        ],
      ),
    );
  }
}
