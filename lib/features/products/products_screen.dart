import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import 'product_detail_screen.dart';
import 'product_editor_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _search = TextEditingController();
  String _category = 'All';
  bool _grid = true;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _delete(BuildContext context, Product p) async {
    final ok = await confirmDialog(context, title: 'Delete product?', message: '"${p.name}" will be removed from your catalog.', confirm: 'Delete');
    if (!ok || !context.mounted) return;
    final store = StoreScope.read(context);
    final index = store.deleteProduct(p.id);
    showToast(context, '${p.name} deleted',
        icon: Icons.delete_rounded,
        color: AppColors.danger,
        action: SnackBarAction(label: 'UNDO', onPressed: () => store.restoreProduct(p, index)));
  }

  void _quickActions(BuildContext context, Product p) {
    final canEdit = AuthScope.read(context).can(Permission.manageProducts);
    showGlassSheet(context, builder: (ctx) {
      Widget tile(IconData icon, String label, Color color, VoidCallback onTap) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              radius: 20,
              onTap: () {
                Navigator.pop(ctx);
                onTap();
              },
              child: Row(children: [TintIcon(icon: icon, color: color), const SizedBox(width: 14), Text(label, style: AppText.title)]),
            ),
          );
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              ProductArt(product: p, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: AppText.title),
                  Text('${p.sku} · ${money(p.price)}', style: AppText.caption),
                ]),
              ),
            ]),
            const SizedBox(height: 18),
            tile(Icons.visibility_rounded, 'View details', AppColors.info,
                () => Navigator.push(context, depthRoute(ProductDetailScreen(productId: p.id)))),
            if (canEdit) ...[
              tile(Icons.edit_rounded, 'Edit product', AppColors.primary,
                  () => Navigator.push(context, depthRoute(ProductEditorScreen(product: p)))),
              tile(p.active ? Icons.pause_circle_rounded : Icons.play_circle_rounded, p.active ? 'Unpublish' : 'Publish', AppColors.warning,
                  () => StoreScope.read(context).updateProduct(p.copyWith(active: !p.active))),
              tile(Icons.delete_rounded, 'Delete', AppColors.danger, () => _delete(context, p)),
            ],
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final canEdit = AuthScope.of(context).can(Permission.manageProducts);
    final all = store.products;
    final filtered = all
        .where((p) => _category == 'All' || p.category == _category)
        .where((p) => _query.isEmpty || p.name.toLowerCase().contains(_query) || p.sku.toLowerCase().contains(_query))
        .toList();
    final featured = store.topProducts.take(6).toList();
    final cats = ['All', ...AdminStore.categories];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        PremiumSliverHeader(
          title: 'Products',
          subtitle: '${all.length} items · ${all.where((p) => p.active).length} live',
          actions: [
            CircleIconButton(
              icon: _grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
              onTap: () => setState(() => _grid = !_grid),
            ),
            if (canEdit)
              CircleIconButton(
                icon: Icons.add_rounded,
                color: AppColors.secondary,
                onTap: () => Navigator.push(context, depthRoute(const ProductEditorScreen())),
              ),
          ],
        ),
        if (_query.isEmpty && _category == 'All')
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
                  child: Text('BESTSELLERS', style: AppText.label),
                ),
                _CoverFlow(products: featured),
              ],
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 14),
            child: GlassSearchField(
              controller: _search,
              hint: 'Search name or SKU',
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: FilterPills<String>(
            items: cats,
            selected: _category,
            labelOf: (c) => c,
            countOf: (c) => c == 'All' ? all.length : all.where((p) => p.category == c).length,
            onChanged: (c) => setState(() => _category = c),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        if (filtered.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(icon: Icons.search_off_rounded, title: 'No products found', message: 'Try a different search or category.'),
          )
        else if (_grid)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.66,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => Entry(
                  key: ValueKey('g-${filtered[i].id}-$_category'),
                  index: i,
                  child: _ProductGridCard(
                    product: filtered[i],
                    onLongPress: () => _quickActions(context, filtered[i]),
                  ),
                ),
                childCount: filtered.length,
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = filtered[i];
                final tile = Entry(
                  key: ValueKey('l-${p.id}'),
                  index: i,
                  offset: const Offset(30, 0),
                  child: _ProductListTile(product: p, onLongPress: () => _quickActions(context, p)),
                );
                if (!canEdit) return tile;
                return Dismissible(
                  key: ValueKey('d-${p.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(colors: [Colors.transparent, AppColors.danger.withValues(alpha: 0.7)]),
                    ),
                    child: const Icon(Icons.delete_sweep_rounded, color: Colors.white),
                  ),
                  confirmDismiss: (_) async {
                    _delete(context, p);
                    return false;
                  },
                  child: tile,
                );
              },
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: navClearance(context))),
      ],
    );
  }
}

// ─────────────────────────── 3D cover flow carousel ───────────────────────────

class _CoverFlow extends StatefulWidget {
  const _CoverFlow({required this.products});
  final List<Product> products;
  @override
  State<_CoverFlow> createState() => _CoverFlowState();
}

class _CoverFlowState extends State<_CoverFlow> {
  final _pc = PageController(viewportFraction: 0.58, initialPage: 1);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 270,
      child: PageView.builder(
        controller: _pc,
        physics: const BouncingScrollPhysics(),
        itemCount: widget.products.length,
        itemBuilder: (context, i) => AnimatedBuilder(
          animation: _pc,
          builder: (context, child) {
            final page = _pc.hasClients && _pc.position.haveDimensions ? _pc.page! : 1.0;
            final d = (i - page).clamp(-1.5, 1.5);
            final m = Matrix4.identity()
              ..setEntry(3, 2, 0.0016)
              ..rotateY(-d * 0.75);
            return Opacity(
              opacity: (1 - d.abs() * 0.35).clamp(0.3, 1.0),
              child: Transform.translate(
                offset: Offset(-d * 22, d.abs() * 18),
                child: Transform(
                  alignment: d > 0 ? Alignment.centerLeft : Alignment.centerRight,
                  transform: m,
                  child: Transform.scale(scale: 1 - d.abs() * 0.14, child: child),
                ),
              ),
            );
          },
          child: _FeaturedCard(product: widget.products[i]),
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => Navigator.push(context, depthRoute(ProductDetailScreen(productId: product.id, heroPrefix: 'feat'))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: [BoxShadow(color: product.colors.first.withValues(alpha: 0.45), blurRadius: 30, offset: const Offset(0, 16), spreadRadius: -8)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ProductArt(product: product, size: 400, radius: 0, iconScale: 0.3, heroTag: 'feat-${product.id}'),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)],
                      stops: const [0.45, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: AppText.title.copyWith(color: Colors.white), maxLines: 2),
                      const SizedBox(height: 6),
                      Row(children: [
                        Text(money(product.price, decimals: 0), style: AppText.h2.copyWith(color: Colors.white, fontSize: 18)),
                        const Spacer(),
                        const Icon(Icons.star_rounded, color: AppColors.warning, size: 16),
                        Text(' ${product.rating.toStringAsFixed(1)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── Grid & list tiles ───────────────────────────

class _ProductGridCard extends StatelessWidget {
  const _ProductGridCard({required this.product, required this.onLongPress});
  final Product product;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Pressable(
      onTap: () => Navigator.push(context, depthRoute(ProductDetailScreen(productId: p.id))),
      onLongPress: onLongPress,
      child: GlassCard(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  children: [
                    ProductArt(product: p, size: c.maxWidth, radius: 18, heroTag: 'grid-${p.id}'),
                    if (p.discountPercent != null)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(8)),
                          child: Text('-${p.discountPercent!.round()}%', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                        ),
                      ),
                    if (!p.active)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                          child: const Text('DRAFT', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(p.name, style: AppText.title.copyWith(fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(p.category, style: AppText.caption.copyWith(fontSize: 11)),
            const SizedBox(height: 8),
            Row(children: [
              Text(money(p.price, decimals: 0), style: AppText.title.copyWith(color: AppColors.textPrimary)),
              const Spacer(),
              StatusChip(label: p.stock == 0 ? 'Out' : '${p.stock}', color: p.stockLevel.color, dense: true),
            ]),
            const SizedBox(height: 8),
            GlowProgressBar(value: math.min(1, p.stock / 200), colors: [p.stockLevel.color, p.stockLevel.color.withValues(alpha: 0.6)], height: 4),
          ],
        ),
      ),
    );
  }
}

class _ProductListTile extends StatelessWidget {
  const _ProductListTile({required this.product, required this.onLongPress});
  final Product product;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Pressable(
      onTap: () => Navigator.push(context, depthRoute(ProductDetailScreen(productId: p.id))),
      onLongPress: onLongPress,
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        radius: 22,
        child: Row(
          children: [
            ProductArt(product: p, size: 64, heroTag: 'grid-${p.id}'),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: AppText.title.copyWith(fontSize: 14.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('${p.sku} · ${p.sold} sold', style: AppText.caption),
                  const SizedBox(height: 8),
                  StatusChip(label: p.stockLevel.label, color: p.stockLevel.color, dense: true),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(money(p.price, decimals: 0), style: AppText.title),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
                  Text(' ${p.rating.toStringAsFixed(1)}', style: AppText.caption),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
