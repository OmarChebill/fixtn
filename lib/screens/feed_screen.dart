import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../data/catalog.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import 'emergency_screen.dart';
import 'notifications_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String _filter = 'all';
  String _query = '';
  bool _byPriority = true;

  List<Report> _apply(List<Report> all) {
    final q = searchKey(_query.trim());
    final list = all.where((r) {
      if (!searchKey('${r.id} ${r.title} ${r.description} ${r.address}').contains(q)) {
        return false;
      }
      if (_filter == 'all') return true;
      if (_filter == 'urgent') return r.urgency == Urgency.critique;
      return r.category.id == _filter;
    }).toList();

    list.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      return _byPriority
          ? b.priorityScore.compareTo(a.priorityScore)
          : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.publicFeed;
    final list = _apply(all);
    final firstName = state.user!.name.split(' ').first;
    final open = all.where((r) => r.isOpen).length;
    final urgent = all.where((r) => r.urgency == Urgency.critique).length;
    final solved = all.where((r) => r.status == ReportStatus.resolu).length;
    final unread = state.unreadCount;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          children: [
            FixTnLogo(size: 32),
            SizedBox(width: 10),
            Text('FixTn'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: "Numéros d'urgence",
            icon: const Icon(Icons.sos_rounded, color: kUrgent),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EmergencyScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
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
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
          children: [
            Text(
              'Bonjour, $firstName',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            const Text(
              'Les problèmes autour de vous à Sousse',
              style: TextStyle(color: kMuted),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Stat(label: 'Ouverts', value: '$open', color: kBrand),
                const SizedBox(width: 10),
                _Stat(label: 'Urgents', value: '$urgent', color: kUrgent),
                const SizedBox(width: 10),
                _Stat(label: 'Résolus', value: '$solved', color: kSuccess),
              ],
            ),
            const SizedBox(height: 16),
            SearchBox(
              hint: 'Rechercher un problème, une rue…',
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _chip('Tous', 'all'),
                  _chip('Urgents', 'urgent', icon: Icons.local_fire_department_rounded),
                  for (final c in categories.where((c) => !c.sensitive))
                    _chip(c.name, c.id, icon: c.icon),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Trier par',
                    style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Priorité'),
                  selected: _byPriority,
                  onSelected: (_) => setState(() => _byPriority = true),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Récents'),
                  selected: !_byPriority,
                  onSelected: (_) => setState(() => _byPriority = false),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Aucun signalement',
                  message: "Aucun problème ne correspond à votre recherche.",
                ),
              )
            else
              for (final r in list) ReportCard(report: r),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, String id, {IconData? icon}) {
    final selected = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: icon == null
            ? null
            : Icon(icon, size: 16, color: selected ? kBrand : kMuted),
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = id),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(label,
                style: const TextStyle(color: kMuted, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
