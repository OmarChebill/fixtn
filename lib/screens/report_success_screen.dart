import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/catalog.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'report_detail_screen.dart';

class ReportSuccessScreen extends StatefulWidget {
  final String reportId;
  const ReportSuccessScreen({super.key, required this.reportId});

  @override
  State<ReportSuccessScreen> createState() => _ReportSuccessScreenState();
}

class _ReportSuccessScreenState extends State<ReportSuccessScreen> {
  int _step = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 750), (t) {
      if (!mounted) return;
      setState(() => _step++);
      if (_step >= 4) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = context.read<AppState>().reportById(widget.reportId);
    if (report == null) {
      return const Scaffold(body: Center(child: Text('Signalement introuvable')));
    }
    final org = organismOf(report.category);
    final sensitive = report.category.sensitive;

    final steps = <String>[
      'Signalement enregistré (${report.id})',
      'Catégorie analysée : ${report.category.name}',
      sensitive
          ? 'Envoyé à un modérateur pour vérification'
          : 'Transmis à ${org.name}',
      sensitive
          ? 'Gardé privé (cas sensible)'
          : 'Publié dans le fil public',
    ];
    final done = _step >= steps.length;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (context, v, child) =>
                      Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      color: kSuccess.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 64, color: kSuccess),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Signalement envoyé !',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Merci de contribuer à améliorer votre quartier.',
                  style: TextStyle(color: kMuted),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kBorder),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                child: i < _step
                                    ? const Icon(Icons.check_circle_rounded,
                                        key: ValueKey('ok'), color: kSuccess)
                                    : (i == _step
                                        ? const SizedBox(
                                            key: ValueKey('wait'),
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2.5),
                                          )
                                        : const Icon(
                                            Icons.radio_button_unchecked,
                                            key: ValueKey('todo'),
                                            color: kBorder)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 250),
                                  opacity: i <= _step ? 1 : 0.4,
                                  child: Text(steps[i],
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: done ? 1 : 0,
                  child: IgnorePointer(
                    ignoring: !done,
                    child: Column(
                      children: [
                        BigButton(
                          label: 'Voir mon signalement',
                          icon: Icons.visibility_outlined,
                          onPressed: () {
                            final nav = Navigator.of(context);
                            nav.popUntil((r) => r.isFirst);
                            nav.push(MaterialPageRoute(
                              builder: (_) =>
                                  ReportDetailScreen(reportId: report.id),
                            ));
                          },
                        ),
                        const SizedBox(height: 10),
                        BigButton(
                          label: "Retour à l'accueil",
                          outlined: true,
                          onPressed: () => Navigator.of(context)
                              .popUntil((r) => r.isFirst),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
