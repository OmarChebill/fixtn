# FixTn

Plateforme citoyenne de signalement des problèmes du quotidien.
4 rôles : **Citoyen**, **Agent public**, **Modérateur**, **Administrateur**.

- `lib/` : application Flutter (Android, iOS, web)
- `backend/` : API REST Node.js + base de données SQLite ([documentation](backend/README.md))

L'application a deux modes, au choix sur l'écran de connexion :

| | Mode connecté | Mode démo |
|---|---|---|
| Accès | Se connecter / Créer un compte | Boutons « Mode démo » |
| Données | Base SQLite, partagées entre appareils | En mémoire, effacées à la fermeture |
| Serveur | Nécessaire | Inutile |

Mini-projet universitaire.

| Fil public | Carte | Détail | Agent public |
|---|---|---|---|
| ![Fil public](docs/captures/ecran_fil.png) | ![Carte](docs/captures/ecran_carte.png) | ![Détail](docs/captures/ecran_detail1.png) | ![Agent](docs/captures/ecran_agent.png) |

Les diagrammes de conception (cas d'utilisation, DFD, classes, séquences, états, base de données) sont dans
[docs/diagrammes](docs/diagrammes).

## 1. Lancer le projet

Prérequis : Flutter 3.47.0 ou plus récent, Node.js 22.13 ou plus récent.

**Terminal 1, le serveur :**

```bash
cd backend
npm install
npm start
```

**Terminal 2, l'application :**

```bash
flutter pub get
flutter run
```

Les comptes de démonstration du serveur (un par rôle) sont dans `backend/src/seed.js`.

### Sur un vrai téléphone (même Wi-Fi que le PC)

1. Copier `backend/.env.example` vers `backend/.env` et mettre `HOST=0.0.0.0`.
   À n'utiliser que sur un réseau de confiance : les comptes de démonstration sont publics.
2. Trouver l'adresse IP du PC avec `ipconfig`, puis :

```bash
flutter run --dart-define=API_URL=http://ADRESSE_IP_DU_PC:3000
```

### Version web

```bash
flutter build web --no-tree-shake-icons
```

L'option `--no-tree-shake-icons` est nécessaire si Windows bloque `font-subset.exe`.

## 2. Tests

```bash
flutter test
cd backend
npm test
```

## 3. Structure de l'application

```
lib/
├── main.dart                       Point d'entrée, bascule connecté / non connecté
├── core/
│   ├── theme.dart                  Couleurs et thème Material 3
│   └── utils.dart                  Dates (« il y a 2 h »)
├── models/models.dart              Role, Report, Category, Organism, Notification…
├── data/
│   ├── api.dart                    Client HTTP du serveur
│   ├── catalog.dart                9 catégories, organismes, numéros d'urgence
│   └── mock_data.dart              10 signalements de démonstration (Sousse)
├── state/app_state.dart            Mode connecté (API) et mode démo :
│                                   score de priorité, escalade, anonymat limité,
│                                   modération, statuts, notifications, statistiques
├── widgets/
│   ├── common.dart                 Boutons, badges, UP animé, états vides
│   └── report_card.dart            Carte d'un signalement
└── screens/
    ├── onboarding_screen.dart      3 écrans de présentation
    ├── login_screen.dart           Connexion + accès démo par rôle
    ├── register_screen.dart        Inscription + code SMS (simulé)
    ├── home_shell.dart             Navigation adaptée au rôle
    ├── feed_screen.dart            Fil public, filtres, tri priorité / récents
    ├── map_screen.dart             Carte OpenStreetMap avec marqueurs
    ├── report_form_screen.dart     Formulaire de signalement complet
    ├── report_success_screen.dart  Animation du routage vers le service
    ├── report_detail_screen.dart   Détail, priorité, suivi, commentaires, actions par rôle
    ├── my_reports_screen.dart      Historique du citoyen
    ├── notifications_screen.dart   Notifications par rôle
    ├── emergency_screen.dart       197 / 193 / 198 / 190 avec appel direct
    ├── profile_screen.dart         Profil, confidentialité, changement de rôle (démo)
    ├── agent_dashboard_screen.dart Tableau de bord du service
    ├── moderation_screen.dart      Validation des cas sensibles
    ├── report_edit_screen.dart     Modification par l'auteur
    ├── admin_users_screen.dart     Gestion des comptes (rôle, service, activation)
    └── admin_stats_screen.dart     Statistiques et règles de routage
```

## 4. Scénario de démonstration en mode démo (≈ 5 min)

1. **Onboarding** → « Commencer » → **Mode démo : Citoyen**.
2. **Fil public** : montrer les filtres, le tri par priorité, le badge URGENT.
3. Ouvrir **« Nid-de-poule… avenue Habib Bourguiba »** : barre de priorité à 37/40.
   Appuyer sur **UP** → le seuil est atteint, le cas devient **URGENT** et l'agent est alerté.
4. **Signaler** (bouton en bas) : choisir *Sécurité*, remplir, activer **Signaler anonymement**,
   envoyer → animation « Transmis à Police nationale ».
5. Refaire un signalement *Abus d'autorité* → « Envoyé à un modérateur », jamais public.
6. **Profil → Changer de rôle → Modérateur** : valider le cas sensible.
7. **Changer de rôle → Agent public** : tableau de bord, alerte urgente, « Prendre en charge » puis « Marquer comme résolu ».
8. **Retour Citoyen** : notification de résolution → **évaluer le service** (étoiles).
9. **Administrateur** : statistiques par catégorie et par service, règles de routage.

## 5. Ce qui reste simulé

| Fonction | État |
|---|---|
| SMS de vérification | Vrai code aléatoire, mais affiché dans l'application au lieu d'être envoyé |
| Mot de passe oublié | Non disponible |
| Partage WhatsApp / Facebook | Message de simulation (la copie du lien fonctionne, la page web n'existe pas) |
| Notifications push | Liste dans l'application, actualisée toutes les 20 secondes |
| Connexion aux services de l'État | Chaque service a ses comptes agents dans FixTn |
| Session | À rouvrir à chaque démarrage de l'application |
