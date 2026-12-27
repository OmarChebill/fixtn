import cors from 'cors';
import express from 'express';
import { rateLimit } from 'express-rate-limit';
import { z } from 'zod';

import { allow, authRoutes, publicUser, requireAuth } from './auth.js';
import { HttpError, parse } from './http.js';
import { ANONYMOUS_DAILY_LIMIT, anonymousToday, computeStats, reportRoutes } from './reports.js';

const userSchema = z.object({
  role: z.enum(['citoyen', 'agent', 'moderateur', 'admin'], 'Rôle inconnu'),
  organismKey: z.string().nullish(),
  active: z.boolean('État du compte requis'),
});

export function createApp(db, { secret, production = false, authLimit = 30 }) {
  const app = express();
  app.disable('x-powered-by');
  app.use(cors());
  app.use(express.json({ limit: '50kb' }));

  app.get('/health', (_req, res) => res.json({ ok: true }));

  app.use('/auth', rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: authLimit,
    standardHeaders: true,
    legacyHeaders: false,
    message: { error: 'Trop de tentatives. Réessayez dans quelques minutes.' },
  }), authRoutes(db, { secret, production }));

  app.use(requireAuth(db, secret));

  app.get('/me', (req, res) => res.json({
    user: publicUser(req.user),
    anonymousToday: anonymousToday(db, req.user.id),
    anonymousLimit: ANONYMOUS_DAILY_LIMIT,
  }));

  app.use('/reports', reportRoutes(db));

  app.get('/notifications', (req, res) => {
    const rows = db.prepare('SELECT * FROM notifications WHERE user_id = ? ORDER BY id DESC LIMIT 100').all(req.user.id);
    res.json(rows.map((n) => ({
      id: String(n.id),
      type: n.type,
      title: n.title,
      body: n.body,
      date: n.created_at,
      reportId: n.report_id === null ? null : `FX-${n.report_id}`,
      read: !!n.read,
    })));
  });
  app.post('/notifications/read', (req, res) => {
    db.prepare('UPDATE notifications SET read = 1 WHERE user_id = ?').run(req.user.id);
    res.status(204).end();
  });

  app.get('/stats', allow('admin'), (_req, res) => res.json(computeStats(db)));

  app.get('/admin/users', allow('admin'), (_req, res) => {
    res.json(db.prepare('SELECT * FROM users WHERE verified = 1 ORDER BY name').all().map(publicUser));
  });
  app.put('/admin/users/:userId', allow('admin'), (req, res) => {
    const d = parse(userSchema, req.body);
    const target = db.prepare('SELECT * FROM users WHERE id = ? AND verified = 1').get(Number(req.params.userId) || 0);
    if (!target) throw new HttpError(404, 'Utilisateur introuvable.');
    if (target.id === req.user.id) throw new HttpError(409, 'Vous ne pouvez pas modifier votre propre compte.');
    const organism = d.role === 'agent' ? d.organismKey : null;
    if (d.role === 'agent' && !db.prepare('SELECT 1 FROM organisms WHERE key = ?').get(organism ?? '')) {
      throw new HttpError(400, "Choisissez le service de l'agent.");
    }
    db.prepare('UPDATE users SET role = ?, organism_key = ?, active = ? WHERE id = ?')
      .run(d.role, organism, +d.active, target.id);
    res.json(publicUser(db.prepare('SELECT * FROM users WHERE id = ?').get(target.id)));
  });

  app.use(() => { throw new HttpError(404, 'Adresse inconnue.'); });
  app.use((err, _req, res, _next) => {
    if (err instanceof HttpError) return res.status(err.status).json({ error: err.message });
    if (err.type === 'entity.too.large') return res.status(413).json({ error: 'Fichier trop volumineux (6 Mo maximum).' });
    if (err.type === 'entity.parse.failed') return res.status(400).json({ error: 'Requête mal formée.' });
    console.error(err);
    res.status(500).json({ error: 'Erreur interne du serveur.' });
  });
  return app;
}
