import '../json.dart';

class Formation {
  const Formation({
    required this.id,
    required this.diplome,
    this.specialite = '',
    this.etablissement = '',
    this.ville = '',
    this.dateDebut,
    this.dateFin,
    this.enCours = false,
    this.anneeActuelle = '',
    this.mention = '',
    this.modules = const [],
  });

  final String id;
  final String diplome;
  final String specialite;
  final String etablissement;
  final String ville;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final bool enCours;
  final String anneeActuelle;
  final String mention;
  final List<String> modules;

  String get intitule => specialite.isEmpty ? diplome : '$diplome, $specialite';

  factory Formation.fromJson(String id, Json m) => Formation(
        id: id,
        diplome: str(m, 'diplome'),
        specialite: str(m, 'specialite'),
        etablissement: str(m, 'etablissement'),
        ville: str(m, 'ville'),
        dateDebut: dateOf(m, 'dateDebut'),
        dateFin: dateOf(m, 'dateFin'),
        enCours: boolOf(m, 'enCours'),
        anneeActuelle: str(m, 'anneeActuelle'),
        mention: str(m, 'mention'),
        modules: strList(m, 'modules'),
      );

  Json toJson() => {
        'diplome': diplome,
        'specialite': specialite,
        'etablissement': etablissement,
        'ville': ville,
        'dateDebut': ts(dateDebut),
        'dateFin': ts(dateFin),
        'enCours': enCours,
        'anneeActuelle': anneeActuelle,
        'mention': mention,
        'modules': modules,
      };
}

enum TypeExperience { alternance, stage, cdd, cdi, jobEtudiant, autre }

extension TypeExperienceLabel on TypeExperience {
  String get label => switch (this) {
        TypeExperience.alternance => 'Alternance',
        TypeExperience.stage => 'Stage',
        TypeExperience.cdd => 'CDD',
        TypeExperience.cdi => 'CDI',
        TypeExperience.jobEtudiant => 'Job étudiant',
        TypeExperience.autre => 'Autre',
      };
}

class Experience {
  const Experience({
    required this.id,
    required this.poste,
    this.entreprise = '',
    this.ville = '',
    this.type = TypeExperience.stage,
    this.dateDebut,
    this.dateFin,
    this.enCours = false,
    this.equipe = '',
    this.missions = const [],
    this.realisations = const [],
    this.outils = const [],
  });

  final String id;
  final String poste;
  final String entreprise;
  final String ville;
  final TypeExperience type;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final bool enCours;
  final String equipe;
  final List<String> missions;
  final List<String> realisations;
  final List<String> outils;

  factory Experience.fromJson(String id, Json m) {
    final missions = strList(m, 'missions');
    final contexteAncien = str(m, 'contexte');
    final realisations = strList(m, 'realisations');
    final ancienResultat = str(m, 'resultatChiffre');
    return Experience(
      id: id,
      poste: str(m, 'poste', str(m, 'titre')),
      entreprise: str(m, 'entreprise'),
      ville: str(m, 'ville'),
      type: enumOf(TypeExperience.values, m['type'], TypeExperience.stage),
      dateDebut: dateOf(m, 'dateDebut'),
      dateFin: dateOf(m, 'dateFin'),
      enCours: boolOf(m, 'enCours'),
      equipe: str(m, 'equipe', str(m, 'domaine')),
      missions: missions.isEmpty && contexteAncien.isNotEmpty ? [contexteAncien] : missions,
      realisations: realisations.isEmpty && ancienResultat.isNotEmpty ? [ancienResultat] : realisations,
      outils: strList(m, 'outils').isNotEmpty ? strList(m, 'outils') : strList(m, 'outilsUtilises'),
    );
  }

  Json toJson() => {
        'poste': poste,
        'entreprise': entreprise,
        'ville': ville,
        'type': type.name,
        'dateDebut': ts(dateDebut),
        'dateFin': ts(dateFin),
        'enCours': enCours,
        'equipe': equipe,
        'missions': missions,
        'realisations': realisations,
        'outils': outils,
      };
}

enum CadreProjet { academique, personnel, associatif, competition }

extension CadreProjetLabel on CadreProjet {
  String get label => switch (this) {
        CadreProjet.academique => 'Projet académique',
        CadreProjet.personnel => 'Projet personnel',
        CadreProjet.associatif => 'Projet associatif',
        CadreProjet.competition => 'Compétition',
      };
}

class Projet {
  const Projet({
    required this.id,
    required this.titre,
    this.cadre = CadreProjet.academique,
    this.role = '',
    this.tailleEquipe,
    this.dateDebut,
    this.dateFin,
    this.description = '',
    this.resultats = const [],
    this.outils = const [],
    this.lien = '',
  });

  final String id;
  final String titre;
  final CadreProjet cadre;
  final String role;
  final int? tailleEquipe;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final String description;
  final List<String> resultats;
  final List<String> outils;
  final String lien;

  factory Projet.fromJson(String id, Json m) {
    final resultats = strList(m, 'resultats');
    final ancien = str(m, 'resultat');
    return Projet(
      id: id,
      titre: str(m, 'titre'),
      cadre: enumOf(CadreProjet.values, m['cadre'], CadreProjet.academique),
      role: str(m, 'role'),
      tailleEquipe: intOrNull(m, 'tailleEquipe'),
      dateDebut: dateOf(m, 'dateDebut'),
      dateFin: dateOf(m, 'dateFin'),
      description: str(m, 'description', str(m, 'contexte')),
      resultats: resultats.isEmpty && ancien.isNotEmpty ? [ancien] : resultats,
      outils: strList(m, 'outils'),
      lien: str(m, 'lien'),
    );
  }

  Json toJson() => {
        'titre': titre,
        'cadre': cadre.name,
        'role': role,
        'tailleEquipe': tailleEquipe,
        'dateDebut': ts(dateDebut),
        'dateFin': ts(dateFin),
        'description': description,
        'resultats': resultats,
        'outils': outils,
        'lien': lien,
      };

  String get cadreLibelle {
    final parts = [cadre.label];
    if (tailleEquipe != null && tailleEquipe! > 1) parts.add('équipe de $tailleEquipe');
    if (role.isNotEmpty) parts.add(role);
    return parts.join(', ');
  }
}

class Engagement {
  const Engagement({required this.id, required this.structure, this.role = '', this.dateDebut, this.dateFin, this.enCours = false, this.description = ''});

  final String id;
  final String structure;
  final String role;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final bool enCours;
  final String description;

  factory Engagement.fromJson(String id, Json m) => Engagement(
        id: id,
        structure: str(m, 'structure'),
        role: str(m, 'role'),
        dateDebut: dateOf(m, 'dateDebut'),
        dateFin: dateOf(m, 'dateFin'),
        enCours: boolOf(m, 'enCours'),
        description: str(m, 'description'),
      );

  Json toJson() => {
        'structure': structure,
        'role': role,
        'dateDebut': ts(dateDebut),
        'dateFin': ts(dateFin),
        'enCours': enCours,
        'description': description,
      };
}
