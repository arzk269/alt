import 'package:pdf/pdf.dart';

import '../../../data/models/cv.dart';

enum StyleTitre { cartouche, classique, recherche, compact, terrain }

class PolicesTemplate {
  const PolicesTemplate({required this.regulier, required this.gras, required this.titre, this.mono});
  final String regulier;
  final String gras;
  final String titre;
  final String? mono;
}

class TemplateCv {
  const TemplateCv({
    required this.id,
    required this.nom,
    required this.pourQui,
    required this.polices,
    required this.corps,
    required this.tailleNom,
    required this.tailleTitreSection,
    required this.marges,
    required this.accent,
    required this.secondaire,
    required this.styleTitre,
    required this.ordre,
    this.enteteCentre = false,
    this.nomEnMajuscules = false,
    this.interligne = 1.6,
    this.espaceSection = 8,
  });

  final String id;
  final String nom;
  final String pourQui;
  final PolicesTemplate polices;
  final double corps;
  final double tailleNom;
  final double tailleTitreSection;
  final ({double haut, double bas, double cotes}) marges;
  final PdfColor accent;
  final PdfColor secondaire;
  final StyleTitre styleTitre;
  final List<TypeSection> ordre;
  final bool enteteCentre;
  final bool nomEnMajuscules;
  final double interligne;
  final double espaceSection;

  /// Variante resserrée pour faire tenir le CV sur une page : on réduit d'abord
  /// les espacements, puis la taille du texte, sans jamais descendre sous 9 pt.
  TemplateCv resserre(int niveau) {
    if (niveau <= 0) return this;
    final espaces = niveau >= 1 ? 0.75 : 1.0;
    final reduction = switch (niveau) { 1 => 0.0, 2 => 0.3, 3 => 0.6, _ => 0.9 };
    final nouveauCorps = (corps - reduction) < 9.0 ? (corps < 9.0 ? corps : 9.0) : corps - reduction;
    final ratio = nouveauCorps / corps;
    return TemplateCv(
      id: id,
      nom: nom,
      pourQui: pourQui,
      polices: polices,
      corps: nouveauCorps,
      tailleNom: tailleNom * ratio,
      tailleTitreSection: tailleTitreSection * ratio,
      marges: (haut: marges.haut - 2, bas: marges.bas - 2, cotes: marges.cotes),
      accent: accent,
      secondaire: secondaire,
      styleTitre: styleTitre,
      ordre: ordre,
      enteteCentre: enteteCentre,
      nomEnMajuscules: nomEnMajuscules,
      interligne: interligne * espaces,
      espaceSection: espaceSection * espaces,
    );
  }
}

const _plex = PolicesTemplate(regulier: 'IBMPlexSans-Regular', gras: 'IBMPlexSans-SemiBold', titre: 'IBMPlexSans-SemiBold', mono: 'IBMPlexMono-Medium');
const _carlito = PolicesTemplate(regulier: 'Carlito-Regular', gras: 'Carlito-Bold', titre: 'Carlito-Bold');
const _serif = PolicesTemplate(regulier: 'SourceSerif4-Regular', gras: 'SourceSerif4-SemiBold', titre: 'SourceSerif4-Bold');
const _sans3 = PolicesTemplate(regulier: 'SourceSans3-Regular', gras: 'SourceSans3-Bold', titre: 'SourceSans3-Bold');
const _fira = PolicesTemplate(regulier: 'FiraSans-Regular', gras: 'FiraSans-SemiBold', titre: 'FiraSans-SemiBold');

const _ordreStandard = [
  TypeSection.profil,
  TypeSection.formation,
  TypeSection.experience,
  TypeSection.projets,
  TypeSection.competences,
  TypeSection.langues,
  TypeSection.certifications,
  TypeSection.engagements,
  TypeSection.distinctions,
  TypeSection.interets,
];

final templatesCv = <TemplateCv>[
  TemplateCv(
    id: 'cartouche',
    nom: 'Cartouche',
    pourQui: 'Bureau d\'études, calcul, conception',
    polices: _plex,
    corps: 9.6,
    tailleNom: 19,
    tailleTitreSection: 8.6,
    marges: (haut: 11, bas: 10, cotes: 15),
    accent: PdfColor.fromInt(0xFFB3261E),
    secondaire: PdfColor.fromInt(0xFF4B5160),
    styleTitre: StyleTitre.cartouche,
    ordre: _ordreStandard,
    interligne: 1.1,
    espaceSection: 6,
  ),
  TemplateCv(
    id: 'classique',
    nom: 'Classique',
    pourQui: 'Grands groupes, candidatures en nombre',
    polices: _carlito,
    corps: 10.6,
    tailleNom: 21,
    tailleTitreSection: 10.8,
    marges: (haut: 11, bas: 10, cotes: 15),
    accent: PdfColor.fromInt(0xFF1F3A5F),
    secondaire: PdfColor.fromInt(0xFF333333),
    styleTitre: StyleTitre.classique,
    ordre: const [
      TypeSection.profil,
      TypeSection.formation,
      TypeSection.experience,
      TypeSection.competences,
      TypeSection.projets,
      TypeSection.langues,
      TypeSection.certifications,
      TypeSection.engagements,
      TypeSection.distinctions,
      TypeSection.interets,
    ],
    enteteCentre: true,
    nomEnMajuscules: true,
    interligne: 0.6,
    espaceSection: 6,
  ),
  TemplateCv(
    id: 'recherche',
    nom: 'Recherche',
    pourQui: 'R&D, laboratoires, thèse CIFRE',
    polices: _serif,
    corps: 9.9,
    tailleNom: 22,
    tailleTitreSection: 10.8,
    marges: (haut: 11, bas: 10, cotes: 15),
    accent: PdfColor.fromInt(0xFF2E4A43),
    secondaire: PdfColor.fromInt(0xFF3B3B3B),
    styleTitre: StyleTitre.recherche,
    ordre: const [
      TypeSection.profil,
      TypeSection.formation,
      TypeSection.projets,
      TypeSection.distinctions,
      TypeSection.experience,
      TypeSection.competences,
      TypeSection.langues,
      TypeSection.certifications,
      TypeSection.engagements,
      TypeSection.interets,
    ],
    interligne: 1.0,
    espaceSection: 6,
  ),
  TemplateCv(
    id: 'compact',
    nom: 'Compact',
    pourQui: 'Profils riches à faire tenir sur une page',
    polices: _sans3,
    corps: 10.2,
    tailleNom: 19,
    tailleTitreSection: 9.6,
    marges: (haut: 12, bas: 12, cotes: 14),
    accent: PdfColor.fromInt(0xFF111827),
    secondaire: PdfColor.fromInt(0xFF374151),
    styleTitre: StyleTitre.compact,
    ordre: _ordreStandard,
    interligne: 0.7,
    espaceSection: 5,
  ),
  TemplateCv(
    id: 'terrain',
    nom: 'Terrain',
    pourQui: 'Production, méthodes, maintenance, qualité',
    polices: _fira,
    corps: 9.6,
    tailleNom: 20,
    tailleTitreSection: 9.2,
    marges: (haut: 11, bas: 10, cotes: 15),
    accent: PdfColor.fromInt(0xFF1E4D7A),
    secondaire: PdfColor.fromInt(0xFF333333),
    styleTitre: StyleTitre.terrain,
    ordre: const [
      TypeSection.profil,
      TypeSection.competences,
      TypeSection.certifications,
      TypeSection.experience,
      TypeSection.formation,
      TypeSection.projets,
      TypeSection.langues,
      TypeSection.engagements,
      TypeSection.distinctions,
      TypeSection.interets,
    ],
    interligne: 1.2,
    espaceSection: 6,
  ),
];

TemplateCv templateParId(String id) => templatesCv.firstWhere((t) => t.id == id, orElse: () => templatesCv.first);
