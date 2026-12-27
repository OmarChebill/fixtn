import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';
import '../data/api.dart';
import '../data/catalog.dart';
import '../data/mock_data.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState({Api Function()? createApi}) : _createApi = createApi ?? Api.new;

  static const int anonymousDailyLimit = 3;
  static const Duration refreshEvery = Duration(seconds: 20);

  final Api Function() _createApi;
  Api? _api;
  Timer? _timer;
  int _revision = 0;

  AppUser? user;
  List<Report> reports = buildMockReports();
  List<AppNotification> notifications = buildMockNotifications();
  List<AppUser> users = buildMockUsers();
  Map<String, dynamic>? _stats;

  String agentOrganism = 'municipalite';

  int anonymousToday = 0;

  int _reportSeq = 2411;
  int _notifSeq = 100;

  bool get online => _api != null;

  Map<String, String> get photoHeaders => _api?.authHeaders ?? const {};

  Future<void> login(String identifier, String password) async {
    final api = _createApi();
    await _open(
        api,
        await api.send('POST', '/auth/login',
            json: {'identifier': identifier, 'password': password}));
  }

  Future<String> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final res = await _createApi().send('POST', '/auth/register', json: {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
    });
    return res['devCode'];
  }

  Future<void> verifyCode(String email, String code) async {
    final api = _createApi();
    await _open(
        api,
        await api.send('POST', '/auth/verify',
            json: {'email': email, 'code': code}));
  }

  Future<void> _open(Api api, dynamic session) async {
    _closeSession();
    api.token = session['token'];
    _api = api;
    reports = [];
    notifications = [];
    users = [];
    _setUser(AppUser.fromJson(session['user']));
    try {
      await refresh();
    } catch (_) {
      if (_api == api) logout();
      rethrow;
    }
    _timer = Timer.periodic(refreshEvery, (_) => refresh().catchError((_) {}));
  }

  void _setUser(AppUser u) {
    user = u;
    agentOrganism = u.organismKey ?? agentOrganism;
  }

  void _closeSession() {
    _timer?.cancel();
    _timer = null;
    _api?.close();
    _api = null;
    _stats = null;
    anonymousToday = 0;
  }

  Future<dynamic> _send(String method, String path,
      {Object? json, Uint8List? bytes}) async {
    try {
      if (method != 'GET') _revision++;
      return await _api!.send(method, path, json: json, bytes: bytes);
    } on ApiException catch (e) {
      if (e.status == 401 && online) logout();
      rethrow;
    }
  }

  Future<void> refresh() async {
    final api = _api;
    if (api == null) return;
    final revision = _revision;
    final admin = user!.role == Role.admin;
    final res = await Future.wait([
      _send('GET', '/me'),
      _send('GET', '/reports'),
      _send('GET', '/notifications'),
      if (admin) _send('GET', '/stats'),
      if (admin) _send('GET', '/admin/users'),
    ]);
    if (_api != api || _revision != revision) return;
    _setUser(AppUser.fromJson(res[0]['user']));
    anonymousToday = res[0]['anonymousToday'];
    reports = [for (final j in res[1]) _report(j)];
    notifications = [for (final j in res[2]) _notification(j)];
    if (admin) {
      _stats = res[3];
      users = [for (final j in res[4]) AppUser.fromJson(j)];
    }
    notifyListeners();
  }

  Report _report(dynamic j) => Report.fromJson(j,
      category: catById(j['categoryId']),
      userId: user!.id,
      baseUrl: Api.baseUrl);

  AppNotification _notification(dynamic j) {
    final (icon, color) = switch (j['type']) {
      'urgent' => (Icons.warning_amber_rounded, kUrgent),
      'moderation' => (Icons.shield_moon_outlined, const Color(0xFF7C3AED)),
      'abus' => (Icons.flag_outlined, kUrgent),
      'enCours' => (ReportStatus.enCours.icon, ReportStatus.enCours.color),
      'resolu' => (ReportStatus.resolu.icon, ReportStatus.resolu.color),
      'rejete' => (ReportStatus.rejete.icon, ReportStatus.rejete.color),
      _ => (ReportStatus.recu.icon, ReportStatus.recu.color),
    };
    return AppNotification(
      id: j['id'],
      title: j['title'],
      body: j['body'],
      date: DateTime.parse(j['date']).toLocal(),
      audience: user!.role,
      reportId: j['reportId'],
      icon: icon,
      color: color,
      read: j['read'],
    );
  }

  Report _store(dynamic json) {
    final report = _report(json);
    final i = reports.indexWhere((r) => r.id == report.id);
    if (i < 0) {
      reports.insert(0, report);
    } else {
      reports[i] = report;
    }
    notifyListeners();
    return report;
  }

  void loginAs(Role role) {
    if (online) {
      _closeSession();
      _resetDemo();
    }
    user = AppUser(
      id: role == Role.citoyen ? kCitizenId : 'u_${role.name}',
      name: _defaultName(role),
      email: '${role.name}@fixtn.tn',
      phone: '+216 20 000 000',
      role: role,
    );
    notifyListeners();
  }

  void logout() {
    if (online) {
      _closeSession();
      _resetDemo();
    }
    user = null;
    notifyListeners();
  }

  void _resetDemo() {
    reports = buildMockReports();
    notifications = buildMockNotifications();
    users = buildMockUsers();
    agentOrganism = 'municipalite';
  }

  @override
  void dispose() {
    _closeSession();
    super.dispose();
  }

  String _defaultName(Role role) {
    switch (role) {
      case Role.citoyen:
        return kCitizenName;
      case Role.agent:
        return 'Sana Trabelsi';
      case Role.moderateur:
        return 'Karim Jlassi';
      case Role.admin:
        return 'Admin FixTn';
    }
  }

  void setAgentOrganism(String key) {
    agentOrganism = key;
    notifyListeners();
  }

  List<Report> get publicFeed => reports.where((r) => r.isPublic).toList();

  List<Report> get myReports {
    final list = reports.where((r) => r.authorId == user?.id).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<Report> get agentReports => reports
      .where((r) =>
          r.category.organismKey == agentOrganism &&
          r.status != ReportStatus.enModeration)
      .toList();

  List<Report> get pendingModeration =>
      reports.where((r) => r.status == ReportStatus.enModeration).toList();

  Report? reportById(String id) {
    for (final r in reports) {
      if (r.id == id) return r;
    }
    return null;
  }

  List<AppNotification> get myNotifications {
    final role = user?.role;
    final list = notifications.where((n) => n.audience == role).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int get unreadCount => myNotifications.where((n) => !n.read).length;

  bool get canReportAnonymously => anonymousToday < anonymousDailyLimit;

  Future<Report> createReport({
    required Category category,
    required String title,
    required String description,
    required LatLng position,
    required String address,
    required bool anonymous,
    required List<Uint8List> photos,
    void Function(String message)? onPhotoError,
  }) async {
    if (online) {
      final json = await _send('POST', '/reports', json: {
        'categoryId': category.id,
        'title': title,
        'description': description,
        'lat': position.latitude,
        'lng': position.longitude,
        'address': address,
        'anonymous': anonymous,
      });
      if (anonymous) anonymousToday++;
      var report = _store(json);
      for (final p in photos) {
        try {
          report = _store(
              await _send('POST', '/reports/${report.id}/photos', bytes: p));
        } on ApiException catch (e) {
          onPhotoError?.call(e.message);
          break;
        }
      }
      return report;
    }

    final now = DateTime.now();
    final org = organismOf(category);
    final sensitive = category.sensitive;
    final u = user!;

    final report = Report(
      id: 'FX-${_reportSeq++}',
      title: title,
      description: description,
      category: category,
      position: position,
      address: address,
      authorId: u.id,
      authorName: u.name,
      anonymous: anonymous,
      createdAt: now,
      status: sensitive ? ReportStatus.enModeration : ReportStatus.recu,
      photos: photos,
      history: [
        StatusEvent(ReportStatus.envoye, now),
        if (sensitive)
          StatusEvent(
              ReportStatus.enModeration, now, 'En attente de vérification')
        else
          StatusEvent(ReportStatus.recu, now, 'Transmis à ${org.name}'),
      ],
    );

    if (anonymous) anonymousToday++;
    reports.insert(0, report);

    if (sensitive) {
      _push(Role.moderateur, 'Nouveau signalement sensible à vérifier',
          '${report.id} : $title',
          reportId: report.id,
          icon: Icons.shield_moon_outlined,
          color: const Color(0xFF7C3AED));
    } else {
      final urgent = report.urgency == Urgency.critique;
      _push(
        Role.agent,
        urgent ? 'Signalement URGENT reçu' : 'Nouveau signalement reçu',
        '${report.id} : $title',
        reportId: report.id,
        icon: urgent ? Icons.warning_amber_rounded : Icons.inbox_rounded,
        color: urgent ? kUrgent : const Color(0xFF0284C7),
      );
    }
    _push(
      Role.citoyen,
      'Signalement ${report.id} envoyé',
      sensitive
          ? 'Il sera vérifié par un modérateur avant transmission.'
          : 'Transmis à ${org.name}.',
      reportId: report.id,
      icon: Icons.send_rounded,
      color: kBrand,
      read: true,
    );

    notifyListeners();
    return report;
  }

  Future<void> updateReport(Report r,
      {required String title,
      required String description,
      required String address}) async {
    if (online) {
      _store(await _send('PATCH', '/reports/${r.id}', json: {
        'title': title,
        'description': description,
        'address': address,
      }));
      return;
    }
    r
      ..title = title
      ..description = description
      ..address = address;
    notifyListeners();
  }

  Future<void> deleteReport(Report r) async {
    if (online) await _send('DELETE', '/reports/${r.id}');
    reports.removeWhere((x) => x.id == r.id);
    notifications.removeWhere((n) => n.reportId == r.id);
    notifyListeners();
  }

  bool canSupport(Report r) =>
      user?.role == Role.citoyen &&
      r.isOpen &&
      r.isPublic &&
      r.authorId != user?.id;

  Future<bool> toggleUp(Report r) async {
    final uid = user?.id;
    if (uid == null || !canSupport(r)) return false;
    if (online) {
      final res = await _send(
          r.upBy.contains(uid) ? 'DELETE' : 'PUT', '/reports/${r.id}/up');
      _store(res['report']);
      return res['crossed'];
    }
    final before = r.urgency;
    if (r.upBy.contains(uid)) {
      r.upBy.remove(uid);
    } else {
      r.upBy.add(uid);
    }
    final crossed = _escalated(r, before);
    notifyListeners();
    return crossed;
  }

  Future<bool> repost(Report r) async {
    final uid = user?.id;
    if (uid == null || !canSupport(r)) return false;
    if (online) {
      final res = await _send('PUT', '/reports/${r.id}/repost');
      _store(res['report']);
      return res['crossed'];
    }
    final before = r.urgency;
    r.repostBy.add(uid);
    final crossed = _escalated(r, before);
    notifyListeners();
    return crossed;
  }

  bool _escalated(Report r, Urgency before) {
    final crossed = before != Urgency.critique && r.urgency == Urgency.critique;
    if (crossed) {
      _push(
        Role.agent,
        'Signalement marqué URGENT',
        "${r.id} a atteint le seuil d'urgence grâce aux UP des citoyens.",
        reportId: r.id,
        icon: Icons.warning_amber_rounded,
        color: kUrgent,
      );
    }
    return crossed;
  }

  Future<void> addComment(Report r, String text) async {
    final u = user;
    if (u == null) return;
    if (online) {
      _store(await _send('POST', '/reports/${r.id}/comments',
          json: {'text': text}));
      return;
    }
    final hidden = r.anonymous && r.authorId == u.id;
    r.comments.add(
        Comment(hidden ? 'Auteur (anonyme)' : u.name, text, DateTime.now()));
    notifyListeners();
  }

  Future<void> flagReport(Report r) async {
    if (online) {
      await _send('PUT', '/reports/${r.id}/flag');
      return;
    }
    _push(
        Role.moderateur, 'Contenu signalé comme abusif', '${r.id} : ${r.title}',
        reportId: r.id, icon: Icons.flag_outlined, color: kUrgent);
    notifyListeners();
  }

  Future<void> rate(Report r, int stars, String comment) async {
    if (online) {
      _store(await _send('PUT', '/reports/${r.id}/rating',
          json: {'stars': stars, 'comment': comment.trim()}));
      return;
    }
    r.rating = stars;
    r.ratingComment = comment.trim().isEmpty ? null : comment.trim();
    notifyListeners();
  }

  Future<void> changeStatus(Report r, ReportStatus s, {String? note}) async {
    if (online) {
      _store(await _send('PUT', '/reports/${r.id}/status',
          json: {'status': s.name, if (note != null) 'note': note}));
      return;
    }
    final now = DateTime.now();
    r.status = s;
    r.history.add(StatusEvent(s, now, note));
    if (s == ReportStatus.resolu) r.resolvedAt = now;
    if (s == ReportStatus.rejete) r.rejectReason = note;

    if (r.authorId == kCitizenId) {
      String body;
      switch (s) {
        case ReportStatus.enCours:
          body = 'Votre signalement est en cours de traitement.';
          break;
        case ReportStatus.resolu:
          body = 'Problème résolu. Donnez votre avis sur le service.';
          break;
        case ReportStatus.rejete:
          body = 'Motif : ${note ?? 'non précisé'}';
          break;
        default:
          body = 'Le statut a été mis à jour.';
      }
      _push(Role.citoyen, '${r.id} : ${s.label.toLowerCase()}', body,
          reportId: r.id, icon: s.icon, color: s.color);
    }
    notifyListeners();
  }

  Future<void> moderate(Report r,
      {required bool approve, String? reason}) async {
    if (online) {
      _store(await _send('PUT', '/reports/${r.id}/moderation',
          json: {'approve': approve, if (reason != null) 'reason': reason}));
      return;
    }
    final now = DateTime.now();
    if (approve) {
      final org = organismOf(r.category);
      r.status = ReportStatus.recu;
      r.history.add(StatusEvent(
          ReportStatus.recu, now, 'Validé et transmis à ${org.name}'));
      _push(Role.agent, 'Nouveau signalement reçu', '${r.id} : ${r.title}',
          reportId: r.id,
          icon: ReportStatus.recu.icon,
          color: ReportStatus.recu.color);
    } else {
      r.status = ReportStatus.rejete;
      r.rejectReason = reason ?? 'Contenu non conforme à la charte';
      r.history.add(StatusEvent(ReportStatus.rejete, now, r.rejectReason));
    }
    if (r.authorId == kCitizenId) {
      _push(
          Role.citoyen,
          '${r.id} : ${approve ? 'validé' : 'refusé'}',
          approve
              ? 'Transmis à ${organismOf(r.category).name}.'
              : 'Motif : ${r.rejectReason}',
          reportId: r.id,
          icon: r.status.icon,
          color: r.status.color);
    }
    notifyListeners();
  }

  Future<void> updateUser(AppUser u,
      {required Role role, String? organismKey, required bool active}) async {
    final AppUser updated;
    if (online) {
      updated =
          AppUser.fromJson(await _send('PUT', '/admin/users/${u.id}', json: {
        'role': role.name,
        'organismKey': organismKey,
        'active': active,
      }));
    } else {
      updated = AppUser(
        id: u.id,
        name: u.name,
        email: u.email,
        phone: u.phone,
        commune: u.commune,
        role: role,
        organismKey: role == Role.agent ? organismKey : null,
        active: active,
      );
    }
    final i = users.indexWhere((x) => x.id == u.id);
    if (i >= 0) users[i] = updated;
    notifyListeners();
  }

  void markAllRead() {
    final role = user?.role;
    var changed = false;
    for (final n in notifications) {
      if (n.audience == role && !n.read) {
        n.read = true;
        changed = true;
      }
    }
    if (!changed) return;
    if (online) {
      _send('POST', '/notifications/read').then((_) {}, onError: (_) {});
    }
    notifyListeners();
  }

  void _push(
    Role audience,
    String title,
    String body, {
    String? reportId,
    required IconData icon,
    required Color color,
    bool read = false,
  }) {
    notifications.add(AppNotification(
      id: 'n${_notifSeq++}',
      title: title,
      body: body,
      date: DateTime.now(),
      audience: audience,
      reportId: reportId,
      icon: icon,
      color: color,
      read: read,
    ));
  }

  int get totalReports => _stats?['total'] ?? reports.length;

  int get resolvedCount =>
      _stats?['resolved'] ??
      reports.where((r) => r.status == ReportStatus.resolu).length;

  double get resolutionRate =>
      totalReports == 0 ? 0 : resolvedCount / totalReports;

  int get urgentOpenCount =>
      _stats?['urgentOpen'] ??
      reports.where((r) => r.urgency == Urgency.critique).length;

  double get avgResolutionDays {
    final stats = _stats;
    if (stats != null) return (stats['avgResolutionDays'] as num).toDouble();
    final done = reports.where((r) => r.resolvedAt != null).toList();
    if (done.isEmpty) return 0;
    var hours = 0;
    for (final r in done) {
      hours += r.resolvedAt!.difference(r.createdAt).inHours;
    }
    return hours / done.length / 24;
  }

  Map<Category, int> get countByCategory {
    final map = <Category, int>{};
    for (final c in categories) {
      map[c] = _stats != null
          ? _stats!['byCategory'][c.id] ?? 0
          : reports.where((r) => r.category.id == c.id).length;
    }
    return map;
  }

  Map<Organism, List<int>> get statsByOrganism {
    final map = <Organism, List<int>>{};
    for (final o in organisms.values) {
      if (_stats != null) {
        final s = _stats!['byOrganism'][o.key];
        map[o] = [s?['total'] ?? 0, s?['resolved'] ?? 0];
        continue;
      }
      final list = reports.where((r) => r.category.organismKey == o.key);
      final resolved =
          list.where((r) => r.status == ReportStatus.resolu).length;
      map[o] = [list.length, resolved];
    }
    return map;
  }
}
