import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';
import '../../data/auth_controller.dart';
import '../../data/models.dart';
import 'customer_detail_screen.dart';
import 'inquiry_detail_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key, this.initialSegment = 0, this.standalone = false});
  final int initialSegment;
  final bool standalone;
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  late int _seg = widget.initialSegment;
  final _search = TextEditingController();
  String _q = '';
  InquiryStatus? _inqFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final auth = AuthScope.of(context);
    final canCustomers = auth.can(Permission.viewCustomers);
    final canInquiries = auth.can(Permission.manageInquiries);
    if (!canCustomers && !canInquiries) return _wrap(RestrictedView(section: 'Customers', role: auth.user!.role));

    final customers = store.customers.where((c) => _q.isEmpty || c.name.toLowerCase().contains(_q) || c.email.contains(_q)).toList();
    final inquiries = store.inquiries.where((i) => _inqFilter == null || i.status == _inqFilter).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final body = CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        PremiumSliverHeader(
          title: _seg == 0 ? 'Customers' : 'Inquiries',
          subtitle: _seg == 0 ? '${store.customers.length} shoppers · ${store.customers.where((c) => c.active).length} active' : '${store.openInquiries} need attention',
          leading: widget.standalone ? CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)) : null,
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            child: SegmentedPills(
              labels: const ['Customers', 'Inquiries'],
              icons: const [Icons.people_alt_rounded, Icons.forum_rounded],
              index: _seg,
              onChanged: (i) => setState(() => _seg = i),
            ),
          ),
        ),
        if (_seg == 0 && !canCustomers || _seg == 1 && !canInquiries)
          SliverFillRemaining(hasScrollBody: false, child: RestrictedView(section: _seg == 0 ? 'Customer data' : 'Inquiries', role: auth.user!.role))
        else if (_seg == 0) ...[
          SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text('TOP SPENDERS', style: AppText.label)),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: 8,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, i) {
                    final c = store.customers[i];
                    return Entry(
                      index: i,
                      offset: const Offset(30, 0),
                      child: Pressable(
                        onTap: () => Navigator.push(context, depthRoute(CustomerDetailScreen(customerId: c.id))),
                        child: Column(children: [
                          GradientAvatar(imageUrl: c.avatarUrl, name: c.name, colors: c.tier.colors, size: 60, ring: true),
                          const SizedBox(height: 6),
                          Text(c.name.split(' ').first, style: AppText.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                          Text(compactMoney(c.totalSpent), style: AppText.caption.copyWith(fontSize: 10)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 14),
                child: GlassSearchField(controller: _search, hint: 'Search customers', onChanged: (v) => setState(() => _q = v.trim().toLowerCase())),
              ),
            ]),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.separated(
              itemCount: customers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => Entry(key: ValueKey('c-${customers[i].id}'), index: i, child: _CustomerTile(customer: customers[i])),
            ),
          ),
        ] else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: FilterPills<InquiryStatus?>(
                items: [null, ...InquiryStatus.values],
                selected: _inqFilter,
                labelOf: (s) => s?.label ?? 'All',
                countOf: (s) => s == null ? store.inquiries.length : store.inquiries.where((i) => i.status == s).length,
                colorOf: (s) => s?.color ?? AppColors.primary,
                onChanged: (s) => setState(() => _inqFilter = s),
              ),
            ),
          ),
          if (inquiries.isEmpty)
            const SliverToBoxAdapter(child: EmptyState(icon: Icons.mark_chat_read_rounded, title: 'Inbox zero', message: 'Every customer has been taken care of.'))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.separated(
                itemCount: inquiries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => Entry(key: ValueKey('i-${inquiries[i].id}-$_inqFilter'), index: i, child: InquiryTile(inquiry: inquiries[i])),
              ),
            ),
        ],
        SliverToBoxAdapter(child: SizedBox(height: widget.standalone ? 40 : navClearance(context))),
      ],
    );
    return _wrap(body);
  }

  Widget _wrap(Widget child) => widget.standalone ? Scaffold(body: AuroraBackground(intensity: 0.6, child: child)) : child;
}

class _CustomerTile extends StatelessWidget {
  const _CustomerTile({required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      onTap: () => Navigator.push(context, depthRoute(CustomerDetailScreen(customerId: c.id))),
      child: Row(children: [
        GradientAvatar(imageUrl: c.avatarUrl, name: c.name, colors: c.colors, size: 46, online: c.active),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(c.name, style: AppText.title.copyWith(fontSize: 14.5), overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              _TierBadge(tier: c.tier),
            ]),
            const SizedBox(height: 3),
            Text('${c.city} · ${c.orders} orders', style: AppText.caption),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(money(c.totalSpent, decimals: 0), style: AppText.title.copyWith(fontSize: 14)),
          Text('lifetime', style: AppText.caption.copyWith(fontSize: 10)),
        ]),
      ]),
    );
  }
}

class _TierBadge extends StatelessWidget {
  const _TierBadge({required this.tier});
  final CustomerTier tier;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(gradient: LinearGradient(colors: tier.colors), borderRadius: BorderRadius.circular(6)),
        child: Text(tier.label.toUpperCase(),
            style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.6, color: tier == CustomerTier.silver ? const Color(0xFF14172B) : Colors.white)),
      );
}

class InquiryTile extends StatelessWidget {
  const InquiryTile({super.key, required this.inquiry});
  final Inquiry inquiry;

  @override
  Widget build(BuildContext context) {
    final q = inquiry;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      borderColor: q.priority == Priority.high && q.status != InquiryStatus.resolved ? AppColors.danger.withValues(alpha: 0.35) : null,
      onTap: () => Navigator.push(context, depthRoute(InquiryDetailScreen(inquiryId: q.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GradientAvatar(imageUrl: q.customer.avatarUrl, name: q.customer.name, colors: q.customer.colors, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.customer.name, style: AppText.title.copyWith(fontSize: 13.5)),
              Text('${q.id} · ${timeAgo(q.updatedAt)}', style: AppText.caption.copyWith(fontSize: 11)),
            ]),
          ),
          StatusChip(label: q.status.label, color: q.status.color, dense: true, pulse: q.status == InquiryStatus.open),
        ]),
        const SizedBox(height: 10),
        Text(q.subject, style: AppText.title.copyWith(fontSize: 14.5)),
        const SizedBox(height: 3),
        Text(q.messages.last.text, style: AppText.body.copyWith(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.flag_rounded, size: 14, color: q.priority.color),
          const SizedBox(width: 4),
          Text('${q.priority.label} priority', style: AppText.caption.copyWith(color: q.priority.color, fontWeight: FontWeight.w700)),
          const Spacer(),
          Icon(Icons.chat_bubble_outline_rounded, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 4),
          Text('${q.messages.length}', style: AppText.caption),
        ]),
      ]),
    );
  }
}
