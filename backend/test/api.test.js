import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';

import { createApp } from '../src/app.js';
import { openDb } from '../src/db.js';
import { cleanImage } from '../src/images.js';
import { DEMO_PASSWORD, seedDemo } from '../src/seed.js';

let server;
let base;
const tokens = {};

async function call(who, method, path, body, raw) {
  const res = await fetch(base + path, {
    method,
    headers: {
      ...(who && { Authorization: `Bearer ${tokens[who] ?? who}` }),
      'Content-Type': raw ? 'image/jpeg' : 'application/json',
    },
    body: raw ?? (body && JSON.stringify(body)),
  });
  const type = res.headers.get('content-type') ?? '';
  return { status: res.status, body: type.includes('json') ? await res.json() : Buffer.from(await res.arrayBuffer()) };
}

const login = (identifier, password = DEMO_PASSWORD) => call(null, 'POST', '/auth/login', { identifier, password });
const newReport = (over = {}) => ({
  title: 'Banc cassé au parc', description: 'Le banc est cassé depuis plusieurs jours.', address: 'Parc, Sousse',
  categoryId: 'voirie', lat: 35.82, lng: 10.61, ...over,
});

before(async () => {
  const db = openDb(':memory:');
  seedDemo(db);
  server = createApp(db, { secret: 'test-secret', authLimit: 1000 }).listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
  for (const who of ['citoyen', 'agent', 'steg', 'controle', 'moderateur', 'admin']) {
    tokens[who] = (await login(`${who}@fixtn.tn`)).body.token;
  }
  const reg = await call(null, 'POST', '/auth/register', { name: 'Voisin Test', email: 'Voisin@Test.tn', phone: '+216 98 765 432', password: 'motdepasse1' });
  tokens.voisin = (await call(null, 'POST', '/auth/verify', { email: 'voisin@test.tn', code: reg.body.devCode })).body.token;
});
after(() => server.close());

test('connexion : e-mail ou téléphone, mauvais mot de passe refusé', async () => {
  assert.equal((await login('98765432', 'motdepasse1')).status, 200);
  assert.equal((await login('citoyen@fixtn.tn', 'mauvais')).status, 401);
  assert.equal((await login('inconnu@fixtn.tn')).status, 401);
  assert.equal((await call(null, 'GET', '/reports')).status, 401);
  assert.equal((await call('faux.jeton.ici', 'GET', '/reports')).status, 401);
});

test('inscription : compte inutilisable avant vérification, code bloqué après 5 erreurs', async () => {
  const d = { name: 'Nouveau Compte', email: 'nouveau@test.tn', phone: '91111111', password: 'motdepasse1' };
  const { devCode } = (await call(null, 'POST', '/auth/register', d)).body;
  assert.equal((await login(d.email, d.password)).status, 401);
  const wrong = devCode === '000000' ? '111111' : '000000';
  for (let i = 0; i < 5; i++) assert.equal((await call(null, 'POST', '/auth/verify', { email: d.email, code: wrong })).status, 400);
  assert.equal((await call(null, 'POST', '/auth/verify', { email: d.email, code: devCode })).status, 400);
  assert.equal((await call(null, 'POST', '/auth/register', { ...d, email: 'citoyen@fixtn.tn' })).status, 409);
});

test('cycle complet : création, prise en charge, résolution, avis', async () => {
  const { status, body: r } = await call('citoyen', 'POST', '/reports', newReport());
  assert.equal(status, 201);
  assert.equal(r.status, 'recu');
  const st = (who, s, note) => call(who, 'PUT', `/reports/${r.id}/status`, { status: s, note });
  assert.equal((await st('citoyen', 'enCours')).status, 403);
  assert.equal((await st('steg', 'enCours')).status, 403);
  assert.equal((await st('agent', 'resolu')).status, 409);
  assert.equal((await st('agent', 'rejete')).status, 400);
  assert.equal((await st('agent', 'enCours')).body.status, 'enCours');
  assert.equal((await call('citoyen', 'PATCH', `/reports/${r.id}`, newReport())).status, 409);
  assert.equal((await call('citoyen', 'DELETE', `/reports/${r.id}`)).status, 409);
  assert.equal((await st('agent', 'resolu', 'Banc remplacé')).body.status, 'resolu');
  const notifs = (await call('citoyen', 'GET', '/notifications')).body.filter((n) => n.reportId === r.id);
  assert.deepEqual(notifs.map((n) => n.type), ['resolu', 'enCours']);
  assert.equal((await call('voisin', 'PUT', `/reports/${r.id}/rating`, { stars: 5 })).status, 403);
  assert.equal((await call('citoyen', 'PUT', `/reports/${r.id}/rating`, { stars: 4 })).body.rating, 4);
  assert.equal((await call('citoyen', 'PUT', `/reports/${r.id}/rating`, { stars: 1 })).status, 409);
});

test("modification et suppression réservées à l'auteur", async () => {
  const { body: r } = await call('citoyen', 'POST', '/reports', newReport());
  assert.equal((await call('voisin', 'PATCH', `/reports/${r.id}`, newReport())).status, 403);
  assert.equal((await call('voisin', 'DELETE', `/reports/${r.id}`)).status, 403);
  assert.equal((await call('citoyen', 'PATCH', `/reports/${r.id}`, newReport({ title: 'Titre corrigé' }))).body.title, 'Titre corrigé');
  assert.equal((await call('citoyen', 'DELETE', `/reports/${r.id}`)).status, 204);
  assert.equal((await call('citoyen', 'GET', `/reports/${r.id}`)).status, 404);
});

test("un UP franchit le seuil d'urgence et alerte l'agent une seule fois", async () => {
  const up = (m) => call('voisin', m, '/reports/FX-2401/up');
  const first = (await up('PUT')).body;
  assert.equal(first.crossed, true);
  assert.equal(first.report.ups, 8);
  assert.equal((await up('PUT')).body.report.ups, 8);
  const alerts = (await call('agent', 'GET', '/notifications')).body.filter((n) => n.type === 'urgent');
  assert.equal(alerts.length, 1);
  assert.equal((await up('DELETE')).body.report.ups, 7);
  assert.equal((await call('citoyen', 'PUT', '/reports/FX-2405/up')).status, 403, 'pas de UP sur son propre signalement');
  assert.equal((await call('agent', 'PUT', '/reports/FX-2401/up')).status, 403);
});

test('cas sensible : invisible au public, transmis après modération', async () => {
  const { body: r } = await call('voisin', 'POST', '/reports', newReport({ categoryId: 'abus', anonymous: true }));
  assert.equal(r.status, 'enModeration');
  const see = async (who) => (await call(who, 'GET', `/reports/${r.id}`)).status;
  for (const who of ['citoyen', 'agent', 'controle', 'admin']) assert.equal(await see(who), 404, who);
  assert.equal(await see('moderateur'), 200);
  assert.equal((await call('citoyen', 'PUT', `/reports/${r.id}/moderation`, { approve: true })).status, 404);
  assert.equal((await call('moderateur', 'PUT', `/reports/${r.id}/moderation`, { approve: false })).status, 400);
  assert.equal((await call('moderateur', 'PUT', `/reports/${r.id}/moderation`, { approve: true })).body.status, 'recu');
  assert.equal(await see('controle'), 200);
  for (const who of ['citoyen', 'agent', 'admin']) assert.equal(await see(who), 404, who);
  assert.ok((await call('controle', 'GET', '/notifications')).body.some((n) => n.reportId === r.id));
  assert.ok((await call('voisin', 'GET', '/notifications')).body.some((n) => n.reportId === r.id));
});

test("l'identité d'un auteur anonyme ne fuit jamais", async () => {
  const { body: r } = await call('voisin', 'POST', '/reports', newReport({ categoryId: 'securite', anonymous: true }));
  await call('voisin', 'POST', `/reports/${r.id}/comments`, { text: 'Toujours en cours' });
  for (const who of ['citoyen', 'agent', 'moderateur', 'admin']) {
    const res = (await call(who, 'GET', '/reports')).body.find((x) => x.id === r.id);
    assert.ok(res);
    assert.ok(!JSON.stringify(res).includes('Voisin'), who);
    assert.equal(res.mine, false);
    assert.equal('authorId' in res, false);
  }
});

test("anonymat : catégories limitées, 3 par jour même après suppression", async () => {
  const anon = (categoryId) => call('citoyen', 'POST', '/reports', newReport({ categoryId, anonymous: true }));
  assert.equal((await anon('voirie')).status, 400);
  for (let i = 0; i < 3; i++) {
    const { status, body } = await anon('securite');
    assert.equal(status, 201);
    await call('citoyen', 'DELETE', `/reports/${body.id}`);
  }
  assert.equal((await anon('securite')).status, 429);
  assert.equal((await call('citoyen', 'GET', '/me')).body.anonymousToday, 3);
});

test('données invalides refusées avec un message en français', async () => {
  for (const bad of [{ title: 'x' }, { description: 'court' }, { lat: 48.8, lng: 2.3 }, { lat: undefined }, { categoryId: 'zzz' }]) {
    const { status, body } = await call('citoyen', 'POST', '/reports', newReport(bad));
    assert.equal(status, 400);
    assert.equal(typeof body.error, 'string');
    assert.doesNotMatch(body.error, /Invalid|expected/);
  }
});

test('administration : gestion des comptes et statistiques', async () => {
  assert.equal((await call('citoyen', 'GET', '/admin/users')).status, 403);
  assert.equal((await call('citoyen', 'GET', '/stats')).status, 403);
  const users = (await call('admin', 'GET', '/admin/users')).body;
  assert.ok(!JSON.stringify(users).includes('hash'));
  const reg = await call(null, 'POST', '/auth/register', { name: 'Futur Agent', email: 'futur@test.tn', phone: '92222222', password: 'motdepasse1' });
  const { token, user } = (await call(null, 'POST', '/auth/verify', { email: 'futur@test.tn', code: reg.body.devCode })).body;
  const put = (id, b) => call('admin', 'PUT', `/admin/users/${id}`, b);
  assert.equal((await put(user.id, { role: 'agent', active: true })).status, 400);
  assert.equal((await put(user.id, { role: 'agent', organismKey: 'sonede', active: true })).body.organismKey, 'sonede');
  await put(user.id, { role: 'citoyen', active: false });
  assert.equal((await call(token, 'GET', '/me')).status, 401, 'le jeton d’un compte désactivé est refusé');
  assert.equal((await login('futur@test.tn', 'motdepasse1')).status, 403);
  const me = users.find((u) => u.role === 'admin');
  assert.equal((await put(me.id, { role: 'citoyen', active: true })).status, 409);
  const stats = (await call('admin', 'GET', '/stats')).body;
  assert.ok(stats.total >= 10 && stats.byOrganism.steg.total === 1);
});

test('un contenu signalé prévient les modérateurs une seule fois', async () => {
  await call('voisin', 'PUT', '/reports/FX-2407/flag');
  await call('voisin', 'PUT', '/reports/FX-2407/flag');
  assert.equal((await call('moderateur', 'GET', '/notifications')).body.filter((n) => n.type === 'abus').length, 1);
  const { status, body } = await call('moderateur', 'PUT', '/reports/FX-2407/moderation', { approve: false, reason: 'Contenu abusif' });
  assert.equal(status, 200);
  assert.equal(body.status, 'rejete');
  assert.equal((await call('voisin', 'GET', '/reports/FX-2407')).status, 404);
});

function jpegWithExif() {
  const pixel = Buffer.from('/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/wAALCAABAAEBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAACf/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEAAD8AVN//2Q==', 'base64');
  const body = Buffer.concat([
    Buffer.from('Exif\0\0II*\0', 'latin1'), Buffer.from([8, 0, 0, 0, 1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0]),
    Buffer.from('GPS-SECRET-35.82'),
  ]);
  const head = Buffer.from([0xff, 0xe1, 0, 0]);
  head.writeUInt16BE(body.length + 2, 2);
  return Buffer.concat([pixel.subarray(0, 2), head, body, pixel.subarray(2), Buffer.from('APRES-FIN')]);
}

test('photos : GPS supprimé, orientation gardée, accès protégé', async () => {
  const { body: r } = await call('voisin', 'POST', '/reports', newReport({ categoryId: 'abus' }));
  const up = (buf, who = 'voisin') => call(who, 'POST', `/reports/${r.id}/photos`, null, buf);
  const { status, body } = await up(jpegWithExif());
  assert.equal(status, 201);
  const path = `/reports/${r.id}/photos/${body.photos[0]}`;
  const img = (await call('voisin', 'GET', path)).body;
  assert.ok(!img.includes('GPS-SECRET') && !img.includes('APRES-FIN'));
  assert.deepEqual([...img.subarray(-2)], [0xff, 0xd9]);
  assert.ok(img.includes(Buffer.from([0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, 6])), 'orientation conservée');
  assert.deepEqual(cleanImage(img).data, img, 'nettoyer deux fois donne le même résultat');
  assert.equal((await call('citoyen', 'GET', path)).status, 404);
  assert.equal((await up(Buffer.from('<html>pas une image</html>'))).status, 415);
  assert.equal((await up(jpegWithExif().subarray(0, 40))).status, 400);
  await up(jpegWithExif());
  await up(jpegWithExif());
  assert.equal((await up(jpegWithExif())).status, 409);
});
