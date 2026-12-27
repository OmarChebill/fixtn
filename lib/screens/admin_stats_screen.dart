import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/catalog.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class AdminStatsScreen extends StatelessWidget {
  const AdminStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final byCat = state.countByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCount = byCat.isEmpty ? 1 : (byCat.first.value == 0 ? 1 : byCat.first.value);
    final byOrg = state.statsByOrganism.entries.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              _Kpi('Signalements', '${state.totalReports}', kBrand),
              const SizedBox(width: 10),
              _Kpi('Résolus', '${(state.resolutionRate * 100).round()} %', kSuccess),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Kpi('Délai moyen', '${state.avgResolutionDays.toStringAsFixed(1)} j',
                  const Color(0xFFD97706)),
              const SizedBox(width: 10),
              _Kpi('Urgents ouverts', '${state.urgentOpenCount}', kUrgent),
            ],
          ),
          const SectionTitle('Signalements par catégorie'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder),
            ),
            child: Column(
              children: [
                for (final e in byCat)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 118,
                          child: Text(e.key.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: e.value / maxCount),
                              duration: const Duration(milliseconds: 600),
                              builder: (context, v, _) => LinearProgressIndicator(
                                value: v,
                                minHeight: 12,
                                backgroundColor: kBorder,
                                valueColor: AlwaysStoppedAnimation(e.key.color),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 30,
                          child: Text('${e.value}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SectionTitle('Taux de résolution par service'),
          for (final e in byOrg)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.key.name,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('${e.value[1]} résolus sur ${e.value[0]}',
                            style: const TextStyle(color: kMuted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  Text(
                    e.value[0] == 0
                        ? '—'
                        : '${(e.value[1] / e.value[0] * 100).round()} %',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900, color: kBrand),
                  ),
                ],
              ),
            ),
          const SectionTitle('Règles de routage'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBorder),
            ),
            child: Column(
              children: [
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        CategoryAvatar(c, size: 30),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(c.name,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        const Icon(Icons.arrow_forward_rounded,
                            size: 16, color: kMuted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(organismOf(c).name,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                  color: kMuted, fontSize: 12.5)),
                        ),
                        const SizedBox(width: 8),
                        Text('seuil ${c.urgencyThreshold}',
                            style: const TextStyle(
                                fontSize: 11.5, color: kBrand, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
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
        padding: const EdgeInsets.all(16),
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
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
