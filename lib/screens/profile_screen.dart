import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'emergency_screen.dart';
import 'notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _switchRole(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Changer de rôle (démo)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text(
                'Pour présenter chaque point de vue du système pendant la soutenance.',
                style: TextStyle(color: kMuted),
              ),
              const SizedBox(height: 10),
              for (final r in Role.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: kBrand.withOpacity(0.1),
                    child: Icon(r.icon, color: kBrand),
                  ),
                  title: Text(r.label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.read<AppState>().loginAs(r);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final u = state.user!;
    final myCount = state.reports.where((r) => r.authorId == u.id).length;
    final upGiven = state.reports.where((r) => r.upBy.contains(u.id)).length;
    final solved = state.reports
        .where((r) => r.authorId == u.id && r.status == ReportStatus.resolu)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kBrand, kBrandDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white,
                  child: Text(
                    u.name.isEmpty ? '?' : u.name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: kBrand,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(u.email,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${u.role.label} · ${u.commune}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (u.role == Role.citoyen) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                _MiniStat(value: '$myCount', label: 'Signalements'),
                const SizedBox(width: 10),
                _MiniStat(value: '$upGiven', label: 'UP donnés'),
                const SizedBox(width: 10),
                _MiniStat(value: '$solved', label: 'Résolus'),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                  state.online
                      ? Icons.cloud_done_outlined
                      : Icons.science_outlined,
                  size: 18,
                  color: state.online ? kSuccess : kMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.online
                      ? 'Connecté au serveur FixTn'
                      : 'Mode démo : données fictives, effacées à la fermeture',
                  style: const TextStyle(color: kMuted, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Tile(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            trailing: state.unreadCount > 0
                ? Badge(label: Text('${state.unreadCount}'))
                : null,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
          _Tile(
            icon: Icons.sos_rounded,
            title: "Numéros d'urgence",
            color: kUrgent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EmergencyScreen()),
            ),
          ),
          if (!state.online)
            _Tile(
              icon: Icons.swap_horiz_rounded,
              title: 'Changer de rôle (démo)',
              onTap: () => _switchRole(context),
            ),
          _Tile(
            icon: Icons.privacy_tip_outlined,
            title: 'Confidentialité et données',
            onTap: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Vos données'),
                content: const Text(
                  "• Données collectées : le strict nécessaire (identité, position, médias du signalement).\n\n"
                  "• Mode anonyme : votre identité n'est jamais affichée aux autres utilisateurs ni aux agents. Elle reste enregistrée de façon sécurisée pour limiter les abus.\n\n"
                  "• Les métadonnées de vos photos (GPS, appareil) sont supprimées.\n\n"
                  "• Vous pouvez supprimer un signalement tant qu'il n'est pas pris en charge.",
                  style: TextStyle(height: 1.4),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fermer'),
                  ),
                ],
              ),
            ),
          ),
          _Tile(
            icon: Icons.info_outline_rounded,
            title: 'À propos de FixTn',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'FixTn',
              applicationVersion: '1.0.0 (prototype)',
              applicationLegalese:
                  'Mini-projet de conception. Les signalements de démonstration sont fictifs.',
            ),
          ),
          const SizedBox(height: 8),
          _Tile(
            icon: Icons.logout_rounded,
            title: 'Se déconnecter',
            color: kUrgent,
            onTap: () => context.read<AppState>().logout(),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String value;
  final String label;
  const _MiniStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w900, color: kBrand)),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;
  final Widget? trailing;

  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color = kText,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: kBorder),
        ),
        child: ListTile(
          leading: Icon(icon, color: color == kText ? kBrand : color),
          title: Text(title,
              style: TextStyle(fontWeight: FontWeight.w700, color: color)),
          trailing: trailing ??
              const Icon(Icons.chevron_right_rounded, color: kMuted),
          onTap: onTap,
        ),
      ),
    );
  }
}
