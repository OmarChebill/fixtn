import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../data/catalog.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'report_edit_screen.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;
  const ReportDetailScreen({super.key, required this.reportId});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final _commentCtrl = TextEditingController();
  final _ratingCtrl = TextEditingController();
  int _stars = 0;
  bool _sending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    _ratingCtrl.dispose();
    super.dispose();
  }

  void _snack(String text, {Color? color}) =>
      showMessage(context, text, color: color);

  Future<bool> _run(Future<void> Function(AppState s) action,
      [String? success]) async {
    final ok = await guard(context, () => action(context.read<AppState>()));
    if (ok && success != null && mounted) _snack(success);
    return ok;
  }

  Future<void> _delete(Report r) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce signalement ?'),
        content: const Text('Cette action est définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kUrgent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (await _run((s) => s.deleteReport(r)) && mounted) {
      Navigator.of(context).pop();
      messenger
          .showSnackBar(const SnackBar(content: Text('Signalement supprimé.')));
    }
  }

  void _menu(String action, Report r) {
    switch (action) {
      case 'edit':
        Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ReportEditScreen(report: r)));
      case 'delete':
        _delete(r);
      case 'abuse':
        _run((s) => s.flagReport(r),
            'Merci. Le contenu sera examiné par un modérateur.');
    }
  }

  Future<String?> _askText(String title, String hint, {bool mandatory = true}) {
    var text = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          onChanged: (v) => text = v,
          maxLines: 3,
          maxLength: 300,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final t = text.trim();
              if (mandatory && t.isEmpty) return;
              Navigator.of(ctx).pop(t);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  void _repostSheet(Report report) {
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
              const Text('Republier ce problème',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text(
                'Seule la description publique est partagée, jamais les données personnelles.',
                style: TextStyle(color: kMuted, fontSize: 13),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1A0E7490),
                  child: Icon(Icons.repeat_rounded, color: kBrand),
                ),
                title: const Text('Republier dans FixTn',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Visible par vos voisins et abonnés'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _run((s) async {
                    final crossed = await s.repost(report);
                    if (!mounted) return;
                    _snack(
                      crossed
                          ? "Republié. Seuil atteint : le problème est maintenant URGENT."
                          : 'Problème republié. Merci de relayer !',
                      color: crossed ? kUrgent : null,
                    );
                  });
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1A0E7490),
                  child: Icon(Icons.link_rounded, color: kBrand),
                ),
                title: const Text('Copier le lien',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await Clipboard.setData(
                      ClipboardData(text: 'https://fixtn.tn/s/${report.id}'));
                  _snack('Lien copié dans le presse-papiers.');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1A16A34A),
                  child: Icon(Icons.share_rounded, color: kSuccess),
                ),
                title: const Text('Partager sur WhatsApp / Facebook',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Simulation dans le prototype'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _snack('Partage externe simulé.');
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
    final report = state.reportById(widget.reportId);

    if (report == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Signalement introuvable',
          message: "Ce signalement n'existe plus.",
        ),
      );
    }

    final user = state.user!;
    final role = user.role;
    final c = report.category;
    final org = organismOf(c);
    final isAuthor = report.authorId == user.id;
    final photos = <ImageProvider>[
      for (final p in report.photos) MemoryImage(p),
      for (final url in report.photoUrls)
        NetworkImage(url, headers: state.photoHeaders),
    ];
    final showPriority = report.isOpen && !c.sensitive;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: photos.isEmpty ? 150 : 250,
            backgroundColor: c.color,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            titleTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
            title: Text(report.id),
            actions: [
              if (isAuthor ? report.isEditable : report.isPublic)
                PopupMenuButton<String>(
                  onSelected: (v) => _menu(v, report),
                  itemBuilder: (_) => isAuthor
                      ? const [
                          PopupMenuItem(value: 'edit', child: Text('Modifier')),
                          PopupMenuItem(
                              value: 'delete', child: Text('Supprimer')),
                        ]
                      : const [
                          PopupMenuItem(
                            value: 'abuse',
                            child: Text('Signaler un contenu abusif'),
                          ),
                        ],
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: photos.isEmpty
                  ? Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [c.color, c.color.withOpacity(0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Icon(c.icon,
                            size: 76, color: Colors.white.withOpacity(0.55)),
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView(
                          children: [
                            for (final p in photos)
                              Image(
                                image: p,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image_outlined,
                                      size: 48, color: Colors.white70),
                                ),
                              ),
                          ],
                        ),
                        const IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: [Colors.black54, Colors.transparent],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(report.status),
                      UrgencyBadge(report.urgency),
                      Text(c.name,
                          style: TextStyle(
                              color: c.color,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _card(Column(
                    children: [
                      _row(Icons.person_outline_rounded, 'Auteur',
                          report.displayAuthor),
                      _row(Icons.schedule_rounded, 'Publié',
                          formatDate(report.createdAt)),
                      _row(Icons.place_outlined, 'Lieu', report.address),
                      _row(
                        Icons.alt_route_rounded,
                        'Service concerné',
                        report.status == ReportStatus.enModeration
                            ? 'En attente de vérification'
                            : org.name,
                      ),
                      _row(
                        report.isPublic
                            ? Icons.public_rounded
                            : Icons.lock_outline_rounded,
                        'Visibilité',
                        report.isPublic ? 'Public' : 'Privé',
                        last: true,
                      ),
                    ],
                  )),
                  if (showPriority) ...[
                    const SectionTitle('Niveau de priorité'),
                    _priorityCard(report),
                  ],
                  const SectionTitle('Description'),
                  _card(Text(report.description,
                      style: const TextStyle(height: 1.5, fontSize: 15))),

                  if (state.canSupport(report)) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        UpButton(report: report),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          onPressed: () => _repostSheet(report),
                          icon: const Icon(Icons.repeat_rounded, size: 18),
                          label: Text('Republier · ${report.repostCount}'),
                        ),
                      ],
                    ),
                  ],

                  if (role == Role.agent) _agentPanel(state, report),
                  if (role == Role.moderateur && report.isOpen)
                    report.status == ReportStatus.enModeration
                        ? _moderatorPanel(report)
                        : _removePanel(report),
                  if (role == Role.citoyen &&
                      isAuthor &&
                      report.status == ReportStatus.resolu)
                    _ratingPanel(report),
                  if (report.status == ReportStatus.rejete &&
                      report.rejectReason != null) ...[
                    const SectionTitle('Motif du rejet'),
                    _card(Text(report.rejectReason!,
                        style: const TextStyle(height: 1.4))),
                  ],

                  const SectionTitle('Suivi'),
                  _card(_timeline(report)),

                  if (report.isPublic) ...[
                    SectionTitle('Commentaires (${report.comments.length})'),
                    for (final cm in report.comments) _commentTile(cm),
                    _commentInput(report),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: child,
    );
  }

  Widget _row(IconData icon, String label, String value, {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: kMuted),
          const SizedBox(width: 10),
          SizedBox(
            width: 112,
            child: Text(label,
                style: const TextStyle(color: kMuted, fontSize: 13.5)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }

  Widget _priorityCard(Report r) {
    final threshold = r.category.urgencyThreshold;
    final pct = (r.priorityScore / threshold).clamp(0.0, 1.0);
    final critical = r.urgency == Urgency.critique;
    final remaining = threshold - r.priorityScore;
    final color =
        critical ? kUrgent : (r.urgency == Urgency.eleve ? kWarning : kBrand);

    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Score ${r.priorityScore} / $threshold',
                style: TextStyle(fontWeight: FontWeight.w900, color: color)),
            const Spacer(),
            Text(r.urgency.label,
                style: TextStyle(fontWeight: FontWeight.w800, color: color)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 10,
              backgroundColor: kBorder,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          critical
              ? "Seuil atteint : l'agent concerné a été alerté pour un traitement prioritaire."
              : 'Encore $remaining point(s) avant le passage en URGENT. Chaque UP vaut 3 points, chaque republication 2.',
          style: const TextStyle(color: kMuted, fontSize: 12.5, height: 1.4),
        ),
        if (r.category.urgentByDefault) ...[
          const SizedBox(height: 6),
          const Text(
            'Catégorie à risque : traitée en priorité dès sa création.',
            style: TextStyle(
                color: kUrgent, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    ));
  }

  Widget _timeline(Report r) {
    final events = r.history;
    return Column(
      children: [
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: events[i].status.color,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(events[i].status.icon,
                            size: 14, color: Colors.white),
                      ),
                      if (i < events.length - 1)
                        Expanded(
                          child: Container(width: 2, color: kBorder),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding:
                        EdgeInsets.only(bottom: i < events.length - 1 ? 14 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(events[i].status.label,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        if (events[i].note != null)
                          Text(events[i].note!,
                              style: const TextStyle(
                                  color: kMuted, fontSize: 13, height: 1.3)),
                        Text(formatDate(events[i].date),
                            style:
                                const TextStyle(color: kMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _commentTile(Comment cm) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: kBrand.withOpacity(0.12),
            child: Text(cm.author[0].toUpperCase(),
                style: const TextStyle(
                    color: kBrand, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(cm.author,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
                    const SizedBox(width: 8),
                    Text(timeAgo(cm.date),
                        style: const TextStyle(color: kMuted, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(cm.text, style: const TextStyle(height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendComment(Report r) async {
    final t = _commentCtrl.text.trim();
    if (t.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final ok = await _run((s) => s.addComment(r, t));
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) _commentCtrl.clear();
  }

  Widget _commentInput(Report r) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _commentCtrl,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ajouter un commentaire…',
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Envoyer',
          onPressed: _sending ? null : () => _sendComment(r),
          icon: const Icon(Icons.send_rounded),
        ),
      ],
    );
  }

  Widget _agentPanel(AppState state, Report r) {
    final mine = r.category.organismKey == state.agentOrganism;
    if (!mine) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: _card(const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: kMuted),
            SizedBox(width: 10),
            Expanded(
              child: Text('Ce signalement relève d\'un autre service.',
                  style: TextStyle(color: kMuted)),
            ),
          ],
        )),
      );
    }
    if (!r.isOpen || r.status == ReportStatus.enModeration) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle("Actions de l'agent"),
        _card(Column(
          children: [
            if (r.status == ReportStatus.recu ||
                r.status == ReportStatus.envoye)
              BigButton(
                label: 'Prendre en charge',
                icon: Icons.engineering_outlined,
                onPressed: () => _run(
                  (s) => s.changeStatus(r, ReportStatus.enCours,
                      note: 'Pris en charge par ${state.user!.name}'),
                  'Signalement pris en charge. Le citoyen est notifié.',
                ),
              ),
            if (r.status == ReportStatus.enCours)
              BigButton(
                label: 'Marquer comme résolu',
                icon: Icons.check_circle_outline_rounded,
                color: kSuccess,
                onPressed: () async {
                  final note = await _askText(
                    'Problème résolu',
                    'Décrivez l\'intervention (ex. : lampadaire remplacé)',
                    mandatory: false,
                  );
                  if (note == null || !mounted) return;
                  await _run(
                    (s) => s.changeStatus(r, ReportStatus.resolu,
                        note: note.isEmpty ? 'Problème résolu' : note),
                    'Signalement résolu. Le citoyen peut maintenant évaluer.',
                  );
                },
              ),
            const SizedBox(height: 10),
            BigButton(
              label: 'Rejeter avec motif',
              icon: Icons.block_rounded,
              outlined: true,
              onPressed: () async {
                final reason = await _askText(
                  'Rejeter le signalement',
                  'Motif (hors compétence, doublon, fausse alerte…)',
                );
                if (reason == null || !mounted) return;
                await _run((s) =>
                    s.changeStatus(r, ReportStatus.rejete, note: reason));
              },
            ),
          ],
        )),
      ],
    );
  }

  Widget _removePanel(Report r) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: BigButton(
        label: 'Retirer ce contenu',
        icon: Icons.block_rounded,
        outlined: true,
        onPressed: () async {
          final reason = await _askText('Retirer ce contenu',
              'Motif communiqué à l\'auteur (contenu abusif, fausse alerte…)');
          if (reason == null || !mounted) return;
          await _run((s) => s.moderate(r, approve: false, reason: reason),
              'Contenu retiré. L\'auteur est prévenu.');
        },
      ),
    );
  }

  Widget _moderatorPanel(Report r) {
    final org = organismOf(r.category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Décision du modérateur'),
        _card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Vérifiez que le signalement est précis (lieu, date, faits) et ne contient pas d'accusation sans preuve. L'identité de l'auteur reste masquée.",
              style: TextStyle(height: 1.4, color: kMuted),
            ),
            const SizedBox(height: 14),
            BigButton(
              label: 'Valider et transmettre à ${org.name}',
              icon: Icons.verified_outlined,
              color: kSuccess,
              onPressed: () => _run((s) => s.moderate(r, approve: true),
                  'Signalement validé et transmis à ${org.name}.'),
            ),
            const SizedBox(height: 10),
            BigButton(
              label: 'Refuser',
              icon: Icons.close_rounded,
              outlined: true,
              onPressed: () async {
                final reason = await _askText(
                  'Refuser le signalement',
                  'Motif (preuves insuffisantes, contenu abusif…)',
                );
                if (reason == null || !mounted) return;
                await _run(
                    (s) => s.moderate(r, approve: false, reason: reason));
              },
            ),
          ],
        )),
      ],
    );
  }

  Widget _ratingPanel(Report r) {
    if (r.rating != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Votre avis'),
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= r.rating!
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: kWarning,
                      size: 28,
                    ),
                ],
              ),
              if (r.ratingComment != null) ...[
                const SizedBox(height: 6),
                Text(r.ratingComment!),
              ],
            ],
          )),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Évaluez le service'),
        _card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Le problème a été résolu. Êtes-vous satisfait ?',
                style: TextStyle(color: kMuted)),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _stars = i),
                    icon: Icon(
                      i <= _stars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: kWarning,
                      size: 34,
                    ),
                  ),
              ],
            ),
            TextField(
              controller: _ratingCtrl,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                  hintText: 'Un commentaire ? (optionnel)'),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'Envoyer mon avis',
              onPressed: _stars == 0
                  ? null
                  : () => _run((s) => s.rate(r, _stars, _ratingCtrl.text),
                      'Merci pour votre avis !'),
            ),
          ],
        )),
      ],
    );
  }
}
