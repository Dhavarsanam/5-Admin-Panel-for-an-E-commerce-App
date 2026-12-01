import 'dart:ui';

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

class InquiryDetailScreen extends StatefulWidget {
  const InquiryDetailScreen({super.key, required this.inquiryId});
  final String inquiryId;
  @override
  State<InquiryDetailScreen> createState() => _InquiryDetailScreenState();
}

class _InquiryDetailScreenState extends State<InquiryDetailScreen> {
  final _msg = TextEditingController();
  final _scroll = ScrollController();
  static const _templates = [
    'Thanks for your patience! I\'ve escalated this to our logistics team.',
    'I\'ve issued a full refund — you\'ll see it within 3–5 business days.',
    'A replacement is on its way with express shipping, on us.',
  ];

  @override
  void dispose() {
    _msg.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    StoreScope.read(context).replyInquiry(widget.inquiryId, text.trim());
    _msg.clear();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 120, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final q = store.inquiryById(widget.inquiryId);
    if (q == null) return const Scaffold(body: SizedBox.shrink());
    final canReply = AuthScope.of(context).can(Permission.manageInquiries);
    final top = MediaQuery.paddingOf(context).top;
    final resolved = q.status == InquiryStatus.resolved;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AuroraBackground(
        intensity: 0.5,
        child: Column(
          children: [
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.fromLTRB(12, top + 8, 12, 12),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.5),
                    border: Border(bottom: BorderSide(color: AppColors.stroke)),
                  ),
                  child: Row(children: [
                    CircleIconButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () => Navigator.pop(context)),
                    const SizedBox(width: 6),
                    GradientAvatar(imageUrl: q.customer.avatarUrl, name: q.customer.name, colors: q.customer.colors, size: 40, online: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(q.customer.name, style: AppText.title),
                        Text(q.subject, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                    if (canReply)
                      Pressable(
                        onTap: () {
                          store.setInquiryStatus(q.id, resolved ? InquiryStatus.inProgress : InquiryStatus.resolved);
                          showToast(context, resolved ? 'Ticket reopened' : 'Ticket resolved', icon: resolved ? Icons.refresh_rounded : Icons.task_alt_rounded);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: resolved ? null : const LinearGradient(colors: [AppColors.success, Color(0xFF00B4DB)]),
                            color: resolved ? AppColors.overlay.withValues(alpha: 0.06) : null,
                            border: Border.all(color: resolved ? AppColors.stroke : Colors.transparent),
                          ),
                          child: Row(children: [
                            Icon(resolved ? Icons.refresh_rounded : Icons.check_rounded, size: 16, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(resolved ? 'Reopen' : 'Resolve', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  Center(
                    child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      StatusChip(label: q.status.label, color: q.status.color, dense: true),
                      StatusChip(label: '${q.priority.label} priority', color: q.priority.color, icon: Icons.flag_rounded, dense: true),
                      if (q.orderId != null) StatusChip(label: q.orderId!, color: AppColors.info, icon: Icons.receipt_rounded, dense: true),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  for (var i = 0; i < q.messages.length; i++)
                    Entry(
                      key: ValueKey('m-$i'),
                      index: i,
                      offset: Offset(q.messages[i].fromAgent ? 40 : -40, 10),
                      child: _Bubble(message: q.messages[i], customer: q.customer),
                    ),
                  if (resolved)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Center(child: StatusChip(label: 'Marked resolved', color: AppColors.success, icon: Icons.task_alt_rounded)),
                    ),
                ],
              ),
            ),
            if (canReply)
              ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(12, 10, 12, MediaQuery.paddingOf(context).bottom + 10),
                    decoration: BoxDecoration(
                      color: AppColors.bg.withValues(alpha: 0.6),
                      border: Border(top: BorderSide(color: AppColors.stroke)),
                    ),
                    child: Column(children: [
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _templates.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) => Pressable(
                            onTap: () => _msg.text = _templates[i],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                color: AppColors.primary.withValues(alpha: 0.12),
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                              ),
                              child: Row(children: [
                                const Icon(Icons.auto_awesome_rounded, size: 13, color: AppColors.secondary),
                                const SizedBox(width: 6),
                                Text(['Escalate', 'Refund', 'Replace'][i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _msg,
                            minLines: 1,
                            maxLines: 4,
                            onSubmitted: _send,
                            style: TextStyle(color: AppColors.textPrimary),
                            decoration: const InputDecoration(hintText: 'Write a reply…', contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 14)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Pressable(
                          onTap: () => _send(_msg.text),
                          scale: 0.85,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.primaryGradient,
                              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.5), blurRadius: 16, spreadRadius: -2)],
                            ),
                            child: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.customer});
  final Message message;
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final me = message.fromAgent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: me ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!me) ...[GradientAvatar(imageUrl: customer.avatarUrl, name: customer.name, colors: customer.colors, size: 30), const SizedBox(width: 8)],
          Flexible(
            child: Column(
              crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: me ? AppColors.primaryGradient : null,
                    color: me ? null : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(22),
                      topRight: const Radius.circular(22),
                      bottomLeft: Radius.circular(me ? 22 : 6),
                      bottomRight: Radius.circular(me ? 6 : 22),
                    ),
                    border: me ? null : Border.all(color: AppColors.stroke),
                    boxShadow: me ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6), spreadRadius: -4)] : null,
                  ),
                  child: Text(message.text, style: AppText.body.copyWith(color: me ? Colors.white : AppColors.textPrimary, fontSize: 14)),
                ),
                const SizedBox(height: 4),
                Text('${me ? 'You' : customer.name.split(' ').first} · ${clock(message.at)}', style: AppText.caption.copyWith(fontSize: 10)),
              ],
            ),
          ),
          if (me) const SizedBox(width: 38),
        ],
      ),
    );
  }
}
