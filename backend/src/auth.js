import { createHash, randomBytes, randomInt, scryptSync, timingSafeEqual } from 'node:crypto';
import { Router } from 'express';
import jwt from 'jsonwebtoken';
import { z } from 'zod';

import { tx } from './db.js';
import { HttpError, parse } from './http.js';

const CODE_TTL_MS = 10 * 60 * 1000;
const MAX_CODE_ATTEMPTS = 5;

export function hashPassword(password) {
  const salt = randomBytes(16);
  return `${salt.toString('hex')}:${scryptSync(password, salt, 64).toString('hex')}`;
}

function checkPassword(password, stored) {
  const [salt, hash] = stored.split(':').map((h) => Buffer.from(h, 'hex'));
  return timingSafeEqual(scryptSync(password, salt, 64), hash);
}

const sha256 = (s) => createHash('sha256').update(s).digest('hex');

const DUMMY_HASH = hashPassword(randomBytes(16).toString('hex'));

const phoneDigits = (s) => s.replace(/\D/g, '').replace(/^(00)?216(?=\d{8}$)/, '');

const registerSchema = z.object({
  name: z.string('Nom requis').trim().min(3, 'Saisissez votre nom complet').max(80, 'Nom trop long'),
  email: z.string('E-mail requis').trim().toLowerCase().pipe(z.email('E-mail invalide')),
  phone: z.string('Téléphone requis').transform(phoneDigits)
    .pipe(z.string().regex(/^\d{8}$/, 'Numéro à 8 chiffres')),
  password: z.string('Mot de passe requis').min(8, 'Mot de passe : 8 caractères minimum')
    .max(128, 'Mot de passe trop long'),
});
const verifySchema = z.object({
  email: z.string('E-mail requis').trim(),
  code: z.string('Code requis').trim(),
});
const loginSchema = z.object({
  identifier: z.string('Identifiant requis').trim().min(1, 'Identifiant requis'),
  password: z.string('Mot de passe requis').min(1, 'Mot de passe requis').max(128, 'Mot de passe trop long'),
});

export const publicUser = (u) => ({
  id: String(u.id),
  name: u.name,
  email: u.email,
  phone: `+216 ${u.phone}`,
  role: u.role,
  organismKey: u.organism_key,
  commune: u.commune,
  active: !!u.active,
});

export function authRoutes(db, { secret, production }) {
  const router = Router();
  const session = (u) => ({
    token: jwt.sign({}, secret, { subject: String(u.id), expiresIn: '7d', algorithm: 'HS256' }),
    user: publicUser(u),
  });

  router.post('/register', (req, res) => {
    if (production) throw new HttpError(503, "Aucun fournisseur SMS n'est configuré sur ce serveur.");
    const d = parse(registerSchema, req.body);
    const code = String(randomInt(0, 1_000_000)).padStart(6, '0');

    tx(db, () => {
      if (db.prepare('SELECT 1 FROM users WHERE verified = 1 AND (email = ? OR phone = ?)').get(d.email, d.phone)) {
        throw new HttpError(409, 'Un compte existe déjà avec cet e-mail ou ce téléphone.');
      }
      db.prepare('DELETE FROM users WHERE verified = 0 AND (email = ? OR phone = ?)').run(d.email, d.phone);
      const { lastInsertRowid } = db.prepare(
        'INSERT INTO users (name, email, phone, password_hash, created_at) VALUES (?, ?, ?, ?, ?)',
      ).run(d.name, d.email, d.phone, hashPassword(d.password), new Date().toISOString());
      db.prepare('INSERT INTO verification_codes (user_id, code_hash, expires_at) VALUES (?, ?, ?)')
        .run(lastInsertRowid, sha256(code), new Date(Date.now() + CODE_TTL_MS).toISOString());
    });
    res.status(201).json({ devCode: code });
  });

  router.post('/verify', (req, res) => {
    const d = parse(verifySchema, req.body);
    const row = db.prepare(
      `SELECT v.*, u.id FROM verification_codes v JOIN users u ON u.id = v.user_id
       WHERE u.email = ? AND u.verified = 0`).get(d.email);
    if (!row || row.expires_at < new Date().toISOString() || row.attempts >= MAX_CODE_ATTEMPTS) {
      throw new HttpError(400, 'Code expiré. Demandez un nouveau code.');
    }
    if (sha256(d.code) !== row.code_hash) {
      db.prepare('UPDATE verification_codes SET attempts = attempts + 1 WHERE user_id = ?').run(row.id);
      throw new HttpError(400, 'Code incorrect.');
    }
    tx(db, () => {
      db.prepare('UPDATE users SET verified = 1 WHERE id = ?').run(row.id);
      db.prepare('DELETE FROM verification_codes WHERE user_id = ?').run(row.id);
    });
    res.json(session(db.prepare('SELECT * FROM users WHERE id = ?').get(row.id)));
  });

  router.post('/login', (req, res) => {
    const d = parse(loginSchema, req.body);
    const u = d.identifier.includes('@')
      ? db.prepare('SELECT * FROM users WHERE email = ?').get(d.identifier)
      : db.prepare('SELECT * FROM users WHERE phone = ?').get(phoneDigits(d.identifier));
    const ok = checkPassword(d.password, u?.password_hash ?? DUMMY_HASH);
    if (!u || !ok || !u.verified) throw new HttpError(401, 'Identifiant ou mot de passe incorrect.');
    if (!u.active) throw new HttpError(403, 'Ce compte a été désactivé.');
    res.json(session(u));
  });

  return router;
}

export function requireAuth(db, secret) {
  return (req, _res, next) => {
    let id;
    try {
      const token = (req.get('authorization') ?? '').replace(/^Bearer /, '');
      id = Number(jwt.verify(token, secret, { algorithms: ['HS256'] }).sub);
    } catch {
      throw new HttpError(401, 'Session expirée. Reconnectez-vous.');
    }
    req.user = db.prepare('SELECT * FROM users WHERE id = ? AND active = 1 AND verified = 1').get(id);
    if (!req.user) throw new HttpError(401, 'Session expirée. Reconnectez-vous.');
    next();
  };
}

export const allow = (...roles) => (req, _res, next) => {
  if (!roles.includes(req.user.role)) throw new HttpError(403, 'Action non autorisée pour votre rôle.');
  next();
};
