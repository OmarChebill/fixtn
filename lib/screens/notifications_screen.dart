import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final Set<String> _unreadAtOpen;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _unreadAtOpen =
        state.myNotifications.where((n) => !n.read).map((n) => n.id).toSet();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().markAllRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AppState>().myNotifications;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_off_outlined,
              title: 'Aucune notification',
              message: 'Vous serez averti à chaque changement de statut.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = list[i];
                final isNew = _unreadAtOpen.contains(n.id);
                return Material(
                  color: isNew ? kBrand.withOpacity(0.06) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: isNew ? kBrand.withOpacity(0.3) : kBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: n.reportId == null
                        ? null
                        : () => openReport(context, n.reportId!),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: n.color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(n.icon, color: n.color, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 3),
                                Text(n.body,
                                    style: const TextStyle(
                                        color: kMuted, height: 1.35)),
                                const SizedBox(height: 6),
                                Text(timeAgo(n.date),
                                    style: const TextStyle(
                                        color: kMuted, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
