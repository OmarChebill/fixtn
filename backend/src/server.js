import { randomBytes } from 'node:crypto';

import { createApp } from './app.js';
import { openDb } from './db.js';
import { seedDemo } from './seed.js';

const production = process.env.NODE_ENV === 'production';
let secret = process.env.JWT_SECRET;
if (!secret) {
  if (production) {
    console.error('JWT_SECRET est obligatoire en production (voir .env.example).');
    process.exit(1);
  }
  secret = randomBytes(48).toString('hex');
  console.warn('JWT_SECRET absent : secret temporaire, les sessions seront perdues au redémarrage.');
}

const db = openDb(process.env.DB_PATH || 'data/fixtn.db');
if (!production && db.prepare('SELECT COUNT(*) AS n FROM users').get().n === 0) {
  seedDemo(db);
  console.log('Base vide : données de démonstration ajoutées (comptes dans src/seed.js).');
}

const port = Number(process.env.PORT) || 3000;
const host = process.env.HOST || '127.0.0.1';
createApp(db, { secret, production }).listen(port, host, (err) => {
  if (err) {
    console.error(err.code === 'EADDRINUSE' ? `Le port ${port} est déjà utilisé.` : err);
    process.exit(1);
  }
  console.log(`API FixTn : http://${host}:${port}`);
});
