import 'package:flutter/material.dart';

import '../../ui/modal.dart';
import '../../ui/tokens.dart';

const _sections = <(String, String)>[
  (
    'Qui traite tes données',
    'Jalon est un service édité à titre personnel par son fondateur. Pour toute question ou demande concernant tes données, écris à l\'adresse indiquée dans les réglages de l\'application.',
  ),
  (
    'Quelles données',
    'Ce que tu saisis dans ton profil (identité, coordonnées, formations, expériences, projets, compétences, langues), les offres que tu analyses, les documents générés et le suivi de tes candidatures. Jalon ne demande ni date de naissance, ni nationalité, ni situation familiale.',
  ),
  (
    'Pourquoi',
    'Uniquement pour te fournir le service : analyser des offres, générer tes CV et lettres, suivre tes candidatures. Tes données ne sont ni vendues, ni utilisées pour de la publicité.',
  ),
  (
    'Intelligence artificielle',
    'Pour analyser une offre ou rédiger un document, ton profil et le texte de l\'offre sont envoyés à l\'API d\'Anthropic (modèles Claude). Selon les conditions de l\'API, ces données ne servent pas à entraîner les modèles.',
  ),
  (
    'Où et combien de temps',
    'Les données sont hébergées par Google Firebase, dans l\'Union européenne. Elles sont conservées tant que ton compte existe, puis supprimées.',
  ),
  (
    'Tes droits',
    'Tu peux consulter, modifier et exporter tes données, et supprimer ton compte avec toutes ses données depuis la page Réglages, à tout moment.',
  ),
];

Future<void> afficherConfidentialite(BuildContext context) => showJModal(
      context: context,
      titre: 'Politique de confidentialité',
      sousTitre: 'Version du 29 novembre 2026',
      largeur: 620,
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (titre, texte) in _sections) ...[
            Text(titre, style: JText.h3),
            const SizedBox(height: 4),
            Text(texte, style: JText.body),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
