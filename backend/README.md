# API FixTn

Node.js, Express et SQLite (module intégré à Node : aucune base de données à installer).

```bash
npm install
npm start            # http://127.0.0.1:3000
npm test
npm run reset-demo   # EFFACE toutes les données et recrée la démonstration
```

Au premier démarrage, la base `data/fixtn.db` est créée avec les données de démonstration.
La configuration (port, adresse, secret) se fait dans `.env`, voir `.env.example`.

## Architecture (trois couches)

```
Application Flutter  --HTTP/JSON + jeton JWT-->  API Express  --SQL-->  SQLite
   (présentation)                              (règles métier)         (données)
```

| Fichier | Rôle |
|---|---|
| `src/schema.sql` | Tables, clés primaires et étrangères |
| `src/catalog.js` | Services et catégories (garder identique à `lib/data/catalog.dart`) |
| `src/auth.js` | Inscription, connexion, jetons, contrôle des rôles |
| `src/reports.js` | Signalements : confidentialité, priorité, statuts, statistiques |
| `src/images.js` | Suppression des métadonnées des photos |
| `src/app.js` | Assemblage, notifications, administration |
| `src/seed.js` | Données et comptes de démonstration |

## Tables

`PK` clé primaire, `FK` clé étrangère.

| Table | Contenu | Clés |
|---|---|---|
| `organisms` | Services publics | PK `key` |
| `categories` | Types de problème et seuil d'urgence | PK `id`, FK `organism_key` |
| `users` | Comptes, rôle, service de l'agent | PK `id`, FK `organism_key` |
| `verification_codes` | Codes SMS en attente | PK/FK `user_id` |
| `reports` | Signalements | PK `id`, FK `author_id`, `category_id` |
| `status_events` | Historique des statuts | PK `id`, FK `report_id` |
| `comments` | Commentaires | PK `id`, FK `report_id`, `user_id` |
| `photos` | Photos | PK `id`, FK `report_id` |
| `votes`, `reposts`, `flags` | UP, republications, abus signalés | PK (`report_id`, `user_id`), FK les deux |
| `notifications` | Notifications par utilisateur | PK `id`, FK `user_id`, `report_id` |
| `anonymous_usage` | Compteur des signalements anonymes | FK `user_id` |

## Routes

Toutes demandent l'en-tête `Authorization: Bearer <jeton>`, sauf `/health` et `/auth`.
Les erreurs ont la forme `{ "error": "message en français" }`.

| Méthode et chemin | Rôle | Action |
|---|---|---|
| `POST /auth/register`, `/auth/verify`, `/auth/login` | public | Compte et connexion |
| `GET /me` | tous | Profil et quota anonyme |
| `GET /reports`, `GET /reports/:id` | tous | Signalements visibles par l'utilisateur |
| `POST /reports` | citoyen | Créer |
| `PATCH`, `DELETE /reports/:id` | auteur | Modifier, supprimer (avant prise en charge) |
| `POST /reports/:id/photos` | auteur | Ajouter une photo (JPEG ou PNG, 3 maximum) |
| `GET /reports/:id/photos/:photoId` | tous | Lire une photo |
| `PUT`, `DELETE /reports/:id/up` ; `PUT /reports/:id/repost` | citoyen | Soutenir |
| `POST /reports/:id/comments` ; `PUT /reports/:id/flag` | tous | Commenter, signaler un abus |
| `PUT /reports/:id/rating` | auteur | Évaluer après résolution |
| `PUT /reports/:id/status` | agent du service | Prendre en charge, résoudre, rejeter |
| `PUT /reports/:id/moderation` | modérateur | Valider, refuser ou retirer |
| `GET /notifications` ; `POST /notifications/read` | tous | Notifications |
| `GET /stats` ; `GET /admin/users` ; `PUT /admin/users/:id` | admin | Statistiques et comptes |

## Règles métier

- **Priorité** = gravité (50 si catégorie à risque, sinon 10) + 3 × UP + 2 × republications + 2 × jours sans réponse.
  Au-delà du seuil de la catégorie, le signalement devient URGENT et les agents sont prévenus.
- **Cas sensibles** (abus d'autorité) : jamais publics, transmis seulement après modération.
- **Anonymat** : réservé à Sécurité et Abus d'autorité, 3 par jour. L'API n'envoie jamais l'identité de
  l'auteur, mais elle reste enregistrée dans la base pour limiter les abus.

## Avant une vraie mise en ligne

Il manque un fournisseur SMS (`/auth/register` est désactivé quand `NODE_ENV=production`), le HTTPS,
des sauvegardes de la base et une pagination de `GET /reports`.
