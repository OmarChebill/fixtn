import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import 'admin_stats_screen.dart';
import 'admin_users_screen.dart';
import 'agent_dashboard_screen.dart';
import 'feed_screen.dart';
import 'map_screen.dart';
import 'moderation_screen.dart';
import 'my_reports_screen.dart';
import 'profile_screen.dart';
import 'report_form_screen.dart';

class _TabDef {
  final Widget page;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const _TabDef(this.page, this.icon, this.selectedIcon, this.label);
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  List<_TabDef> _tabsFor(Role role) {
    switch (role) {
      case Role.citoyen:
        return const [
          _TabDef(FeedScreen(), Icons.home_outlined, Icons.home_rounded, 'Fil'),
          _TabDef(MapScreen(), Icons.map_outlined, Icons.map_rounded, 'Carte'),
          _TabDef(MyReportsScreen(), Icons.assignment_outlined,
              Icons.assignment_rounded, 'Mes cas'),
          _TabDef(ProfileScreen(), Icons.person_outline_rounded,
              Icons.person_rounded, 'Profil'),
        ];
      case Role.agent:
        return const [
          _TabDef(AgentDashboardScreen(), Icons.dashboard_outlined,
              Icons.dashboard_rounded, 'Tableau de bord'),
          _TabDef(MapScreen(agentMode: true), Icons.map_outlined,
              Icons.map_rounded, 'Carte'),
          _TabDef(ProfileScreen(), Icons.person_outline_rounded,
              Icons.person_rounded, 'Profil'),
        ];
      case Role.moderateur:
        return const [
          _TabDef(ModerationScreen(), Icons.shield_outlined,
              Icons.shield_rounded, 'Modération'),
          _TabDef(ProfileScreen(), Icons.person_outline_rounded,
              Icons.person_rounded, 'Profil'),
        ];
      case Role.admin:
        return const [
          _TabDef(AdminStatsScreen(), Icons.bar_chart_outlined,
              Icons.bar_chart_rounded, 'Statistiques'),
          _TabDef(AdminUsersScreen(), Icons.group_outlined,
              Icons.group_rounded, 'Utilisateurs'),
          _TabDef(ProfileScreen(), Icons.person_outline_rounded,
              Icons.person_rounded, 'Profil'),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = context.select<AppState, Role>((s) => s.user!.role);
    final tabs = _tabsFor(role);
    final index = _index >= tabs.length ? 0 : _index;

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [for (final t in tabs) t.page],
      ),
      floatingActionButton: role == Role.citoyen
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReportFormScreen()),
              ),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text(
                'Signaler',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}
