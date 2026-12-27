import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../data/catalog.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import 'notifications_screen.dart';

class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pending = state.pendingModeration;
    final unread = state.unreadCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modération'),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => guard(context, context.read<AppState>().refresh),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFF7C3AED).withOpacity(0.25)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_outlined, color: Color(0xFF7C3AED)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Les signalements sensibles (abus d'autorité, corruption) sont vérifiés ici avant d'être envoyés à l'organisme de contrôle. L'identité des auteurs anonymes n'est jamais affichée.",
                      style: TextStyle(height: 1.4, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            SectionTitle('À vérifier (${pending.length})'),
            if (pending.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: EmptyState(
                  icon: Icons.task_alt_rounded,
                  title: 'Tout est à jour',
                  message: 'Aucun signalement en attente de vérification.',
                ),
              )
            else
              for (final r in pending)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CategoryAvatar(r.category, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.category.name,
                                    style: TextStyle(
                                        color: r.category.color,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13)),
                                Text(
                                  '${r.displayAuthor} · ${timeAgo(r.createdAt)}',
                                  style: const TextStyle(
                                      color: kMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(r.title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(r.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: kMuted, height: 1.35)),
                      const SizedBox(height: 6),
                      Text(
                        'Destinataire après validation : ${organismOf(r.category).name}',
                        style: const TextStyle(fontSize: 12.5, color: kMuted),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => guard(
                                  context,
                                  () => context.read<AppState>().moderate(r,
                                      approve: false,
                                      reason:
                                          'Preuves insuffisantes ou contenu non conforme à la charte')),
                              child: const Text('Refuser'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: kSuccess),
                              onPressed: () => guard(context, () async {
                                await context
                                    .read<AppState>()
                                    .moderate(r, approve: true);
                                if (!context.mounted) return;
                                showMessage(context,
                                    'Validé et transmis à ${organismOf(r.category).name}.');
                              }),
                              child: const Text('Valider'),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => openReport(context, r.id),
                        child: const Text('Voir le détail'),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
