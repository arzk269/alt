import '../../data/models/parcours.dart';
import '../../data/models/profil.dart';
import '../documents/cv_builder.dart';

enum SectionProfil { identite, recherche, formations, experiences, projets, competences, langues, certifications, engagements, distinctions, interets }

extension SectionProfilInfo on SectionProfil {
  String get titre => switch (this) {
        SectionProfil.identite => 'Identité et contact',
        SectionProfil.recherche => 'Ce que tu cherches',
        SectionProfil.formations => 'Formations',
        SectionProfil.experiences => 'Expériences',
        SectionProfil.projets => 'Projets',
        SectionProfil.competences => 'Compétences',
        SectionProfil.langues => 'Langues',
        SectionProfil.certifications => 'Certifications et permis',
        SectionProfil.engagements => 'Engagements associatifs',
        SectionProfil.distinctions => 'Distinctions et communications',
        SectionProfil.interets => 'Centres d\'intérêt',
      };

  String get ancre => name;
}

enum EtatSection { vide, partiel, complet, facultatif }

class Conseil {
  const Conseil(this.section, this.message, {this.prioritaire = false});
  final SectionProfil section;
  final String message;
  final bool prioritaire;
}

class Completude {
  const Completude({required this.score, required this.etats, required this.conseils});
  final int score;
  final Map<SectionProfil, EtatSection> etats;
  final List<Conseil> conseils;
}

final _verbe = RegExp(r'^(?:[A-ZÉÈÀÂÎÔÛ][a-zéèàâêîôûç]+(?:é|i|u|is|it|ert|ait))\b');

Completude calculerCompletude(DonneesProfil d) {
  final p = d.profil;
  final etats = <SectionProfil, EtatSection>{};
  final conseils = <Conseil>[];
  var score = 0.0;

  final contactOk = p.telephone.isNotEmpty && p.ville.isNotEmpty && (p.emailCv.isNotEmpty || p.emailCompte.isNotEmpty);
  final identiteOk = contactOk && p.titre.isNotEmpty;
  etats[SectionProfil.identite] = identiteOk ? EtatSection.complet : (p.prenom.isNotEmpty ? EtatSection.partiel : EtatSection.vide);
  if (contactOk) score += 8;
  if (p.titre.isNotEmpty) score += 4;
  if (p.accroche.isNotEmpty) score += 3;
  if (p.titre.isEmpty) conseils.add(const Conseil(SectionProfil.identite, 'Ajoute un titre de profil, par exemple « Élève ingénieur en mécanique ». Il s\'affiche sous ton nom.', prioritaire: true));
  if (!contactOk) conseils.add(const Conseil(SectionProfil.identite, 'Complète ton téléphone et ta ville : un recruteur doit pouvoir te joindre.', prioritaire: true));
  if (p.linkedin.isEmpty) conseils.add(const Conseil(SectionProfil.identite, 'Ajoute ton lien LinkedIn : la plupart des recruteurs le consultent avant d\'appeler.'));

  final recherche = p.recherchesActives;
  etats[SectionProfil.recherche] = recherche.isEmpty ? EtatSection.vide : (recherche.every((r) => r.dateDebut != null && r.dureeMois != null) ? EtatSection.complet : EtatSection.partiel);
  if (recherche.isNotEmpty) score += recherche.first.dateDebut != null && recherche.first.dureeMois != null ? 10 : 5;
  if (recherche.isEmpty) {
    conseils.add(const Conseil(SectionProfil.recherche, 'Indique ce que tu cherches (alternance ou stage, durée, date de début) : c\'est la première ligne lue par un recruteur.', prioritaire: true));
  } else if (recherche.first.dateDebut == null || recherche.first.dureeMois == null) {
    conseils.add(const Conseil(SectionProfil.recherche, 'Précise la durée et la date de début de ta recherche.', prioritaire: true));
  }

  etats[SectionProfil.formations] = d.formations.isEmpty ? EtatSection.vide : (d.formations.any((f) => f.modules.isNotEmpty) ? EtatSection.complet : EtatSection.partiel);
  if (d.formations.isNotEmpty) score += 10;
  if (d.formations.any((f) => f.modules.isNotEmpty)) score += 4;
  if (d.formations.isEmpty) {
    conseils.add(const Conseil(SectionProfil.formations, 'Ajoute ta formation en cours.', prioritaire: true));
  } else if (!d.formations.any((f) => f.modules.isNotEmpty)) {
    conseils.add(Conseil(SectionProfil.formations, 'Liste 3 à 5 modules clés de ta formation « ${d.formations.first.intitule} » : ils servent de mots-clés pour les logiciels de tri.'));
  }

  final parcours = d.experiences.length + d.projets.length;
  final sansRealisation = d.experiences.where((e) => e.realisations.isEmpty).toList();
  final peuDeMissions = d.experiences.where((e) => e.missions.length < 2).toList();
  etats[SectionProfil.experiences] = d.experiences.isEmpty ? EtatSection.vide : (sansRealisation.isEmpty && peuDeMissions.isEmpty ? EtatSection.complet : EtatSection.partiel);
  etats[SectionProfil.projets] = d.projets.isEmpty ? EtatSection.vide : (d.projets.every((p) => p.resultats.isNotEmpty) ? EtatSection.complet : EtatSection.partiel);
  if (parcours > 0) score += 14;
  if (d.experiences.isNotEmpty && sansRealisation.isEmpty) score += 8;
  if (parcours == 0) conseils.add(const Conseil(SectionProfil.experiences, 'Ajoute au moins une expérience ou un projet : stage, job étudiant, projet de cours, tout compte.', prioritaire: true));
  for (final e in sansRealisation.take(2)) {
    conseils.add(Conseil(SectionProfil.experiences, 'Ajoute un résultat à ton expérience « ${e.poste} », chiffré si possible (temps gagné, pièces produites, écart réduit).'));
  }
  for (final e in peuDeMissions.take(1)) {
    conseils.add(Conseil(SectionProfil.experiences, 'Détaille au moins deux missions pour « ${e.poste} ».'));
  }
  final sansVerbe = d.experiences.expand((e) => e.missions).where((m) => !_verbe.hasMatch(m.trim())).length;
  if (sansVerbe > 1) conseils.add(const Conseil(SectionProfil.experiences, 'Commence tes missions par un verbe d\'action au passé composé : « Modélisé », « Rédigé », « Automatisé ».'));
  for (final pr in d.projets.where((p) => p.resultats.isEmpty).take(1)) {
    conseils.add(Conseil(SectionProfil.projets, 'Ajoute le résultat de ton projet « ${pr.titre} ».'));
  }

  final logiciels = p.competences.where((c) => c.categorie == CategorieCompetence.logiciel).toList();
  final sansNiveau = logiciels.where((c) => c.niveau == null).length;
  etats[SectionProfil.competences] = p.competences.isEmpty ? EtatSection.vide : (logiciels.length >= 3 && sansNiveau == 0 ? EtatSection.complet : EtatSection.partiel);
  if (logiciels.length >= 3) score += 10;
  if (p.competences.isNotEmpty && sansNiveau == 0) score += 3;
  if (logiciels.length < 3) conseils.add(const Conseil(SectionProfil.competences, 'Ajoute les logiciels que tu sais utiliser (au moins 3) : les logiciels de tri les cherchent mot pour mot.', prioritaire: true));
  if (sansNiveau > 0) conseils.add(Conseil(SectionProfil.competences, 'Indique ton niveau sur ${sansNiveau == 1 ? 'un logiciel' : '$sansNiveau logiciels'}.'));

  etats[SectionProfil.langues] = p.langues.isEmpty ? EtatSection.vide : EtatSection.complet;
  if (p.langues.isNotEmpty) score += 5;
  if (!p.langues.any((l) => l.nom.toLowerCase().startsWith('angl'))) conseils.add(const Conseil(SectionProfil.langues, 'Indique ton niveau d\'anglais : presque toutes les offres d\'ingénieur le demandent.'));

  etats[SectionProfil.certifications] = p.certifications.isEmpty && p.permis.isEmpty ? EtatSection.facultatif : EtatSection.complet;
  if (p.permis.isNotEmpty || p.certifications.isNotEmpty) score += 3;
  etats[SectionProfil.engagements] = d.engagements.isEmpty ? EtatSection.facultatif : EtatSection.complet;
  if (d.engagements.isNotEmpty) score += 4;
  etats[SectionProfil.distinctions] = p.distinctions.isEmpty ? EtatSection.facultatif : EtatSection.complet;
  if (p.distinctions.isNotEmpty) score += 2;
  etats[SectionProfil.interets] = p.interets.isEmpty ? EtatSection.facultatif : EtatSection.complet;
  if (p.interets.isNotEmpty) score += 2;
  if (p.interets.isNotEmpty && p.interets.every((i) => i.detail.isEmpty)) {
    conseils.add(const Conseil(SectionProfil.interets, 'Ajoute un détail concret à un centre d\'intérêt (« semi-marathon en 1 h 50 ») : c\'est souvent une question d\'entretien.'));
  }

  conseils.sort((a, b) => (b.prioritaire ? 1 : 0) - (a.prioritaire ? 1 : 0));
  return Completude(score: score.round().clamp(0, 100), etats: etats, conseils: conseils);
}

bool experienceFaible(Experience e) => e.realisations.isEmpty || e.missions.length < 2;
