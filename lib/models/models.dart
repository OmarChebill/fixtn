import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum Role { citoyen, agent, moderateur, admin }

extension RoleX on Role {
  String get label {
    switch (this) {
      case Role.citoyen:
        return 'Citoyen';
      case Role.agent:
        return 'Agent public';
      case Role.moderateur:
        return 'Modérateur';
      case Role.admin:
        return 'Administrateur';
    }
  }

  IconData get icon {
    switch (this) {
      case Role.citoyen:
        return Icons.person_outline;
      case Role.agent:
        return Icons.badge_outlined;
      case Role.moderateur:
        return Icons.verified_user_outlined;
      case Role.admin:
        return Icons.admin_panel_settings_outlined;
    }
  }
}

enum ReportStatus { envoye, enModeration, recu, enCours, resolu, rejete }

extension ReportStatusX on ReportStatus {
  String get label {
    switch (this) {
      case ReportStatus.envoye:
        return 'Envoyé';
      case ReportStatus.enModeration:
        return 'En modération';
      case ReportStatus.recu:
        return 'Reçu';
      case ReportStatus.enCours:
        return 'En cours';
      case ReportStatus.resolu:
        return 'Résolu';
      case ReportStatus.rejete:
        return 'Rejeté';
    }
  }

  Color get color {
    switch (this) {
      case ReportStatus.envoye:
        return const Color(0xFF64748B);
      case ReportStatus.enModeration:
        return const Color(0xFF7C3AED);
      case ReportStatus.recu:
        return const Color(0xFF0284C7);
      case ReportStatus.enCours:
        return const Color(0xFFD97706);
      case ReportStatus.resolu:
        return const Color(0xFF16A34A);
      case ReportStatus.rejete:
        return const Color(0xFFDC2626);
    }
  }

  IconData get icon {
    switch (this) {
      case ReportStatus.envoye:
        return Icons.send_rounded;
      case ReportStatus.enModeration:
        return Icons.shield_moon_outlined;
      case ReportStatus.recu:
        return Icons.inbox_rounded;
      case ReportStatus.enCours:
        return Icons.engineering_outlined;
      case ReportStatus.resolu:
        return Icons.check_circle_rounded;
      case ReportStatus.rejete:
        return Icons.cancel_rounded;
    }
  }
}

enum Urgency { normal, eleve, critique }

extension UrgencyX on Urgency {
  String get label {
    switch (this) {
      case Urgency.normal:
        return 'Normale';
      case Urgency.eleve:
        return 'Priorité élevée';
      case Urgency.critique:
        return 'URGENT';
    }
  }

  Color get color {
    switch (this) {
      case Urgency.normal:
        return const Color(0xFF64748B);
      case Urgency.eleve:
        return const Color(0xFFF59E0B);
      case Urgency.critique:
        return const Color(0xFFDC2626);
    }
  }
}

class Organism {
  final String key;
  final String name;
  final String? phone;
  const Organism(this.key, this.name, this.phone);
}

class Category {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final String organismKey;
  final String hint;
  final bool sensitive;
  final bool anonymityAllowed;
  final bool urgentByDefault;
  final int urgencyThreshold;

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.organismKey,
    required this.hint,
    required this.urgencyThreshold,
    this.sensitive = false,
    this.anonymityAllowed = false,
    this.urgentByDefault = false,
  });
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final Role role;
  final String commune;
  final String? organismKey;
  final bool active;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.commune = 'Sousse',
    this.organismKey,
    this.active = true,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'],
        name: j['name'],
        email: j['email'],
        phone: j['phone'],
        role: Role.values.byName(j['role']),
        commune: j['commune'],
        organismKey: j['organismKey'],
        active: j['active'],
      );
}

class Comment {
  final String author;
  final String text;
  final DateTime date;
  Comment(this.author, this.text, this.date);
}

class StatusEvent {
  final ReportStatus status;
  final DateTime date;
  final String? note;
  StatusEvent(this.status, this.date, [this.note]);
}

class Report {
  final String id;
  String title;
  String description;
  final Category category;
  final LatLng position;
  String address;
  final String commune;
  final bool anonymous;
  final String authorId;
  final String authorName;
  final DateTime createdAt;

  ReportStatus status;
  String? rejectReason;
  DateTime? resolvedAt;
  int? rating;
  String? ratingComment;

  final int baseUps;
  final int baseReposts;
  final Set<String> upBy = {};
  final Set<String> repostBy = {};
  final List<Comment> comments;
  final List<Uint8List> photos;
  final List<String> photoUrls;
  final List<StatusEvent> history;

  Report({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.position,
    required this.address,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    required this.status,
    this.commune = 'Sousse',
    this.anonymous = false,
    this.baseUps = 0,
    this.baseReposts = 0,
    this.rejectReason,
    this.resolvedAt,
    this.rating,
    this.ratingComment,
    List<Comment>? comments,
    List<Uint8List>? photos,
    this.photoUrls = const [],
    List<StatusEvent>? history,
  })  : comments = comments ?? [],
        photos = photos ?? [],
        history = history ?? [];

  factory Report.fromJson(
    Map<String, dynamic> j, {
    required Category category,
    required String userId,
    required String baseUrl,
  }) {
    DateTime date(String s) => DateTime.parse(s).toLocal();
    final bool upped = j['upped'];
    final bool reposted = j['reposted'];
    final report = Report(
      id: j['id'],
      title: j['title'],
      description: j['description'],
      category: category,
      position:
          LatLng((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
      address: j['address'],
      commune: j['commune'],
      anonymous: j['anonymous'],
      authorId: j['mine'] ? userId : '',
      authorName: j['authorName'],
      createdAt: date(j['createdAt']),
      status: ReportStatus.values.byName(j['status']),
      rejectReason: j['rejectReason'],
      resolvedAt: j['resolvedAt'] == null ? null : date(j['resolvedAt']),
      rating: j['rating'],
      ratingComment: j['ratingComment'],
      baseUps: (j['ups'] as int) - (upped ? 1 : 0),
      baseReposts: (j['reposts'] as int) - (reposted ? 1 : 0),
      photoUrls: [
        for (final p in j['photos']) '$baseUrl/reports/${j['id']}/photos/$p',
      ],
      comments: [
        for (final c in j['comments'])
          Comment(c['author'], c['text'], date(c['date'])),
      ],
      history: [
        for (final e in j['history'])
          StatusEvent(ReportStatus.values.byName(e['status']), date(e['date']),
              e['note']),
      ],
    );
    if (upped) report.upBy.add(userId);
    if (reposted) report.repostBy.add(userId);
    return report;
  }

  int get upCount => baseUps + upBy.length;
  int get repostCount => baseReposts + repostBy.length;

  String get displayAuthor => anonymous ? 'Citoyen anonyme' : authorName;

  bool get isOpen =>
      status != ReportStatus.resolu && status != ReportStatus.rejete;

  bool get isEditable =>
      status == ReportStatus.recu || status == ReportStatus.enModeration;

  bool get isPublic =>
      !category.sensitive &&
      status != ReportStatus.enModeration &&
      status != ReportStatus.rejete;

  int get daysWithoutResponse {
    if (status != ReportStatus.envoye && status != ReportStatus.recu) return 0;
    return DateTime.now().difference(createdAt).inDays;
  }

  int get priorityScore =>
      (category.urgentByDefault ? 50 : 10) +
      upCount * 3 +
      repostCount * 2 +
      daysWithoutResponse * 2;

  Urgency get urgency {
    if (!isOpen) return Urgency.normal;
    final t = category.urgencyThreshold;
    if (priorityScore >= t) return Urgency.critique;
    if (priorityScore >= t * 0.6) return Urgency.eleve;
    return Urgency.normal;
  }
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime date;
  final Role audience;
  final String? reportId;
  final IconData icon;
  final Color color;
  bool read;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    required this.audience,
    required this.icon,
    required this.color,
    this.reportId,
    this.read = false,
  });
}
