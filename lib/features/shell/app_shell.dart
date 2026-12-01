import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import '../customers/customers_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../inventory/inventory_screen.dart';
import '../more/more_screen.dart';
import '../orders/orders_screen.dart';
import '../products/products_screen.dart';

enum AppTab { dashboard, products, orders, customers, inventory, inquiries, more }

class _TabSpec {
  const _TabSpec(this.tab, this.label, this.icon, this.activeIcon);
  final AppTab tab;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const _specs = {
  AppTab.dashboard: _TabSpec(AppTab.dashboard, 'Home', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
  AppTab.products: _TabSpec(AppTab.products, 'Products', Icons.inventory_2_outlined, Icons.inventory_2_rounded),
  AppTab.orders: _TabSpec(AppTab.orders, 'Orders', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  AppTab.customers: _TabSpec(AppTab.customers, 'Customers', Icons.people_alt_outlined, Icons.people_alt_rounded),
  AppTab.inventory: _TabSpec(AppTab.inventory, 'Stock', Icons.warehouse_outlined, Icons.warehouse_rounded),
  AppTab.inquiries: _TabSpec(AppTab.inquiries, 'Inbox', Icons.forum_outlined, Icons.forum_rounded),
  AppTab.more: _TabSpec(AppTab.more, 'More', Icons.grid_view_outlined, Icons.grid_view_rounded),
};

/// Tabs are tailored to each role so people only see what they can use.
List<AppTab> tabsFor(UserRole role) => switch (role) {
      UserRole.admin => [AppTab.dashboard, AppTab.products, AppTab.orders, AppTab.customers, AppTab.more],
      UserRole.vendor => [AppTab.dashboard, AppTab.products, AppTab.orders, AppTab.inventory, AppTab.more],
      UserRole.support => [AppTab.dashboard, AppTab.orders, AppTab.customers, AppTab.inquiries, AppTab.more],
    };

/// Lets descendants switch tabs (e.g. "View all orders" on the dashboard).
class ShellNav extends InheritedWidget {
  const ShellNav({super.key, required this.goTo, required super.child});
  final ValueChanged<AppTab> goTo;
  static ShellNav? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<ShellNav>();
  @override
  bool updateShouldNotify(covariant ShellNav oldWidget) => false;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final _visited = <int>{0};
  AdminStore? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store ??= StoreScope.read(context)..startLive();
  }

  @override
  void dispose() {
    _store?.stopLive();
    super.dispose();
  }

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  Widget _page(AppTab t) => switch (t) {
        AppTab.dashboard => const DashboardScreen(),
        AppTab.products => const ProductsScreen(),
        AppTab.orders => const OrdersScreen(),
        AppTab.customers => const CustomersScreen(),
        AppTab.inquiries => const CustomersScreen(initialSegment: 1),
        AppTab.inventory => const InventoryScreen(),
        AppTab.more => const MoreScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();
    final tabs = tabsFor(user.role);
    final store = StoreScope.of(context);

    return ShellNav(
      goTo: (t) {
        final i = tabs.indexOf(t);
        if (i >= 0) _select(i);
      },
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _select(0);
        },
        child: Scaffold(
          extendBody: true,
          body: AuroraBackground(
            intensity: 0.55,
            child: Stack(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  if (_visited.contains(i))
                    Positioned.fill(
                      child: IgnorePointer(
                        ignoring: i != _index,
                        child: AnimatedOpacity(
                          opacity: i == _index ? 1 : 0,
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOut,
                          child: AnimatedScale(
                            scale: i == _index ? 1 : 0.97,
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            // Pause the hidden tab's own animations, but not the fade itself.
                            child: TickerMode(enabled: i == _index, child: _page(tabs[i])),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          bottomNavigationBar: _FloatingNavBar(
            tabs: [for (final t in tabs) _specs[t]!],
            index: _index,
            onSelect: _select,
            badges: {
              AppTab.orders: store.pendingOrders,
              AppTab.inquiries: store.openInquiries,
              AppTab.inventory: store.lowStock.length,
            },
          ),
        ),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.tabs, required this.index, required this.onSelect, required this.badges});
  final List<_TabSpec> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final Map<AppTab, int> badges;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final n = tabs.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom > 0 ? bottom : 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: AppColors.isDark ? Colors.black.withValues(alpha: 0.5) : const Color(0x261A1F3D), blurRadius: 30, offset: const Offset(0, 14))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              height: 72,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.surfaceHigh.withValues(alpha: 0.78), AppColors.bgElevated.withValues(alpha: 0.86)],
                ),
                border: Border.all(color: AppColors.strokeStrong.withValues(alpha: 0.6)),
              ),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutBack,
                    alignment: Alignment(-1 + 2 * index / (n - 1), 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(23),
                            gradient: AppColors.primaryGradient,
                            boxShadow: [
                              BoxShadow(color: AppColors.primary.withValues(alpha: 0.6), blurRadius: 18, spreadRadius: -2),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < n; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelect(i),
                            child: _NavItem(spec: tabs[i], active: i == index, badge: badges[tabs[i].tab] ?? 0),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.spec, required this.active, required this.badge});
  final _TabSpec spec;
  final bool active;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedScale(
              scale: active ? 1.12 : 1,
              duration: const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Icon(active ? spec.activeIcon : spec.icon,
                    key: ValueKey(active), size: 23, color: active ? Colors.white : AppColors.textMuted),
              ),
            ),
            if (badge > 0 && !active)
              Positioned(
                right: -8,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.bgElevated, width: 1.5),
                  ),
                  child: Text('$badge', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? Colors.white : AppColors.textMuted,
          ),
          child: Text(spec.label, maxLines: 1, overflow: TextOverflow.clip),
        ),
      ],
    );
  }
}

/// Small helper for permission-gated actions.
extension AuthGate on BuildContext {
  bool can(Permission p) => AuthScope.read(this).can(p);
}

/// Pulse used by header badges etc.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key});
  @override
  Widget build(BuildContext context) => const PulseDot(color: AppColors.success, size: 7);
}
