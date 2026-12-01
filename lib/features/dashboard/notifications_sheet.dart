import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/effects.dart';
import '../../data/admin_store.dart';

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final events = StoreScope.of(context).activity;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
            child: Row(children: [
              Expanded(child: Text('Notifications', style: AppText.h1)),
              Text('${events.length} events', style: AppText.caption),
            ]),
          ),
          Flexible(
            child: events.isEmpty
                ? const EmptyState(icon: Icons.notifications_off_rounded, title: 'All caught up', message: 'New activity will appear here in real time.')
                : ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
                    itemCount: events.length,
                    itemBuilder: (context, i) {
                      final e = events[i];
                      return Entry(
                        index: i,
                        step: 40,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            padding: const EdgeInsets.all(14),
                            radius: 20,
                            child: Row(children: [
                              TintIcon(icon: e.icon, color: e.color),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(e.title, style: AppText.title.copyWith(fontSize: 14)),
                                  Text(e.subtitle, style: AppText.caption, maxLines: 2),
                                ]),
                              ),
                              Text(timeAgo(e.at), style: AppText.caption.copyWith(fontSize: 11)),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
