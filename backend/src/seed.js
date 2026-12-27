import { randomBytes } from 'node:crypto';

import { hashPassword } from './auth.js';
import { tx } from './db.js';
import { addEvent } from './reports.js';

export const DEMO_PASSWORD = 'fixtn-demo-2026';
export const DEMO_ACCOUNTS = [
  { email: 'citoyen@fixtn.tn', name: 'Ahmed Ben Salah', phone: '20000001', role: 'citoyen' },
  { email: 'agent@fixtn.tn', name: 'Sana Trabelsi', phone: '20000002', role: 'agent', organism: 'municipalite' },
  { email: 'steg@fixtn.tn', name: 'Walid Gharbi', phone: '20000003', role: 'agent', organism: 'steg' },
  { email: 'controle@fixtn.tn', name: 'Hela Mansour', phone: '20000004', role: 'agent', organism: 'controle' },
  { email: 'moderateur@fixtn.tn', name: 'Karim Jlassi', phone: '20000005', role: 'moderateur' },
  { email: 'admin@fixtn.tn', name: 'Admin FixTn', phone: '20000006', role: 'admin' },
];

const RESIDENTS = [
  'Mariem Khelifi', 'Sami Trabelsi', 'Nour Hamdi', 'Youssef Ayari', 'Ines Bouazizi', 'Mehdi Chaabane',
  'Rania Zouari', 'Bilel Sassi', 'Amira Ferchichi', 'Oussama Dridi', 'Salma Guesmi', 'Hatem Louati',
  'Dorra Mejri', 'Anis Karoui', 'Leila Saidi', 'Tarek Hajji',
];

const HOUR = 3_600_000;
const DAY = 24 * HOUR;

const REPORTS = [
  { author: 'Mariem Khelifi', category: 'voirie', age: DAY, ups: 7, reposts: 2, lat: 35.829, lng: 10.6405,
    title: "Nid-de-poule dangereux sur l'avenue Habib Bourguiba", address: 'Avenue Habib Bourguiba, Sousse',
    description: "Un grand trou au milieu de la chaussée, juste après le feu. Plusieurs motos sont déjà tombées. Le problème dure depuis une semaine et s'aggrave avec la pluie.",
    history: [['recu', DAY, 'Transmis à Municipalité de Sousse']],
    comments: [['Sami Trabelsi', "J'ai failli y laisser ma roue hier soir.", 20 * HOUR],
      ['Nour Hamdi', 'Même problème devant la pharmacie, à signaler aussi.', 9 * HOUR]] },
  { author: 'Ahmed Ben Salah', category: 'eclairage', age: 5 * DAY, ups: 3, lat: 35.8584, lng: 10.5965,
    title: 'Lampadaire éteint depuis deux semaines – cité Riadh', address: 'Cité Riadh, Sousse',
    description: 'La rue est complètement noire le soir. Les habitants, surtout les femmes et les personnes âgées, ont peur de sortir après le coucher du soleil.',
    history: [['recu', 5 * DAY, 'Transmis à Municipalité de Sousse'], ['enCours', 2 * DAY, 'Une équipe est programmée cette semaine']] },
  { author: 'Sami Trabelsi', category: 'electricite', age: 3 * HOUR, ups: 14, reposts: 6, lat: 35.833, lng: 10.629,
    title: "Forte odeur de gaz près de l'école primaire", address: "Rue de l'École, Sousse",
    description: "Une odeur de gaz très forte à l'angle de la rue, à 50 mètres de l'école. Les parents attendent devant la sortie. Merci d'intervenir rapidement.",
    history: [['recu', 3 * HOUR, 'Transmis à STEG']] },
  { author: 'Nour Hamdi', category: 'eau', age: 2 * DAY, ups: 9, reposts: 3, lat: 35.821, lng: 10.615,
    title: "Fuite d'eau importante rue de Tunis", address: 'Rue de Tunis, Sousse',
    description: "L'eau coule sur la route depuis deux jours et forme une mare. Beaucoup d'eau est gaspillée et la chaussée commence à s'effondrer.",
    history: [['recu', 2 * DAY, 'Transmis à SONEDE'], ['enCours', 12 * HOUR, 'Équipe SONEDE en route']] },
  { author: 'Ahmed Ben Salah', category: 'proprete', age: 28 * HOUR, ups: 2, lat: 35.818, lng: 10.607,
    title: 'Décharge sauvage derrière le marché central', address: 'Marché central, Sousse',
    description: "Des sacs d'ordures s'accumulent depuis des semaines. Mauvaises odeurs, chats errants et rats.",
    history: [['recu', 28 * HOUR, 'Transmis à Municipalité de Sousse']] },
  { author: 'Bilel Sassi', anonymous: true, category: 'securite', age: 40 * 60_000, ups: 3, lat: 35.8272, lng: 10.637,
    title: 'Bagarre devant un café – rue de la République', address: 'Rue de la République, Sousse',
    description: "Un groupe se bat devant le café, des chaises sont jetées. Les passants s'éloignent. Merci d'envoyer une patrouille.",
    history: [['recu', 39 * 60_000, 'Transmis à Police nationale']] },
  { author: 'Rania Zouari', category: 'objets', age: 6 * HOUR, ups: 1, lat: 35.8205, lng: 10.633,
    title: 'Portefeuille trouvé près de la gare', address: 'Gare de Sousse',
    description: "J'ai trouvé un portefeuille marron avec des papiers au nom d'une personne. Je le garde et je le remettrai à son propriétaire sur présentation d'une pièce d'identité.",
    history: [['recu', 6 * HOUR, 'Transmis à Municipalité de Sousse']] },
  { author: 'Hatem Louati', anonymous: true, category: 'abus', age: 2 * HOUR, lat: 35.846, lng: 10.605,
    title: 'Demande de pot-de-vin à un poste de contrôle', address: 'Route de Kalaa Kebira, Sousse',
    description: "Un agent demande de l'argent aux automobilistes pour éviter une amende. Le fait s'est produit trois fois cette semaine, vers 18 h, au même endroit.",
    history: [['enModeration', 2 * HOUR, 'En attente de vérification']] },
  { author: 'Ahmed Ben Salah', category: 'voirie', age: 6 * DAY, ups: 5, lat: 35.834, lng: 10.602,
    title: 'Trottoir effondré avenue Léopold Sédar Senghor', address: 'Avenue Léopold Sédar Senghor, Sousse',
    description: 'Plusieurs dalles du trottoir étaient cassées, ce qui rendait le passage dangereux pour les piétons et les poussettes.',
    history: [['recu', 6 * DAY, 'Transmis à Municipalité de Sousse'], ['enCours', 3 * DAY, 'Travaux démarrés'], ['resolu', DAY, 'Trottoir réparé']] },
  { author: 'Mariem Khelifi', category: 'sante', age: HOUR, ups: 7, reposts: 2, lat: 35.805, lng: 10.61,
    title: 'Accident de la route au rond-point', address: 'Rond-point Sahloul, Sousse',
    description: 'Une voiture a percuté un lampadaire. Le conducteur est conscient mais blessé à la jambe. La circulation est bloquée.',
    history: [['recu', HOUR, 'Transmis à Protection civile'], ['enCours', HOUR / 2, 'Équipe de secours sur place']] },
];

export function seedDemo(db) {
  const start = Date.now();
  const ago = (ms) => new Date(start - ms).toISOString();

  tx(db, () => {
    const ids = {};
    const addUser = db.prepare(
      `INSERT INTO users (name, email, phone, password_hash, role, organism_key, verified, created_at)
       VALUES (?, ?, ?, ?, ?, ?, 1, ?)`);
    for (const a of DEMO_ACCOUNTS) {
      ids[a.name] = addUser.run(a.name, a.email, a.phone, hashPassword(DEMO_PASSWORD), a.role, a.organism ?? null, ago(30 * DAY)).lastInsertRowid;
    }
    RESIDENTS.forEach((name, i) => {
      ids[name] = addUser.run(name, `habitant${i + 1}@example.tn`, String(50000001 + i),
        hashPassword(randomBytes(24).toString('hex')), 'citoyen', null, ago(30 * DAY)).lastInsertRowid;
    });

    REPORTS.forEach((r, i) => {
      const id = 2401 + i;
      const [status] = r.history.at(-1);
      db.prepare(
        `INSERT INTO reports (id, title, description, category_id, author_id, anonymous, lat, lng, address, status, created_at, resolved_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      ).run(id, r.title, r.description, r.category, ids[r.author], +!!r.anonymous, r.lat, r.lng, r.address, status,
        ago(r.age), status === 'resolu' ? ago(r.history.at(-1)[1]) : null);
      addEvent(db, id, 'envoye', null, ago(r.age));
      for (const [s, age, note] of r.history) addEvent(db, id, s, note, ago(age));

      const voters = RESIDENTS.filter((n) => n !== r.author);
      for (const n of voters.slice(0, r.ups ?? 0)) db.prepare('INSERT INTO votes VALUES (?, ?)').run(id, ids[n]);
      for (const n of voters.slice(0, r.reposts ?? 0)) db.prepare('INSERT INTO reposts VALUES (?, ?)').run(id, ids[n]);
      for (const [author, text, age] of r.comments ?? []) {
        db.prepare('INSERT INTO comments (report_id, user_id, text, created_at) VALUES (?, ?, ?, ?)').run(id, ids[author], text, ago(age));
      }
    });

    const notif = db.prepare(
      'INSERT INTO notifications (user_id, report_id, type, title, body, read, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)');
    notif.run(ids['Ahmed Ben Salah'], 2402, 'enCours', 'FX-2402 : en cours', 'Une équipe est programmée cette semaine.', 1, ago(2 * DAY));
    notif.run(ids['Ahmed Ben Salah'], 2409, 'resolu', 'FX-2409 : résolu', 'Problème résolu. Donnez votre avis sur le service.', 0, ago(DAY));
    notif.run(ids['Sana Trabelsi'], 2405, 'recu', 'Nouveau signalement reçu', 'FX-2405 : Décharge sauvage derrière le marché central', 0, ago(28 * HOUR));
    notif.run(ids['Walid Gharbi'], 2403, 'urgent', 'Signalement URGENT reçu', "FX-2403 : Forte odeur de gaz près de l'école primaire", 0, ago(3 * HOUR));
    notif.run(ids['Karim Jlassi'], 2408, 'moderation', 'Nouveau signalement sensible à vérifier', 'FX-2408 : Demande de pot-de-vin à un poste de contrôle', 0, ago(2 * HOUR));
  });
}
