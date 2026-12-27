import { openDb, tx } from './db.js';
import { seedDemo } from './seed.js';

if (process.env.NODE_ENV === 'production') {
  console.error('Refusé en production : cette commande efface toutes les données.');
  process.exit(1);
}
const db = openDb(process.env.DB_PATH || 'data/fixtn.db');
tx(db, () => {
  for (const t of ['reports', 'anonymous_usage', 'notifications', 'verification_codes', 'users']) db.exec(`DELETE FROM ${t}`);
});
seedDemo(db);
console.log('Données de démonstration réinitialisées.');
