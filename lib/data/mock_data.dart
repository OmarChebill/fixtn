import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';
import '../models/models.dart';
import 'catalog.dart';

const String kCitizenId = 'u_citoyen';
const String kCitizenName = 'Ahmed Ben Salah';
const LatLng kSousse = LatLng(35.8256, 10.6084);

DateTime _ago({int days = 0, int hours = 0, int minutes = 0}) =>
    DateTime.now().subtract(Duration(days: days, hours: hours, minutes: minutes));

List<Report> buildMockReports() {
  return [
    Report(
      id: 'FX-2401',
      title: "Nid-de-poule dangereux sur l'avenue Habib Bourguiba",
      description:
          "Un grand trou au milieu de la chaussée, juste après le feu. Plusieurs motos sont déjà tombées. "
          "Le problème dure depuis une semaine et s'aggrave avec la pluie.",
      category: catById('voirie'),
      position: const LatLng(35.8290, 10.6405),
      address: 'Avenue Habib Bourguiba, Sousse',
      authorId: 'u_mariem',
      authorName: 'Mariem Khelifi',
      createdAt: _ago(days: 1),
      status: ReportStatus.recu,
      baseUps: 7,
      baseReposts: 2,
      comments: [
        Comment('Sami T.', "J'ai failli y laisser ma roue hier soir.", _ago(hours: 20)),
        Comment('Nour H.', 'Même problème devant la pharmacie, à signaler aussi.', _ago(hours: 9)),
      ],
      history: [
        StatusEvent(ReportStatus.envoye, _ago(days: 1)),
        StatusEvent(ReportStatus.recu, _ago(days: 1), 'Transmis à Municipalité de Sousse'),
      ],
    ),
    Report(
      id: 'FX-2402',
      title: 'Lampadaire éteint depuis deux semaines – cité Riadh',
      description:
          "La rue est complètement noire le soir. Les habitants, surtout les femmes et les personnes âgées, "
          "ont peur de sortir après le coucher du soleil.",
      category: catById('eclairage'),
      position: const LatLng(35.8584, 10.5965),
      address: 'Cité Riadh, Sousse',
      authorId: kCitizenId,
      authorName: kCitizenName,
      createdAt: _ago(days: 5),
      status: ReportStatus.enCours,
      baseUps: 3,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(days: 5)),
        StatusEvent(ReportStatus.recu, _ago(days: 5), 'Transmis à Municipalité de Sousse'),
        StatusEvent(ReportStatus.enCours, _ago(days: 2), 'Une équipe est programmée cette semaine'),
      ],
    ),
    Report(
      id: 'FX-2403',
      title: "Forte odeur de gaz près de l'école primaire",
      description:
          "Une odeur de gaz très forte à l'angle de la rue, à 50 mètres de l'école. "
          "Les parents attendent devant la sortie. Merci d'intervenir rapidement.",
      category: catById('electricite'),
      position: const LatLng(35.8330, 10.6290),
      address: "Rue de l'École, Sousse",
      authorId: 'u_sami',
      authorName: 'Sami Trabelsi',
      createdAt: _ago(hours: 3),
      status: ReportStatus.recu,
      baseUps: 14,
      baseReposts: 6,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(hours: 3)),
        StatusEvent(ReportStatus.recu, _ago(hours: 3), 'Transmis à STEG'),
      ],
    ),
    Report(
      id: 'FX-2404',
      title: "Fuite d'eau importante rue de Tunis",
      description:
          "L'eau coule sur la route depuis deux jours et forme une mare. "
          "Beaucoup d'eau est gaspillée et la chaussée commence à s'effondrer.",
      category: catById('eau'),
      position: const LatLng(35.8210, 10.6150),
      address: 'Rue de Tunis, Sousse',
      authorId: 'u_nour',
      authorName: 'Nour Hamdi',
      createdAt: _ago(days: 2),
      status: ReportStatus.enCours,
      baseUps: 9,
      baseReposts: 3,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(days: 2)),
        StatusEvent(ReportStatus.recu, _ago(days: 2), 'Transmis à SONEDE'),
        StatusEvent(ReportStatus.enCours, _ago(hours: 12), 'Équipe SONEDE en route'),
      ],
    ),
    Report(
      id: 'FX-2405',
      title: 'Décharge sauvage derrière le marché central',
      description:
          "Des sacs d'ordures s'accumulent depuis des semaines. Mauvaises odeurs, chats errants et rats.",
      category: catById('proprete'),
      position: const LatLng(35.8180, 10.6070),
      address: 'Marché central, Sousse',
      authorId: kCitizenId,
      authorName: kCitizenName,
      createdAt: _ago(days: 1, hours: 4),
      status: ReportStatus.recu,
      baseUps: 2,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(days: 1, hours: 4)),
        StatusEvent(ReportStatus.recu, _ago(days: 1, hours: 4), 'Transmis à Municipalité de Sousse'),
      ],
    ),
    Report(
      id: 'FX-2406',
      title: 'Bagarre devant un café – rue de la République',
      description:
          "Un groupe se bat devant le café, des chaises sont jetées. Les passants s'éloignent. "
          "Merci d'envoyer une patrouille.",
      category: catById('securite'),
      position: const LatLng(35.8272, 10.6370),
      address: 'Rue de la République, Sousse',
      authorId: 'u_anon1',
      authorName: 'Anonyme',
      anonymous: true,
      createdAt: _ago(minutes: 40),
      status: ReportStatus.recu,
      baseUps: 3,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(minutes: 40)),
        StatusEvent(ReportStatus.recu, _ago(minutes: 39), 'Transmis à Police nationale'),
      ],
    ),
    Report(
      id: 'FX-2407',
      title: 'Portefeuille trouvé près de la gare',
      description:
          "J'ai trouvé un portefeuille marron avec des papiers au nom d'une personne. "
          "Je le garde et je le remettrai à son propriétaire sur présentation d'une pièce d'identité.",
      category: catById('objets'),
      position: const LatLng(35.8205, 10.6330),
      address: 'Gare de Sousse',
      authorId: 'u_karim',
      authorName: 'Karim Jlassi',
      createdAt: _ago(hours: 6),
      status: ReportStatus.recu,
      baseUps: 1,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(hours: 6)),
        StatusEvent(ReportStatus.recu, _ago(hours: 6), 'Transmis à Municipalité de Sousse'),
      ],
    ),
    Report(
      id: 'FX-2408',
      title: 'Demande de pot-de-vin à un poste de contrôle',
      description:
          "Un agent demande de l'argent aux automobilistes pour éviter une amende. "
          "Le fait s'est produit trois fois cette semaine, vers 18 h, au même endroit.",
      category: catById('abus'),
      position: const LatLng(35.8460, 10.6050),
      address: 'Route de Kalaa Kebira, Sousse',
      authorId: 'u_anon2',
      authorName: 'Anonyme',
      anonymous: true,
      createdAt: _ago(hours: 2),
      status: ReportStatus.enModeration,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(hours: 2)),
        StatusEvent(ReportStatus.enModeration, _ago(hours: 2), 'En attente de vérification'),
      ],
    ),
    Report(
      id: 'FX-2409',
      title: "Trottoir effondré avenue Léopold Sédar Senghor",
      description:
          "Plusieurs dalles du trottoir étaient cassées, ce qui rendait le passage dangereux pour les piétons "
          "et les poussettes.",
      category: catById('voirie'),
      position: const LatLng(35.8340, 10.6020),
      address: 'Avenue Léopold Sédar Senghor, Sousse',
      authorId: kCitizenId,
      authorName: kCitizenName,
      createdAt: _ago(days: 6),
      status: ReportStatus.resolu,
      resolvedAt: _ago(days: 1),
      baseUps: 5,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(days: 6)),
        StatusEvent(ReportStatus.recu, _ago(days: 6), 'Transmis à Municipalité de Sousse'),
        StatusEvent(ReportStatus.enCours, _ago(days: 3), 'Travaux démarrés'),
        StatusEvent(ReportStatus.resolu, _ago(days: 1), 'Trottoir réparé'),
      ],
    ),
    Report(
      id: 'FX-2410',
      title: 'Accident de la route au rond-point',
      description:
          "Une voiture a percuté un lampadaire. Le conducteur est conscient mais blessé à la jambe. "
          "La circulation est bloquée.",
      category: catById('sante'),
      position: const LatLng(35.8050, 10.6100),
      address: 'Rond-point Sahloul, Sousse',
      authorId: 'u_mariem',
      authorName: 'Mariem Khelifi',
      createdAt: _ago(hours: 1),
      status: ReportStatus.enCours,
      baseUps: 7,
      baseReposts: 2,
      history: [
        StatusEvent(ReportStatus.envoye, _ago(hours: 1)),
        StatusEvent(ReportStatus.recu, _ago(hours: 1), 'Transmis à Protection civile'),
        StatusEvent(ReportStatus.enCours, _ago(minutes: 30), 'Équipe de secours sur place'),
      ],
    ),
  ];
}

List<AppUser> buildMockUsers() => const [
      AppUser(id: kCitizenId, name: kCitizenName, email: 'citoyen@fixtn.tn', phone: '+216 20 000 001', role: Role.citoyen),
      AppUser(id: 'u_mariem', name: 'Mariem Khelifi', email: 'mariem@example.tn', phone: '+216 50 000 001', role: Role.citoyen),
      AppUser(id: 'u_agent', name: 'Sana Trabelsi', email: 'agent@fixtn.tn', phone: '+216 20 000 002', role: Role.agent, organismKey: 'municipalite'),
      AppUser(id: 'u_steg', name: 'Walid Gharbi', email: 'steg@fixtn.tn', phone: '+216 20 000 003', role: Role.agent, organismKey: 'steg'),
      AppUser(id: 'u_moderateur', name: 'Karim Jlassi', email: 'moderateur@fixtn.tn', phone: '+216 20 000 005', role: Role.moderateur),
      AppUser(id: 'u_admin', name: 'Admin FixTn', email: 'admin@fixtn.tn', phone: '+216 20 000 006', role: Role.admin),
    ];

List<AppNotification> buildMockNotifications() {
  return [
    AppNotification(
      id: 'n1',
      title: 'Signalement FX-2409 résolu',
      body: 'Le trottoir a été réparé. Donnez votre avis sur le service.',
      date: _ago(days: 1),
      audience: Role.citoyen,
      reportId: 'FX-2409',
      icon: Icons.check_circle_rounded,
      color: kSuccess,
    ),
    AppNotification(
      id: 'n2',
      title: 'Signalement FX-2402 en cours',
      body: 'Une équipe est programmée cette semaine.',
      date: _ago(days: 2),
      audience: Role.citoyen,
      reportId: 'FX-2402',
      icon: Icons.engineering_outlined,
      color: const Color(0xFFD97706),
      read: true,
    ),
    AppNotification(
      id: 'n3',
      title: 'Nouveau signalement reçu',
      body: 'FX-2405 : Décharge sauvage derrière le marché central.',
      date: _ago(days: 1),
      audience: Role.agent,
      reportId: 'FX-2405',
      icon: Icons.inbox_rounded,
      color: const Color(0xFF0284C7),
    ),
    AppNotification(
      id: 'n4',
      title: 'Nouveau signalement sensible à vérifier',
      body: 'FX-2408 : demande de pot-de-vin (catégorie Abus d\'autorité).',
      date: _ago(hours: 2),
      audience: Role.moderateur,
      reportId: 'FX-2408',
      icon: Icons.shield_moon_outlined,
      color: const Color(0xFF7C3AED),
    ),
    AppNotification(
      id: 'n5',
      title: 'Rapport hebdomadaire disponible',
      body: 'Consultez les statistiques de résolution par service.',
      date: _ago(days: 1),
      audience: Role.admin,
      icon: Icons.bar_chart_rounded,
      color: kBrand,
    ),
  ];
}
