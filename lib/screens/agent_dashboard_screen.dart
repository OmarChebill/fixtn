import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/catalog.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import 'notifications_screen.dart';

class AgentDashboardScreen extends StatefulWidget {
  const AgentDashboardScreen({super.key});

  @override
  State<AgentDashboardScreen> createState() => _AgentDashboardScreenState();
}

class _AgentDashboardScreenState extends State<AgentDashboardScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.agentReports;
    final org = organisms[state.agentOrganism]!;

    final toDo = all
        .where((r) =>
            r.status == ReportStatus.recu || r.status == ReportStatus.envoye)
        .toList();
    final inProgress =
        all.where((r) => r.status == ReportStatus.enCours).toList();
    final closed = all.where((r) => !r.isOpen).toList();
    final urgent = all.where((r) => r.urgency == Urgency.critique).toList();

    List<Report> list;
    switch (_filter) {
      case 1:
        list = toDo;
        break;
      case 2:
        list = inProgress;
        break;
      case 3:
        list = closed;
        break;
      default:
        list = List<Report>.from(all);
    }
    list.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      return b.priorityScore.compareTo(a.priorityScore);
    });

    final unread = state.unreadCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace agent'),
        actions: [
          if (!state.online)
            PopupMenuButton<String>(
              tooltip: 'Changer de service (démo)',
              icon: const Icon(Icons.swap_horiz_rounded),
              onSelected: (k) => context.read<AppState>().setAgentOrganism(k),
              itemBuilder: (_) => [
                for (final o in organisms.values)
                  PopupMenuItem(value: o.key, child: Text(o.name)),
              ],
            ),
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
            Row(
              children: [
                const Icon(Icons.apartment_rounded, size: 18, color: kBrand),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(org.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (urgent.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kUrgent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded,
                        color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${urgent.length} signalement(s) urgent(s) à traiter en priorité',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                _Kpi('À traiter', '${toDo.length}', const Color(0xFF0284C7)),
                const SizedBox(width: 10),
                _Kpi('En cours', '${inProgress.length}',
                    const Color(0xFFD97706)),
                const SizedBox(width: 10),
                _Kpi('Clos', '${closed.length}', kSuccess),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _chip('Tous (${all.length})', 0),
                  _chip('À traiter', 1),
                  _chip('En cours', 2),
                  _chip('Clos', 3),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 30),
                child: EmptyState(
                  icon: Icons.task_alt_rounded,
                  title: 'Tout est à jour',
                  message:
                      'Aucun signalement dans cette liste pour ce service.',
                ),
              )
            else
              for (final r in list) ReportCard(report: r, agentView: true),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, int id) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == id,
        onSelected: (_) => setState(() => _filter = id),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Kpi(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
