import '../json.dart';
import 'cfa.dart';
import 'cv.dart';

enum TypeContrat { alternance, stage }

extension TypeContratLabel on TypeContrat {
  String get label => this == TypeContrat.alternance ? 'Alternance' : 'Stage';
}

enum NatureStage { decouverte, assistantIngenieur, finEtudes }

extension NatureStageLabel on NatureStage {
  String get label => switch (this) {
        NatureStage.decouverte => 'Stage de découverte ou ouvrier',
        NatureStage.assistantIngenieur => 'Stage assistant ingénieur',
        NatureStage.finEtudes => 'Stage de fin d\'études',
      };
}

class Recherche {
  const Recherche({
    required this.id,
    required this.type,
    this.active = true,
    this.intitule = '',
    this.dateDebut,
    this.dateFin,
    this.dureeMois,
    this.rythme = '',
    this.natureStage,
    this.niveau = '',
    this.obligatoire = false,
    this.zones = const [],
    this.teletravail = false,
  });

  final String id;
  final TypeContrat type;
  final bool active;
  final String intitule;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final int? dureeMois;
  final String rythme;
  final NatureStage? natureStage;
  final String niveau;
  final bool obligatoire;
  final List<String> zones;
  final bool teletravail;

  factory Recherche.fromJson(Json m) => Recherche(
        id: str(m, 'id', newId()),
        type: enumOf(TypeContrat.values, m['type'], TypeContrat.alternance),
        active: boolOf(m, 'active', true),
        intitule: str(m, 'intitule'),
        dateDebut: dateOf(m, 'dateDebut'),
        dateFin: dateOf(m, 'dateFin'),
        dureeMois: intOrNull(m, 'dureeMois'),
        rythme: str(m, 'rythme'),
        natureStage: m['natureStage'] == null ? null : enumOf(NatureStage.values, m['natureStage'], NatureStage.assistantIngenieur),
        niveau: str(m, 'niveau'),
        obligatoire: boolOf(m, 'obligatoire'),
        zones: strList(m, 'zones'),
        teletravail: boolOf(m, 'teletravail'),
      );

  Json toJson() => {
        'id': id,
        'type': type.name,
        'active': active,
        'intitule': intitule,
        'dateDebut': ts(dateDebut),
        'dateFin': ts(dateFin),
        'dureeMois': dureeMois,
        'rythme': rythme,
        'natureStage': natureStage?.name,
        'niveau': niveau,
        'obligatoire': obligatoire,
        'zones': zones,
        'teletravail': teletravail,
      };

  Recherche copyWith({
    TypeContrat? type,
    bool? active,
    String? intitule,
    DateTime? Function()? dateDebut,
    DateTime? Function()? dateFin,
    int? Function()? dureeMois,
    String? rythme,
    NatureStage? Function()? natureStage,
    String? niveau,
    bool? obligatoire,
    List<String>? zones,
    bool? teletravail,
  }) =>
      Recherche(
        id: id,
        type: type ?? this.type,
        active: active ?? this.active,
        intitule: intitule ?? this.intitule,
        dateDebut: dateDebut != null ? dateDebut() : this.dateDebut,
        dateFin: dateFin != null ? dateFin() : this.dateFin,
        dureeMois: dureeMois != null ? dureeMois() : this.dureeMois,
        rythme: rythme ?? this.rythme,
        natureStage: natureStage != null ? natureStage() : this.natureStage,
        niveau: niveau ?? this.niveau,
        obligatoire: obligatoire ?? this.obligatoire,
        zones: zones ?? this.zones,
        teletravail: teletravail ?? this.teletravail,
      );
}

enum CategorieCompetence { logiciel, savoirFaire }

enum NiveauCompetence { notions, intermediaire, avance, expert }

extension NiveauCompetenceLabel on NiveauCompetence {
  String get label => switch (this) {
        NiveauCompetence.notions => 'notions',
        NiveauCompetence.intermediaire => 'intermédiaire',
        NiveauCompetence.avance => 'avancé',
        NiveauCompetence.expert => 'expert',
      };
}

class Competence {
  const Competence({required this.id, required this.nom, required this.categorie, this.domaine = '', this.niveau});

  final String id;
  final String nom;
  final CategorieCompetence categorie;
  final String domaine;
  final NiveauCompetence? niveau;

  factory Competence.fromJson(Json m) => Competence(
        id: str(m, 'id', newId()),
        nom: str(m, 'nom'),
        categorie: enumOf(CategorieCompetence.values, m['categorie'], CategorieCompetence.logiciel),
        domaine: str(m, 'domaine'),
        niveau: m['niveau'] == null ? null : enumOf(NiveauCompetence.values, m['niveau'], NiveauCompetence.intermediaire),
      );

  Json toJson() => {'id': id, 'nom': nom, 'categorie': categorie.name, 'domaine': domaine, 'niveau': niveau?.name};
}

enum NiveauLangue { a1, a2, b1, b2, c1, c2, natif }

extension NiveauLangueLabel on NiveauLangue {
  String get label => switch (this) {
        NiveauLangue.a1 => 'débutant, A1',
        NiveauLangue.a2 => 'élémentaire, A2',
        NiveauLangue.b1 => 'intermédiaire, B1',
        NiveauLangue.b2 => 'intermédiaire avancé, B2',
        NiveauLangue.c1 => 'courant, C1',
        NiveauLangue.c2 => 'bilingue, C2',
        NiveauLangue.natif => 'langue maternelle',
      };
  String get court => this == NiveauLangue.natif ? 'Natif' : name.toUpperCase();
}

class Langue {
  const Langue({required this.id, required this.nom, required this.niveau, this.test = '', this.annee});

  final String id;
  final String nom;
  final NiveauLangue niveau;
  final String test;
  final int? annee;

  factory Langue.fromJson(Json m) => Langue(
        id: str(m, 'id', newId()),
        nom: str(m, 'nom'),
        niveau: enumOf(NiveauLangue.values, m['niveau'], NiveauLangue.b2),
        test: str(m, 'test'),
        annee: intOrNull(m, 'annee'),
      );

  Json toJson() => {'id': id, 'nom': nom, 'niveau': niveau.name, 'test': test, 'annee': annee};

  String get libelleCv {
    final details = [if (test.isNotEmpty) test, if (annee != null) '$annee'].join(', ');
    return details.isEmpty ? niveau.label : '${niveau.label} ($details)';
  }
}

class Certification {
  const Certification({required this.id, required this.nom, this.organisme = '', this.annee, this.expiration});

  final String id;
  final String nom;
  final String organisme;
  final int? annee;
  final DateTime? expiration;

  factory Certification.fromJson(Json m) => Certification(
        id: str(m, 'id', newId()),
        nom: str(m, 'nom'),
        organisme: str(m, 'organisme'),
        annee: intOrNull(m, 'annee'),
        expiration: dateOf(m, 'expiration'),
      );

  Json toJson() => {'id': id, 'nom': nom, 'organisme': organisme, 'annee': annee, 'expiration': ts(expiration)};

  String get libelleCv => annee != null ? '$nom ($annee)' : nom;
}

class Interet {
  const Interet({required this.id, required this.nom, this.detail = ''});
  final String id;
  final String nom;
  final String detail;

  factory Interet.fromJson(Json m) => Interet(id: str(m, 'id', newId()), nom: str(m, 'nom'), detail: str(m, 'detail'));
  Json toJson() => {'id': id, 'nom': nom, 'detail': detail};
  String get libelleCv => detail.isEmpty ? nom : '$nom ($detail)';
}

enum TypeDistinction { prix, concours, publication, poster, presentation }

extension TypeDistinctionLabel on TypeDistinction {
  String get label => switch (this) {
        TypeDistinction.prix => 'Prix',
        TypeDistinction.concours => 'Concours',
        TypeDistinction.publication => 'Publication',
        TypeDistinction.poster => 'Poster',
        TypeDistinction.presentation => 'Présentation',
      };
}

class Distinction {
  const Distinction({required this.id, required this.type, required this.titre, this.contexte = '', this.date});
  final String id;
  final TypeDistinction type;
  final String titre;
  final String contexte;
  final DateTime? date;

  factory Distinction.fromJson(Json m) => Distinction(
        id: str(m, 'id', newId()),
        type: enumOf(TypeDistinction.values, m['type'], TypeDistinction.prix),
        titre: str(m, 'titre'),
        contexte: str(m, 'contexte'),
        date: dateOf(m, 'date'),
      );
  Json toJson() => {'id': id, 'type': type.name, 'titre': titre, 'contexte': contexte, 'date': ts(date)};
}

const permisDisponibles = ['B', 'A', 'A2', 'BE', 'C', 'CE'];

class Profil {
  const Profil({
    required this.uid,
    this.prenom = '',
    this.nom = '',
    this.emailCompte = '',
    this.emailCv = '',
    this.telephone = '',
    this.ville = '',
    this.linkedin = '',
    this.siteWeb = '',
    this.photoUrl,
    this.titre = '',
    this.accroche = '',
    this.recherches = const [],
    this.competences = const [],
    this.langues = const [],
    this.certifications = const [],
    this.permis = const [],
    this.vehicule = false,
    this.interets = const [],
    this.distinctions = const [],
    this.onboardingTermine = false,
    this.templateCv = 'cartouche',
    this.cvGeneral,
    this.cfa,
    this.accesCfa,
    this.typeCompte = 'etudiant',
    this.updatedAt,
  });

  final String uid;
  final String prenom;
  final String nom;
  final String emailCompte;
  final String emailCv;
  final String telephone;
  final String ville;
  final String linkedin;
  final String siteWeb;
  final String? photoUrl;
  final String titre;
  final String accroche;
  final List<Recherche> recherches;
  final List<Competence> competences;
  final List<Langue> langues;
  final List<Certification> certifications;
  final List<String> permis;
  final bool vehicule;
  final List<Interet> interets;
  final List<Distinction> distinctions;
  final bool onboardingTermine;
  final String templateCv;
  final CvContenu? cvGeneral;
  final RattachementCfa? cfa;
  final AccesCfa? accesCfa;
  final String typeCompte;
  final DateTime? updatedAt;

  bool get estEquipeCfa => accesCfa != null;
  bool get attendEspaceCfa => accesCfa == null && typeCompte == 'cfa';

  String get nomComplet => '$prenom $nom'.trim();
  String get initiales => '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'.toUpperCase();
  List<Recherche> get recherchesActives => recherches.where((r) => r.active).toList();

  Json toJson() => {
        'prenom': prenom,
        'nom': nom,
        'emailCompte': emailCompte,
        'emailCv': emailCv,
        'telephone': telephone,
        'ville': ville,
        'linkedin': linkedin,
        'siteWeb': siteWeb,
        'photoUrl': photoUrl,
        'titre': titre,
        'accroche': accroche,
        'recherches': recherches.map((e) => e.toJson()).toList(),
        'competences': competences.map((e) => e.toJson()).toList(),
        'langues': langues.map((e) => e.toJson()).toList(),
        'certifications': certifications.map((e) => e.toJson()).toList(),
        'permis': permis,
        'vehicule': vehicule,
        'interets': interets.map((e) => e.toJson()).toList(),
        'distinctions': distinctions.map((e) => e.toJson()).toList(),
        'onboardingTermine': onboardingTermine,
        'templateCv': templateCv,
        if (cvGeneral != null) 'cvGeneral': cvGeneral!.toJson(),
      };

  factory Profil.fromJson(String uid, Json m) => Profil(
        uid: uid,
        prenom: str(m, 'prenom'),
        nom: str(m, 'nom'),
        emailCompte: str(m, 'emailCompte', str(m, 'email')),
        emailCv: str(m, 'emailCv'),
        telephone: str(m, 'telephone'),
        ville: str(m, 'ville'),
        linkedin: str(m, 'linkedin', str(m, 'linkedinUrl')),
        siteWeb: str(m, 'siteWeb', str(m, 'githubUrl')),
        photoUrl: strOrNull(m, 'photoUrl'),
        titre: str(m, 'titre'),
        accroche: str(m, 'accroche'),
        recherches: mapList(m, 'recherches').map(Recherche.fromJson).toList(),
        competences: mapList(m, 'competences').map(Competence.fromJson).where((c) => c.nom.isNotEmpty).toList(),
        langues: mapList(m, 'langues').map(Langue.fromJson).where((l) => l.nom.isNotEmpty).toList(),
        certifications: mapList(m, 'certifications').map(Certification.fromJson).where((c) => c.nom.isNotEmpty).toList(),
        permis: strList(m, 'permis'),
        vehicule: boolOf(m, 'vehicule'),
        interets: mapList(m, 'interets').map(Interet.fromJson).toList(),
        distinctions: mapList(m, 'distinctions').map(Distinction.fromJson).toList(),
        onboardingTermine: boolOf(m, 'onboardingTermine'),
        templateCv: str(m, 'templateCv', 'cartouche'),
        cvGeneral: mapOf(m, 'cvGeneral').isEmpty ? null : CvContenu.fromJson(mapOf(m, 'cvGeneral')),
        cfa: mapOf(m, 'cfa')['cfaId'] == null ? null : RattachementCfa.fromJson(mapOf(m, 'cfa')),
        accesCfa: mapOf(m, 'accesCfa')['cfaId'] == null ? null : AccesCfa.fromJson(mapOf(m, 'accesCfa')),
        typeCompte: str(m, 'typeCompte', 'etudiant'),
        updatedAt: dateOf(m, 'updatedAt'),
      );
}
