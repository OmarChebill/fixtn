import express, { Router } from 'express';
import { z } from 'zod';

import { allow } from './auth.js';
import { tx } from './db.js';
import { HttpError, parse } from './http.js';
import { cleanImage } from './images.js';

export const ANONYMOUS_DAILY_LIMIT = 3;
const MAX_PHOTOS = 3;
const now = () => new Date().toISOString();

const SELECT_REPORT = `
  SELECT r.*, u.name AS author_name,
         c.name AS category_name, c.sensitive, c.urgent_by_default, c.urgency_threshold,
         c.organism_key, o.name AS organism_name,
         (SELECT COUNT(*) FROM votes   v WHERE v.report_id = r.id) AS ups,
         (SELECT COUNT(*) FROM reposts p WHERE p.report_id = r.id) AS reposts
  FROM reports r
  JOIN users u      ON u.id = r.author_id
  JOIN categories c ON c.id = r.category_id
  JOIN organisms o  ON o.key = c.organism_key`;

const isOpen = (r) => r.status !== 'resolu' && r.status !== 'rejete';
const isPublic = (r) => !r.sensitive && r.status !== 'enModeration' && r.status !== 'rejete';

export function priorityScore(r, at = Date.now()) {
  const waiting = r.status === 'envoye' || r.status === 'recu';
  const days = waiting ? Math.floor((at - Date.parse(r.created_at)) / 86_400_000) : 0;
  return (r.urgent_by_default ? 50 : 10) + r.ups * 3 + r.reposts * 2 + days * 2;
}
const isUrgent = (r) => isOpen(r) && priorityScore(r) >= r.urgency_threshold;

function canSee(user, r) {
  if (r.author_id === user.id || isPublic(r)) return true;
  if (user.role === 'moderateur') return !!r.sensitive || r.status === 'rejete';
  if (user.role === 'agent') return r.organism_key === user.organism_key && r.status !== 'enModeration';
  return false;
}

function groupBy(rows) {
  const map = new Map();
  for (const row of rows) map.set(row.report_id, [...(map.get(row.report_id) ?? []), row]);
  return (id) => map.get(id) ?? [];
}

function serialize(db, user, rows) {
  const ids = JSON.stringify(rows.map((r) => r.id));
  const related = (sql) => groupBy(db.prepare(sql).all(ids));
  const within = 'report_id IN (SELECT value FROM json_each(?))';
  const comments = related(`SELECT c.*, u.name FROM comments c JOIN users u ON u.id = c.user_id WHERE c.${within} ORDER BY c.id`);
  const events = related(`SELECT * FROM status_events WHERE ${within} ORDER BY id`);
  const photos = related(`SELECT id, report_id FROM photos WHERE ${within} ORDER BY id`);
  const mine = (table) => new Set(
    db.prepare(`SELECT report_id FROM ${table} WHERE user_id = ?`).all(user.id).map((v) => v.report_id));
  const upped = mine('votes');
  const reposted = mine('reposts');

  return rows.map((r) => ({
    id: `FX-${r.id}`,
    title: r.title,
    description: r.description,
    categoryId: r.category_id,
    lat: r.lat,
    lng: r.lng,
    address: r.address,
    commune: r.commune,
    anonymous: !!r.anonymous,
    mine: r.author_id === user.id,
    authorName: r.anonymous ? 'Citoyen anonyme' : r.author_name,
    createdAt: r.created_at,
    status: r.status,
    rejectReason: r.reject_reason,
    resolvedAt: r.resolved_at,
    rating: r.rating,
    ratingComment: r.rating_comment,
    ups: r.ups,
    upped: upped.has(r.id),
    reposts: r.reposts,
    reposted: reposted.has(r.id),
    photos: photos(r.id).map((p) => p.id),
    comments: comments(r.id).map((c) => ({
      author: r.anonymous && c.user_id === r.author_id ? 'Auteur (anonyme)' : c.name,
      text: c.text,
      date: c.created_at,
    })),
    history: events(r.id).map((e) => ({ status: e.status, note: e.note, date: e.created_at })),
  }));
}

export function anonymousToday(db, userId) {
  const hour = 3_600_000;
  const day = 24 * hour;
  const midnight = Math.floor((Date.now() + hour) / day) * day - hour;
  return db.prepare('SELECT COUNT(*) AS n FROM anonymous_usage WHERE user_id = ? AND created_at >= ?')
    .get(userId, new Date(midnight).toISOString()).n;
}

export function addEvent(db, reportId, status, note, at = now()) {
  db.prepare('INSERT INTO status_events (report_id, status, note, created_at) VALUES (?, ?, ?, ?)')
    .run(reportId, status, note ?? null, at);
}

function notify(db, userIds, reportId, type, title, body) {
  const st = db.prepare(
    'INSERT INTO notifications (user_id, report_id, type, title, body, created_at) VALUES (?, ?, ?, ?, ?, ?)');
  for (const id of userIds) st.run(id, reportId, type, title, body, now());
}
const agentsOf = (db, key) => db.prepare(
  "SELECT id FROM users WHERE role = 'agent' AND organism_key = ? AND active = 1").all(key).map((u) => u.id);
const moderators = (db) => db.prepare(
  "SELECT id FROM users WHERE role = 'moderateur' AND active = 1").all().map((u) => u.id);

function notifyAgents(db, r) {
  const urgent = isUrgent(r);
  notify(db, agentsOf(db, r.organism_key), r.id, urgent ? 'urgent' : 'recu',
    urgent ? 'Signalement URGENT reçu' : 'Nouveau signalement reçu', `FX-${r.id} : ${r.title}`);
}

const text = (label, min, max) => z.string(`${label} : champ requis`).trim()
  .min(min, `${label} : ${min} caractères minimum`).max(max, `${label} : ${max} caractères maximum`);
const editable = {
  title: text('Titre', 5, 80),
  description: text('Description', 15, 500),
  address: text('Adresse', 3, 200),
};
const createSchema = z.object({
  ...editable,
  categoryId: z.string('Choisissez une catégorie'),
  lat: z.number('Position requise').min(30, 'Position hors de Tunisie').max(38, 'Position hors de Tunisie'),
  lng: z.number('Position requise').min(7, 'Position hors de Tunisie').max(12.5, 'Position hors de Tunisie'),
  anonymous: z.boolean().default(false),
});
const statusSchema = z.object({
  status: z.enum(['enCours', 'resolu', 'rejete'], 'Statut inconnu'),
  note: z.string().trim().max(300, 'Note : 300 caractères maximum').optional(),
});
const moderationSchema = z.object({
  approve: z.boolean('Décision requise'),
  reason: z.string().trim().max(300, 'Motif : 300 caractères maximum').optional(),
});
const ratingSchema = z.object({
  stars: z.int('Note entre 1 et 5').min(1, 'Note entre 1 et 5').max(5, 'Note entre 1 et 5'),
  comment: z.string().trim().max(300, 'Avis : 300 caractères maximum').optional(),
});

export function reportRoutes(db) {
  const router = Router();

  const load = (id) => db.prepare(`${SELECT_REPORT} WHERE r.id = ?`).get(id);
  const send = (req, res, id, status = 200) => res.status(status).json(serialize(db, req.user, [load(id)])[0]);

  router.param('id', (req, _res, next, value) => {
    const m = /^FX-(\d{1,12})$/.exec(value);
    const r = m && load(Number(m[1]));
    if (!r || !canSee(req.user, r)) throw new HttpError(404, 'Signalement introuvable.');
    req.report = r;
    next();
  });

  const authorOnly = (req, _res, next) => {
    if (req.report.author_id !== req.user.id) throw new HttpError(403, "Seul l'auteur peut faire cette action.");
    next();
  };
  const notStarted = (req, _res, next) => {
    if (!['recu', 'enModeration'].includes(req.report.status)) {
      throw new HttpError(409, "Ce signalement est déjà traité : il n'est plus modifiable.");
    }
    next();
  };
  const publicOnly = (req, _res, next) => {
    if (!isPublic(req.report)) throw new HttpError(403, "Ce signalement n'est pas public.");
    next();
  };

  router.get('/', (req, res) => {
    const rows = db.prepare(`${SELECT_REPORT} ORDER BY r.created_at DESC`).all();
    res.json(serialize(db, req.user, rows.filter((r) => canSee(req.user, r))));
  });

  router.get('/:id', (req, res) => send(req, res, req.report.id));

  router.post('/', allow('citoyen'), (req, res) => {
    const d = parse(createSchema, req.body);
    const cat = db.prepare(
      'SELECT c.*, o.name AS organism_name FROM categories c JOIN organisms o ON o.key = c.organism_key WHERE c.id = ?',
    ).get(d.categoryId);
    if (!cat) throw new HttpError(400, 'Catégorie inconnue.');
    if (d.anonymous && !cat.anonymity_allowed) {
      throw new HttpError(400, "L'anonymat n'est pas disponible pour cette catégorie.");
    }
    if (d.anonymous && anonymousToday(db, req.user.id) >= ANONYMOUS_DAILY_LIMIT) {
      throw new HttpError(429, 'Limite quotidienne de signalements anonymes atteinte.');
    }

    const id = tx(db, () => {
      const at = now();
      const status = cat.sensitive ? 'enModeration' : 'recu';
      const { lastInsertRowid } = db.prepare(
        `INSERT INTO reports (title, description, category_id, author_id, anonymous, lat, lng, address, status, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      ).run(d.title, d.description, cat.id, req.user.id, +d.anonymous, d.lat, d.lng, d.address, status, at);
      if (d.anonymous) db.prepare('INSERT INTO anonymous_usage VALUES (?, ?)').run(req.user.id, at);
      addEvent(db, lastInsertRowid, 'envoye', null, at);
      if (cat.sensitive) {
        addEvent(db, lastInsertRowid, 'enModeration', 'En attente de vérification', at);
        notify(db, moderators(db), lastInsertRowid, 'moderation',
          'Nouveau signalement sensible à vérifier', `FX-${lastInsertRowid} : ${d.title}`);
      } else {
        addEvent(db, lastInsertRowid, 'recu', `Transmis à ${cat.organism_name}`, at);
        notifyAgents(db, load(lastInsertRowid));
      }
      return lastInsertRowid;
    });
    send(req, res, id, 201);
  });

  router.patch('/:id', authorOnly, notStarted, (req, res) => {
    const d = parse(z.object(editable), req.body);
    db.prepare('UPDATE reports SET title = ?, description = ?, address = ? WHERE id = ?')
      .run(d.title, d.description, d.address, req.report.id);
    send(req, res, req.report.id);
  });

  router.delete('/:id', authorOnly, notStarted, (req, res) => {
    db.prepare('DELETE FROM reports WHERE id = ?').run(req.report.id);
    res.status(204).end();
  });

  router.post('/:id/photos', authorOnly, notStarted,
    express.raw({ type: ['image/*', 'application/octet-stream'], limit: '6mb' }), (req, res) => {
      if (!Buffer.isBuffer(req.body)) throw new HttpError(400, 'Photo manquante.');
      const { n } = db.prepare('SELECT COUNT(*) AS n FROM photos WHERE report_id = ?').get(req.report.id);
      if (n >= MAX_PHOTOS) throw new HttpError(409, `Maximum ${MAX_PHOTOS} photos.`);
      const { mime, data } = cleanImage(req.body);
      db.prepare('INSERT INTO photos (report_id, mime, data) VALUES (?, ?, ?)').run(req.report.id, mime, data);
      send(req, res, req.report.id, 201);
    });

  router.get('/:id/photos/:photoId', (req, res) => {
    const p = db.prepare('SELECT * FROM photos WHERE id = ? AND report_id = ?')
      .get(Number(req.params.photoId) || 0, req.report.id);
    if (!p) throw new HttpError(404, 'Photo introuvable.');
    res.set({ 'Content-Type': p.mime, 'X-Content-Type-Options': 'nosniff', 'Cache-Control': 'private, max-age=3600' });
    res.send(Buffer.from(p.data));
  });

  function withEscalation(req, fn) {
    const { id } = req.report;
    const before = isUrgent(req.report);
    return tx(db, () => {
      fn(id, req.user.id);
      const after = load(id);
      const crossed = !before && isUrgent(after);
      if (crossed) {
        notify(db, agentsOf(db, after.organism_key), id, 'urgent', 'Signalement marqué URGENT',
          `FX-${id} a atteint le seuil d'urgence grâce au soutien des citoyens.`);
      }
      return crossed;
    });
  }
  const supportable = [allow('citoyen'), publicOnly, (req, _res, next) => {
    if (req.report.author_id === req.user.id) {
      throw new HttpError(403, 'Vous ne pouvez pas soutenir votre propre signalement.');
    }
    if (!isOpen(req.report)) throw new HttpError(409, 'Ce signalement est clos.');
    next();
  }];

  router.put('/:id/up', supportable, (req, res) => {
    const crossed = withEscalation(req, (r, u) =>
      db.prepare('INSERT OR IGNORE INTO votes VALUES (?, ?)').run(r, u));
    res.json({ crossed, report: serialize(db, req.user, [load(req.report.id)])[0] });
  });
  router.delete('/:id/up', supportable, (req, res) => {
    db.prepare('DELETE FROM votes WHERE report_id = ? AND user_id = ?').run(req.report.id, req.user.id);
    res.json({ crossed: false, report: serialize(db, req.user, [load(req.report.id)])[0] });
  });
  router.put('/:id/repost', supportable, (req, res) => {
    const crossed = withEscalation(req, (r, u) =>
      db.prepare('INSERT OR IGNORE INTO reposts VALUES (?, ?)').run(r, u));
    res.json({ crossed, report: serialize(db, req.user, [load(req.report.id)])[0] });
  });

  router.post('/:id/comments', publicOnly, (req, res) => {
    const d = parse(z.object({ text: text('Commentaire', 1, 500) }), req.body);
    db.prepare('INSERT INTO comments (report_id, user_id, text, created_at) VALUES (?, ?, ?, ?)')
      .run(req.report.id, req.user.id, d.text, now());
    send(req, res, req.report.id, 201);
  });

  router.put('/:id/flag', publicOnly, (req, res) => {
    tx(db, () => {
      const { changes } = db.prepare('INSERT OR IGNORE INTO flags VALUES (?, ?)').run(req.report.id, req.user.id);
      if (changes) {
        notify(db, moderators(db), req.report.id, 'abus', 'Contenu signalé comme abusif',
          `FX-${req.report.id} : ${req.report.title}`);
      }
    });
    res.status(204).end();
  });

  router.put('/:id/rating', authorOnly, (req, res) => {
    const d = parse(ratingSchema, req.body);
    if (req.report.status !== 'resolu') throw new HttpError(409, "Le problème n'est pas encore résolu.");
    if (req.report.rating !== null) throw new HttpError(409, 'Vous avez déjà donné votre avis.');
    db.prepare('UPDATE reports SET rating = ?, rating_comment = ? WHERE id = ?')
      .run(d.stars, d.comment || null, req.report.id);
    send(req, res, req.report.id);
  });

  const TRANSITIONS = { recu: ['enCours', 'rejete'], enCours: ['resolu', 'rejete'] };

  router.put('/:id/status', allow('agent'), (req, res) => {
    const d = parse(statusSchema, req.body);
    const r = req.report;
    if (r.organism_key !== req.user.organism_key) {
      throw new HttpError(403, "Ce signalement relève d'un autre service.");
    }
    if (!TRANSITIONS[r.status]?.includes(d.status)) {
      throw new HttpError(409, 'Ce changement de statut est impossible.');
    }
    if (d.status === 'rejete' && !d.note) throw new HttpError(400, 'Un motif de rejet est obligatoire.');
    const note = d.note || (d.status === 'enCours' ? `Pris en charge par ${req.user.name}` : 'Problème résolu');

    tx(db, () => {
      db.prepare('UPDATE reports SET status = ?, resolved_at = ?, reject_reason = ? WHERE id = ?')
        .run(d.status, d.status === 'resolu' ? now() : null, d.status === 'rejete' ? note : null, r.id);
      addEvent(db, r.id, d.status, note);
      const [title, body] = {
        enCours: ['en cours', 'Votre signalement est en cours de traitement.'],
        resolu: ['résolu', 'Problème résolu. Donnez votre avis sur le service.'],
        rejete: ['rejeté', `Motif : ${note}`],
      }[d.status];
      notify(db, [r.author_id], r.id, d.status, `FX-${r.id} : ${title}`, body);
    });
    send(req, res, r.id);
  });

  router.put('/:id/moderation', allow('moderateur'), (req, res) => {
    const d = parse(moderationSchema, req.body);
    const r = req.report;
    if (d.approve ? r.status !== 'enModeration' : !isOpen(r)) {
      throw new HttpError(409, 'Ce signalement a déjà été vérifié.');
    }
    if (!d.approve && !d.reason) throw new HttpError(400, 'Un motif de refus est obligatoire.');

    tx(db, () => {
      const status = d.approve ? 'recu' : 'rejete';
      const note = d.approve ? `Validé et transmis à ${r.organism_name}` : d.reason;
      db.prepare('UPDATE reports SET status = ?, reject_reason = ? WHERE id = ?')
        .run(status, d.approve ? null : note, r.id);
      addEvent(db, r.id, status, note);
      notify(db, [r.author_id], r.id, status,
        `FX-${r.id} : ${d.approve ? 'validé' : 'refusé'}`, d.approve ? `Transmis à ${r.organism_name}.` : `Motif : ${note}`);
      if (d.approve) notifyAgents(db, load(r.id));
    });
    send(req, res, r.id);
  });

  return router;
}

export function computeStats(db) {
  const rows = db.prepare(SELECT_REPORT).all();
  const count = (key) => rows.reduce((m, r) => ({ ...m, [r[key]]: (m[r[key]] ?? 0) + 1 }), {});
  const resolved = rows.filter((r) => r.status === 'resolu');
  const days = resolved.map((r) => (Date.parse(r.resolved_at) - Date.parse(r.created_at)) / 86_400_000);
  const byOrganism = {};
  for (const r of rows) {
    const o = (byOrganism[r.organism_key] ??= { total: 0, resolved: 0 });
    o.total++;
    if (r.status === 'resolu') o.resolved++;
  }
  return {
    total: rows.length,
    resolved: resolved.length,
    urgentOpen: rows.filter(isUrgent).length,
    avgResolutionDays: days.length ? days.reduce((a, b) => a + b, 0) / days.length : 0,
    byCategory: count('category_id'),
    byOrganism,
  };
}
