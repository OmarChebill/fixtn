import 'dart:convert';

import 'package:fixtn/core/utils.dart';
import 'package:fixtn/data/api.dart';
import 'package:fixtn/data/mock_data.dart';
import 'package:fixtn/data/catalog.dart';
import 'package:fixtn/models/models.dart';
import 'package:fixtn/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status,
        headers: {'content-type': 'application/json'});

Map<String, dynamic> _reportJson({int ups = 7, bool upped = false}) => {
      'id': 'FX-1',
      'title': 'Nid-de-poule',
      'description': 'Un grand trou',
      'categoryId': 'voirie',
      'lat': 35.8,
      'lng': 10,
      'address': 'Sousse',
      'commune': 'Sousse',
      'anonymous': false,
      'mine': false,
      'authorName': 'Mariem',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'status': 'recu',
      'rejectReason': null,
      'resolvedAt': null,
      'rating': null,
      'ratingComment': null,
      'ups': ups,
      'upped': upped,
      'reposts': 0,
      'reposted': false,
      'photos': [4],
      'comments': [],
      'history': [],
    };

const _user = {
  'id': '9',
  'name': 'Ahmed',
  'email': 'a@b.tn',
  'phone': '+216 20000001',
  'role': 'citoyen',
  'organismKey': null,
  'commune': 'Sousse',
  'active': true,
};

AppState _online({bool Function()? expired}) => AppState(
      createApi: () => Api(client: MockClient((req) async {
        if (req.url.path == '/auth/login')
          return _json({'token': 'jeton', 'user': _user});
        expect(req.headers['Authorization'], 'Bearer jeton');
        if (expired?.call() ?? false)
          return _json({'error': 'Session expirée.'}, 401);
        return switch ((req.method, req.url.path)) {
          ('GET', '/me') =>
            _json({'user': _user, 'anonymousToday': 2, 'anonymousLimit': 3}),
          ('GET', '/reports') => _json([_reportJson()]),
          ('GET', '/notifications') => _json([]),
          ('PUT', '/reports/FX-1/up') => _json(
              {'crossed': true, 'report': _reportJson(ups: 8, upped: true)}),
          _ => _json({'error': 'Adresse inconnue.'}, 404),
        };
      })),
    );

void main() {
  group('mode démo', () {
    late AppState s;
    setUp(() => s = AppState()..loginAs(Role.citoyen));

    test("un UP franchit le seuil et prévient l'agent", () async {
      final r = s.reportById('FX-2401')!;
      expect(await s.toggleUp(r), isTrue);
      expect(r.urgency, Urgency.critique);
      s.loginAs(Role.agent);
      expect(s.myNotifications.first.title, 'Signalement marqué URGENT');
    });

    test('pas de UP sur son propre signalement', () async {
      final r = s.reportById('FX-2405')!;
      await s.toggleUp(r);
      expect(r.upCount, 2);
    });

    test("un auteur anonyme n'est pas nommé dans ses commentaires", () async {
      final r = await s.createReport(
          category: catById('securite'),
          title: 'Bagarre au parc',
          description: 'Un groupe se bat dans le parc',
          position: kSousse,
          address: 'Parc',
          anonymous: true,
          photos: []);
      await s.addComment(r, 'Toujours en cours');
      expect(r.comments.single.author, isNot(contains(s.user!.name)));
    });

    test("la modération prévient l'auteur et l'agent", () async {
      final r = await s.createReport(
          category: catById('abus'),
          title: 'Pot-de-vin demandé',
          description: "Un agent demande de l'argent",
          position: kSousse,
          address: 'Route',
          anonymous: false,
          photos: []);
      await s.moderate(r, approve: true);
      expect(
          s.notifications
              .where((n) => n.reportId == r.id && n.title.contains('validé')),
          hasLength(1));
      expect(
          s.notifications
              .where((n) => n.reportId == r.id && n.audience == Role.agent),
          hasLength(1));
    });
  });

  group('mode connecté', () {
    test('connexion, chargement et UP', () async {
      final s = _online();
      addTearDown(s.dispose);
      await s.login('a@b.tn', 'secret');
      expect(s.online, isTrue);
      expect(s.anonymousToday, 2);
      expect(s.reports.single.photoUrls.single,
          endsWith('/reports/FX-1/photos/4'));
      expect(await s.toggleUp(s.reports.single), isTrue);
      expect(s.reports.single.upCount, 8);
      expect(s.reports.single.upBy, {'9'});
    });

    test('une session expirée déconnecte et rend la démo utilisable', () async {
      var expired = false;
      final s = _online(expired: () => expired);
      addTearDown(s.dispose);
      await s.login('a@b.tn', 'secret');
      expired = true;
      await expectLater(s.refresh(), throwsA(isA<ApiException>()));
      expect(s.user, isNull);
      expect(s.online, isFalse);
      expect(s.reports, hasLength(10));
    });

    test('serveur arrêté : message clair', () async {
      final s = AppState(
          createApi: () => Api(
              client: MockClient(
                  (_) async => throw http.ClientException('refusé'))));
      await expectLater(
          s.login('a', 'b'),
          throwsA(isA<ApiException>()
              .having((e) => e.message, 'message', contains('injoignable'))));
      expect(s.user, isNull);
    });
  });

  test('recherche sans accents', () {
    expect(searchKey('Éclairage à Sousse'), 'eclairage a sousse');
  });
}
