import { mkdirSync, readFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { DatabaseSync } from 'node:sqlite';

import { categories, organisms } from './catalog.js';

export function openDb(path) {
  if (path !== ':memory:') mkdirSync(dirname(path), { recursive: true });
  const db = new DatabaseSync(path);
  db.exec('PRAGMA foreign_keys = ON; PRAGMA journal_mode = WAL;');
  db.exec(readFileSync(new URL('./schema.sql', import.meta.url), 'utf8'));

  const org = db.prepare(
    `INSERT INTO organisms (key, name, phone) VALUES (?, ?, ?)
     ON CONFLICT(key) DO UPDATE SET name = excluded.name, phone = excluded.phone`);
  for (const o of organisms) org.run(o.key, o.name, o.phone ?? null);

  const cat = db.prepare(
    `INSERT INTO categories VALUES (?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(id) DO UPDATE SET name = excluded.name, organism_key = excluded.organism_key,
       sensitive = excluded.sensitive, anonymity_allowed = excluded.anonymity_allowed,
       urgent_by_default = excluded.urgent_by_default, urgency_threshold = excluded.urgency_threshold`);
  for (const c of categories) {
    cat.run(c.id, c.name, c.organism, +!!c.sensitive, +!!c.anonymity, +!!c.urgent, c.threshold);
  }
  return db;
}

export function tx(db, fn) {
  db.exec('BEGIN IMMEDIATE');
  try {
    const result = fn();
    db.exec('COMMIT');
    return result;
  } catch (e) {
    db.exec('ROLLBACK');
    throw e;
  }
}
