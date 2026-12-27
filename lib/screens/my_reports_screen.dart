import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import 'report_form_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.myReports;
    final open = all.where((r) => r.isOpen).toList();
    final done = all.where((r) => !r.isOpen).toList();
    final list = _tab == 0 ? all : (_tab == 1 ? open : done);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes signalements')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 0, label: Text('Tous (${all.length})')),
                  ButtonSegment(value: 1, label: Text('En cours (${open.length})')),
                  ButtonSegment(value: 2, label: Text('Clos (${done.length})')),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'Rien à afficher',
                    message:
                        'Vous n\'avez pas encore de signalement dans cette catégorie. Un problème dans votre quartier ?',
                    action: SizedBox(
                      width: 220,
                      child: BigButton(
                        label: 'Signaler',
                        icon: Icons.add_rounded,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ReportFormScreen()),
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    children: [
                      for (final r in list) ReportCard(report: r),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
