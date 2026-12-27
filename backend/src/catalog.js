export const organisms = [
  { key: 'municipalite', name: 'Municipalité de Sousse' },
  { key: 'sonede', name: 'SONEDE' },
  { key: 'steg', name: 'STEG' },
  { key: 'police', name: 'Police nationale', phone: '197' },
  { key: 'protection', name: 'Protection civile', phone: '198' },
  { key: 'controle', name: 'Inspection générale du ministère' },
];

export const categories = [
  { id: 'voirie', name: 'Voirie', organism: 'municipalite', threshold: 40 },
  { id: 'eclairage', name: 'Éclairage public', organism: 'municipalite', threshold: 40 },
  { id: 'eau', name: 'Eau', organism: 'sonede', threshold: 30 },
  { id: 'electricite', name: 'Électricité et gaz', organism: 'steg', threshold: 40, urgent: true },
  { id: 'proprete', name: 'Propreté', organism: 'municipalite', threshold: 45 },
  { id: 'securite', name: 'Sécurité', organism: 'police', threshold: 40, urgent: true, anonymity: true },
  { id: 'abus', name: "Abus d'autorité", organism: 'controle', threshold: 50, sensitive: true, anonymity: true },
  { id: 'sante', name: 'Accident et santé', organism: 'protection', threshold: 40, urgent: true },
  { id: 'objets', name: 'Objets perdus', organism: 'municipalite', threshold: 60 },
];
