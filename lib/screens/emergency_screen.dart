import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../data/catalog.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  Future<void> _call(BuildContext context, String number) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await launchUrl(Uri(scheme: 'tel', path: number));
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text('Appel impossible sur cet appareil (numéro : $number).')),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text('Appel impossible sur cet appareil (numéro : $number).')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Numéros d'urgence")),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kUrgent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kUrgent.withOpacity(0.3)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: kUrgent),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "En cas de danger immédiat, appelez directement. Un signalement dans FixTn ne remplace pas un appel d'urgence.",
                    style: TextStyle(height: 1.4, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final e in emergencyNumbers)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: kUrgent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      e['number']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e['name']!,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(e['desc']!,
                            style: const TextStyle(color: kMuted, fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: kSuccess),
                    onPressed: () => _call(context, e['number']!),
                    icon: const Icon(Icons.call_rounded),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
