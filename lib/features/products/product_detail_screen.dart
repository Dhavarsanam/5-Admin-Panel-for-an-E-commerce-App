import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import 'product_editor_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId, this.heroPrefix = 'grid'});
  final String productId;
  final String heroPrefix;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _scroll = ScrollController();
  bool _flipped = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _delete(Product p) async {
    final ok = await confirmDialog(context, title: 'Delete product?', message: '"${p.name}" will be permanently removed from your catalog.', confirm: 'Delete');
    if (!ok || !mounted) return;
    final store = StoreScope.read(context);
    final idx = store.deleteProduct(p.id);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text('${p.name} deleted'),
      action: SnackBarAction(label: 'UNDO', onPressed: () => store.restoreProduct(p, idx)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = store.productById(widget.productId);
    if (p == null) {
      return const Scaffold(body: Center(child: EmptyState(icon: Icons.inventory_2_rounded, title: 'Product unavailable', message: 'It may have been deleted.')));
    }
    final canEdit = AuthScope.of(context).can(Permission.manageProducts);
    final canStock = AuthScope.of(context).can(Permission.manageInventory);
    final rng = math.Random(p.id.hashCode);
    final trend = List.generate(14, (i) => 10 + rng.nextInt(30) + i * 1.6);
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: AuroraBackground(
        intensity: 0.6,
        child: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: AnimatedBuilder(
                    animation: _scroll,
                    builder: (context, child) {
                      final off = _scroll.hasClients ? _scroll.offset : 0.0;
                      return Transform.translate(
                        offset: Offset(0, off * 0.35),
                        child: Opacity(opacity: (1 - off / 420).clamp(0.0, 1.0), child: child),
                      );
                    },
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(40, top + 64, 40, 10),
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: FlipCard(
                              onFlip: (v) => setState(() => _flipped = v),
                              front: TiltCard(
                                radius: 40,
                                shadowColor: p.colors.first,
                                child: ProductArt(product: p, size: 400, radius: 40, iconScale: 0.42, heroTag: '${widget.heroPrefix}-${p.id}'),
                              ),
                              back: _SpecBack(product: p),
                            ),
                          ),
                          const SizedBox(height: 12),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Text(_flipped ? 'Tap to see artwork' : 'Tap card to flip · drag to tilt',
                                key: ValueKey(_flipped), style: AppText.caption),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Entry(
                          index: 1,
                          child: Row(children: [
                            StatusChip(label: p.category, color: p.colors.last, icon: Icons.sell_rounded),
                            const SizedBox(width: 8),
                            StatusChip(label: p.active ? 'Live' : 'Draft', color: p.active ? AppColors.success : AppColors.textSecondary, pulse: p.active),
                            const Spacer(),
                            if (canEdit)
                              Switch(
                                value: p.active,
                                onChanged: (v) {
                                  HapticFeedback.lightImpact();
                                  store.updateProduct(p.copyWith(active: v));
                                },
                              ),
                          ]),
                        ),
                        const SizedBox(height: 14),
                        Entry(index: 2, child: Text(p.name, style: AppText.display.copyWith(fontSize: 28))),
                        const SizedBox(height: 6),
                        Entry(index: 2, child: Text('${p.sku} · by ${p.vendor}', style: AppText.caption)),
                        const SizedBox(height: 14),
                        Entry(
                          index: 3,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              GradientText(money(p.price), style: AppText.display.copyWith(fontSize: 30)),
                              if (p.comparePrice != null) ...[
                                const SizedBox(width: 10),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: Text(money(p.comparePrice!),
                                      style: AppText.body.copyWith(decoration: TextDecoration.lineThrough, color: AppColors.textMuted)),
                                ),
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: StatusChip(label: '-${p.discountPercent!.round()}%', color: AppColors.danger, dense: true),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Entry(
                          index: 4,
                          child: Row(children: [
                            _stat('Revenue', compactMoney(p.revenue), Icons.payments_rounded, AppColors.success),
                            const SizedBox(width: 10),
                            _stat('Sold', number(p.sold), Icons.shopping_cart_rounded, AppColors.secondary),
                            const SizedBox(width: 10),
                            _stat('Rating', p.rating.toStringAsFixed(1), Icons.star_rounded, AppColors.warning),
                          ]),
                        ),
                        const SizedBox(height: 14),
                        Entry(index: 5, child: _StockCard(product: p, editable: canStock)),
                        const SizedBox(height: 14),
                        Entry(
                          index: 6,
                          child: GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Text('Units sold · 14 days', style: AppText.title),
                                  const Spacer(),
                                  const DeltaBadge(14.2),
                                ]),
                                const SizedBox(height: 14),
                                Sparkline(values: trend, color: p.colors.last, height: 70),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Entry(
                          index: 7,
                          child: GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Description', style: AppText.title),
                                const SizedBox(height: 8),
                                Text(p.description, style: AppText.body),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: canEdit ? 120 : 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Floating top bar
            Positioned(
              top: top + 8,
              left: 17,
              right: 17,
              child: Row(children: [
                CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
                const Spacer(),
                CircleIconButton(
                  icon: Icons.ios_share_rounded,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: 'https://lumora.store/p/${p.id}'));
                    showToast(context, 'Product link copied', icon: Icons.link_rounded, color: AppColors.info);
                  },
                ),
                if (canEdit) CircleIconButton(icon: Icons.delete_outline_rounded, color: AppColors.danger, onTap: () => _delete(p)),
              ]),
            ),
            if (canEdit)
              Positioned(
                left: 20,
                right: 20,
                bottom: MediaQuery.paddingOf(context).bottom + 16,
                child: Entry(
                  index: 6,
                  offset: const Offset(0, 60),
                  child: GradientButton(
                    label: 'Edit product',
                    icon: Icons.edit_rounded,
                    colors: p.colors,
                    showSuccess: false,
                    onPressed: () => Navigator.push(context, depthRoute(ProductEditorScreen(product: p))),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon, Color color) => Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(14),
          radius: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 10),
              Text(value, style: AppText.h2.copyWith(fontSize: 18)),
              Text(label, style: AppText.caption),
            ],
          ),
        ),
      );
}

class _SpecBack extends StatelessWidget {
  const _SpecBack({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final rows = [
      ('SKU', p.sku),
      ('Category', p.category),
      ('Vendor', p.vendor),
      ('Stock', '${p.stock} units'),
      ('Threshold', '${p.lowStockThreshold} units'),
      ('Margin', '${(38 + p.price % 17).toStringAsFixed(0)}%'),
    ];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceHigh, Color.lerp(AppColors.surface, p.colors.first, 0.25)!],
        ),
        border: Border.all(color: p.colors.first.withValues(alpha: 0.5)),
        boxShadow: [BoxShadow(color: p.colors.first.withValues(alpha: 0.35), blurRadius: 40, spreadRadius: -10)],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            GlowIcon(icon: p.icon, colors: p.colors, size: 40),
            const SizedBox(width: 12),
            Text('Specifications', style: AppText.title),
          ]),
          const Spacer(),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Text(r.$1, style: AppText.caption),
                const Spacer(),
                Flexible(child: Text(r.$2, style: AppText.title.copyWith(fontSize: 13), textAlign: TextAlign.right, overflow: TextOverflow.ellipsis)),
              ]),
            ),
        ],
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.product, required this.editable});
  final Product product;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final store = StoreScope.read(context);
    return GlassCard(
      borderColor: p.stockLevel.color.withValues(alpha: 0.35),
      child: Row(
        children: [
          RingProgress(
            value: math.min(1, p.stock / 200),
            size: 78,
            thickness: 8,
            colors: [p.stockLevel.color, p.stockLevel.color.withValues(alpha: 0.5)],
            child: Icon(Icons.inventory_2_rounded, color: p.stockLevel.color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.stockLevel.label, style: AppText.caption.copyWith(color: p.stockLevel.color, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: (c, a) => SlideTransition(
                    position: Tween(begin: const Offset(0, 0.5), end: Offset.zero).animate(a),
                    child: FadeTransition(opacity: a, child: c),
                  ),
                  child: Text('${p.stock} units', key: ValueKey(p.stock), style: AppText.h1),
                ),
                Text('Alert below ${p.lowStockThreshold}', style: AppText.caption),
              ],
            ),
          ),
          if (editable)
            Column(children: [
              _step(Icons.add_rounded, () => store.setStock(p.id, p.stock + 1, log: false)),
              const SizedBox(height: 8),
              _step(Icons.remove_rounded, () => store.setStock(p.id, p.stock - 1, log: false)),
            ]),
        ],
      ),
    );
  }

  Widget _step(IconData icon, VoidCallback onTap) => Pressable(
        onTap: onTap,
        scale: 0.85,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.overlay.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.stroke),
          ),
          child: Icon(icon, size: 20),
        ),
      );
}
