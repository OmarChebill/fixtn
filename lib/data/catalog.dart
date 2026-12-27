import 'package:flutter/material.dart';

import '../models/models.dart';

const Map<String, Organism> organisms = {
  'municipalite': Organism('municipalite', 'Municipalité de Sousse', null),
  'sonede': Organism('sonede', 'SONEDE', null),
  'steg': Organism('steg', 'STEG', null),
  'police': Organism('police', 'Police nationale', '197'),
  'protection': Organism('protection', 'Protection civile', '198'),
  'controle': Organism('controle', 'Inspection générale du ministère', null),
};

Organism organismOf(Category c) => organisms[c.organismKey]!;

const List<Category> categories = [
  Category(
    id: 'voirie',
    name: 'Voirie',
    icon: Icons.add_road,
    color: Color(0xFFEA580C),
    organismKey: 'municipalite',
    hint: 'Route cassée, nid-de-poule, trottoir abîmé',
    urgencyThreshold: 40,
  ),
  Category(
    id: 'eclairage',
    name: 'Éclairage public',
    icon: Icons.lightbulb_outline,
    color: Color(0xFFCA8A04),
    organismKey: 'municipalite',
    hint: 'Lampadaire en panne ou clignotant',
    urgencyThreshold: 40,
  ),
  Category(
    id: 'eau',
    name: 'Eau',
    icon: Icons.water_drop_outlined,
    color: Color(0xFF0284C7),
    organismKey: 'sonede',
    hint: 'Fuite, coupure, eau trouble',
    urgencyThreshold: 30,
  ),
  Category(
    id: 'electricite',
    name: 'Électricité et gaz',
    icon: Icons.bolt,
    color: Color(0xFFD97706),
    organismKey: 'steg',
    hint: 'Câble dangereux, odeur de gaz, coupure',
    urgentByDefault: true,
    urgencyThreshold: 40,
  ),
  Category(
    id: 'proprete',
    name: 'Propreté',
    icon: Icons.delete_outline,
    color: Color(0xFF16A34A),
    organismKey: 'municipalite',
    hint: 'Déchets, décharge sauvage',
    urgencyThreshold: 45,
  ),
  Category(
    id: 'securite',
    name: 'Sécurité',
    icon: Icons.shield_outlined,
    color: Color(0xFFDC2626),
    organismKey: 'police',
    hint: 'Bagarre, vol, danger dans la rue',
    anonymityAllowed: true,
    urgentByDefault: true,
    urgencyThreshold: 40,
  ),
  Category(
    id: 'abus',
    name: "Abus d'autorité",
    icon: Icons.gavel,
    color: Color(0xFF7C3AED),
    organismKey: 'controle',
    hint: "Corruption, pot-de-vin, abus d'un agent",
    sensitive: true,
    anonymityAllowed: true,
    urgencyThreshold: 50,
  ),
  Category(
    id: 'sante',
    name: 'Accident et santé',
    icon: Icons.local_hospital_outlined,
    color: Color(0xFFE11D48),
    organismKey: 'protection',
    hint: 'Accident, malaise, blessé',
    urgentByDefault: true,
    urgencyThreshold: 40,
  ),
  Category(
    id: 'objets',
    name: 'Objets perdus',
    icon: Icons.search,
    color: Color(0xFF0D9488),
    organismKey: 'municipalite',
    hint: 'Objet oublié ou trouvé dans un lieu public',
    urgencyThreshold: 60,
  ),
];

Category catById(String id) => categories.firstWhere((c) => c.id == id);

const List<Map<String, String>> emergencyNumbers = [
  {'name': 'Police secours', 'number': '197', 'desc': 'Agression, bagarre, vol, danger'},
  {'name': 'Garde nationale', 'number': '193', 'desc': 'Zones rurales, routes, frontières'},
  {'name': 'Protection civile', 'number': '198', 'desc': 'Incendie, accident, secours'},
  {'name': 'SAMU', 'number': '190', 'desc': 'Urgence médicale'},
];
