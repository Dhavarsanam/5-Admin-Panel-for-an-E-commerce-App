import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import '../analytics/analytics_screen.dart';
import '../customers/customers_screen.dart';
import '../inventory/inventory_screen.dart';
import '../promotions/promotions_screen.dart';
import 'profile_sheet.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final store = StoreScope.of(context);
    final user = auth.user!;
    final modules = <_Module>[
      _Module('Inventory', '${store.lowStock.length} alerts', Icons.warehouse_rounded, AppColors.palettes[2], Permission.manageInventory,
          () => const InventoryScreen(standalone: true)),
      _Module('Promotions', '${store.promotions.where((p) => p.active).length} live', Icons.local_offer_rounded, AppColors.palettes[1], Permission.managePromotions,
          () => const PromotionsScreen()),
      _Module('Analytics', 'Sales insights', Icons.insights_rounded, AppColors.palettes[0], Permission.viewAnalytics, () => const AnalyticsScreen()),
      _Module('Customers', '${store.customers.length} profiles', Icons.people_alt_rounded, AppColors.palettes[7], Permission.viewCustomers,
          () => const CustomersScreen(standalone: true)),
      _Module('Inquiries', '${store.openInquiries} open', Icons.forum_rounded, AppColors.palettes[5], Permission.manageInquiries,
          () => const CustomersScreen(standalone: true, initialSegment: 1)),
      _Module('Team & roles', '${AdminStore.team.length} members', Icons.admin_panel_settings_rounded, AppColors.palettes[4], Permission.manageTeam,
          () => const SettingsScreen(initialTeam: true)),
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        PremiumSliverHeader(
          title: 'Workspace',
          subtitle: 'Modules & settings',
          actions: [
            CircleIconButton(icon: Icons.settings_rounded, onTap: () => Navigator.push(context, depthRoute(const SettingsScreen()))),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Entry(
              child: Pressable(
                onTap: () => showGlassSheet(context, builder: (_) => const ProfileSheet()),
                child: AccessCard(user: user),
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader('Modules')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: 1.12),
            delegate: SliverChildBuilderDelegate(
              (context, i) => Entry(index: i, child: _ModuleTile(module: modules[i], allowed: auth.can(modules[i].permission))),
              childCount: modules.length,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: GhostButton(label: 'Sign out', icon: Icons.logout_rounded, color: AppColors.danger, height: 54, onTap: () => signOut(context)),
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.only(top: 22), child: DevelopedBy()),
        ),
        SliverToBoxAdapter(child: SizedBox(height: navClearance(context))),
      ],
    );
  }
}

class _Module {
  const _Module(this.title, this.subtitle, this.icon, this.colors, this.permission, this.builder);
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final Permission permission;
  final Widget Function() builder;
}

class _ModuleTile extends StatefulWidget {
  const _ModuleTile({required this.module, required this.allowed});
  final _Module module;
  final bool allowed;
  @override
  State<_ModuleTile> createState() => _ModuleTileState();
}

class _ModuleTileState extends State<_ModuleTile> {
  final _shake = GlobalKey<ShakeState>();

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    final ok = widget.allowed;
    return Shake(
      key: _shake,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        onTap: () {
          if (ok) {
            Navigator.push(context, depthRoute(m.builder()));
          } else {
            _shake.currentState?.shake();
            showToast(context, '${m.title} requires the ${_requiredRole(m.permission)} role',
                icon: Icons.lock_rounded, color: AppColors.danger);
          }
        },
        child: Opacity(
          opacity: ok ? 1 : 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                GlowIcon(icon: m.icon, colors: ok ? m.colors : [AppColors.surfaceHigh, AppColors.surface], size: 44),
                const Spacer(),
                Icon(ok ? Icons.arrow_outward_rounded : Icons.lock_rounded, size: 18, color: ok ? AppColors.textSecondary : AppColors.danger),
              ]),
              const Spacer(),
              Text(m.title, style: AppText.title),
              const SizedBox(height: 2),
              Text(ok ? m.subtitle : 'Restricted', style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }

  String _requiredRole(Permission p) {
    for (final r in UserRole.values) {
      if (rolePermissions[r]!.contains(p) && r != UserRole.admin) return r.label;
    }
    return UserRole.admin.label;
  }
}
