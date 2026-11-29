import '../json.dart';
import 'profil.dart';

enum Statut { aPostuler, envoyee, relancee, entretien, signee, refusee, sansReponse }

extension StatutInfo on Statut {
  String libelle(TypeContrat type) => switch (this) {
        Statut.aPostuler => 'À postuler',
        Statut.envoyee => 'Envoyée',
        Statut.relancee => 'Relancée',
        Statut.entretien => 'Entretien',
        Statut.signee => type == TypeContrat.stage ? 'Convention signée' : 'Contrat signé',
        Statut.refusee => 'Refusée',
        Statut.sansReponse => 'Sans réponse',
      };

  String evenement(TypeContrat type) => switch (this) {
        Statut.aPostuler => 'Remise en préparation',
        Statut.envoyee => 'Candidature envoyée',
        Statut.relancee => 'Relance envoyée',
        Statut.entretien => 'Entretien obtenu',
        Statut.signee => type == TypeContrat.stage ? 'Convention signée' : 'Contrat signé',
        Statut.refusee => 'Réponse négative',
        Statut.sansReponse => 'Classée sans réponse',
      };

  bool get enCours => this == Statut.envoyee || this == Statut.relancee || this == Statut.entretien;
  bool get terminee => this == Statut.signee || this == Statut.refusee || this == Statut.sansReponse;
}

class Evenement {
  const Evenement({required this.id, required this.statut, required this.date, this.note = '', this.creation = false});

  final String id;
  final Statut statut;
  final DateTime date;
  final String note;
  final bool creation;

  factory Evenement.fromJson(Json m) {
    final ancien = m['type'];
    final creation = boolOf(m, 'creation') || ancien == 'ajoutee';
    return Evenement(
      id: str(m, 'id', newId()),
      statut: enumOf(Statut.values, m['statut'] ?? _ancienStatut(ancien), Statut.aPostuler),
      date: dateOf(m, 'date') ?? DateTime.now(),
      note: str(m, 'note'),
      creation: creation,
    );
  }

  Json toJson() => {'id': id, 'statut': statut.name, 'date': ts(date), 'note': note, 'creation': creation};
}

String? _ancienStatut(Object? v) => switch (v) {
      'a_postuler' => 'aPostuler',
      'envoyee' => 'envoyee',
      'relance' => 'relancee',
      'entretien' => 'entretien',
      'refus' => 'refusee',
      _ => null,
    };

class Contact {
  const Contact({this.nom = '', this.email = '', this.telephone = ''});
  final String nom;
  final String email;
  final String telephone;
  bool get vide => nom.isEmpty && email.isEmpty && telephone.isEmpty;

  factory Contact.fromJson(Json m) => Contact(nom: str(m, 'nom'), email: str(m, 'email'), telephone: str(m, 'telephone'));
  Json toJson() => {'nom': nom, 'email': email, 'telephone': telephone};
}

enum Compatibilite { compatible, incompatible, aVerifier }

class CritereBloquant {
  const CritereBloquant({required this.critere, required this.statut, this.detail = ''});
  final String critere;
  final Compatibilite statut;
  final String detail;

  factory CritereBloquant.fromJson(Json m) => CritereBloquant(
        critere: str(m, 'critere'),
        statut: enumOf(Compatibilite.values, m['statut'], Compatibilite.aVerifier),
        detail: str(m, 'detail'),
      );
  Json toJson() => {'critere': critere, 'statut': statut.name, 'detail': detail};
}

class NoteCritere {
  const NoteCritere({required this.critere, required this.points, required this.max, this.justification = ''});
  final String critere;
  final int points;
  final int max;
  final String justification;

  factory NoteCritere.fromJson(Json m) => NoteCritere(
        critere: str(m, 'critere'),
        points: intOf(m, 'points'),
        max: intOf(m, 'max', 1),
        justification: str(m, 'justification'),
      );
  Json toJson() => {'critere': critere, 'points': points, 'max': max, 'justification': justification};
}

class InfosOffre {
  const InfosOffre({this.typeContrat = '', this.duree = '', this.dateDebut = '', this.lieu = '', this.remuneration = '', this.teletravail = '', this.niveau = ''});
  final String typeContrat;
  final String duree;
  final String dateDebut;
  final String lieu;
  final String remuneration;
  final String teletravail;
  final String niveau;

  factory InfosOffre.fromJson(Json m) => InfosOffre(
        typeContrat: str(m, 'typeContrat'),
        duree: str(m, 'duree'),
        dateDebut: str(m, 'dateDebut'),
        lieu: str(m, 'lieu'),
        remuneration: str(m, 'remuneration'),
        teletravail: str(m, 'teletravail'),
        niveau: str(m, 'niveau'),
      );
  Json toJson() => {
        'typeContrat': typeContrat,
        'duree': duree,
        'dateDebut': dateDebut,
        'lieu': lieu,
        'remuneration': remuneration,
        'teletravail': teletravail,
        'niveau': niveau,
      };

  List<(String, String)> get lignes => [
        if (typeContrat.isNotEmpty) ('Contrat', typeContrat),
        if (duree.isNotEmpty) ('Durée', duree),
        if (dateDebut.isNotEmpty) ('Début', dateDebut),
        if (lieu.isNotEmpty) ('Lieu', lieu),
        if (niveau.isNotEmpty) ('Niveau', niveau),
        if (remuneration.isNotEmpty) ('Rémunération', remuneration),
        if (teletravail.isNotEmpty) ('Télétravail', teletravail),
      ];
}

class Analyse {
  const Analyse({
    required this.id,
    required this.poste,
    required this.entreprise,
    required this.score,
    this.domaine = '',
    this.notes = const [],
    this.bloquants = const [],
    this.competencesTrouvees = const [],
    this.competencesManquantes = const [],
    this.pointsForts = const [],
    this.infos = const InfosOffre(),
    this.langue = 'fr',
    this.texteOffre = '',
    this.lien = '',
  });

  final String id;
  final String poste;
  final String entreprise;
  final int score;
  final String domaine;
  final List<NoteCritere> notes;
  final List<CritereBloquant> bloquants;
  final List<String> competencesTrouvees;
  final List<String> competencesManquantes;
  final List<String> pointsForts;
  final InfosOffre infos;
  final String langue;
  final String texteOffre;
  final String lien;

  bool get aDesIncompatibilites => bloquants.any((b) => b.statut == Compatibilite.incompatible);

  factory Analyse.fromJson(Json m) => Analyse(
        id: str(m, 'id'),
        poste: str(m, 'poste'),
        entreprise: str(m, 'entreprise'),
        score: intOf(m, 'score', intOf(m, 'scoreMatching')),
        domaine: str(m, 'domaine', str(m, 'domainePoste')),
        notes: mapList(m, 'notes').map(NoteCritere.fromJson).toList(),
        bloquants: mapList(m, 'bloquants').map(CritereBloquant.fromJson).toList(),
        competencesTrouvees: strList(m, 'competencesTrouvees').isNotEmpty ? strList(m, 'competencesTrouvees') : strList(m, 'competencesMatchees'),
        competencesManquantes: strList(m, 'competencesManquantes'),
        pointsForts: strList(m, 'pointsForts').isNotEmpty ? strList(m, 'pointsForts') : strList(m, 'raisonsMatching'),
        infos: InfosOffre.fromJson(mapOf(m, 'infos')),
        langue: str(m, 'langue', 'fr'),
        texteOffre: str(m, 'texteOffre'),
        lien: str(m, 'lien'),
      );

  Json toJson() => {
        'id': id,
        'poste': poste,
        'entreprise': entreprise,
        'score': score,
        'domaine': domaine,
        'notes': notes.map((e) => e.toJson()).toList(),
        'bloquants': bloquants.map((e) => e.toJson()).toList(),
        'competencesTrouvees': competencesTrouvees,
        'competencesManquantes': competencesManquantes,
        'pointsForts': pointsForts,
        'infos': infos.toJson(),
        'langue': langue,
      };
}

enum SourceCandidature { analyse, manuelle }

class Candidature {
  const Candidature({
    required this.id,
    required this.entreprise,
    required this.poste,
    this.type = TypeContrat.alternance,
    this.lieu = '',
    this.lien = '',
    this.rechercheId,
    this.source = SourceCandidature.manuelle,
    this.statut = Statut.aPostuler,
    this.historique = const [],
    this.relanceLe,
    this.notes = '',
    this.contact = const Contact(),
    this.analyse,
    this.texteOffre = '',
    this.aDesDocuments = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String entreprise;
  final String poste;
  final TypeContrat type;
  final String lieu;
  final String lien;
  final String? rechercheId;
  final SourceCandidature source;
  final Statut statut;
  final List<Evenement> historique;
  final DateTime? relanceLe;
  final String notes;
  final Contact contact;
  final Analyse? analyse;
  final String texteOffre;
  final bool aDesDocuments;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int? get score => analyse?.score;

  DateTime get derniereActivite {
    final dates = [
      ...historique.map((e) => e.date),
      if (updatedAt != null) updatedAt!,
      if (createdAt != null) createdAt!,
    ];
    if (dates.isEmpty) return DateTime.now();
    return dates.reduce((a, b) => a.isAfter(b) ? a : b);
  }

  DateTime? get envoyeeLe {
    for (final e in historique) {
      if (e.statut == Statut.envoyee) return e.date;
    }
    return null;
  }

  bool get relanceEnRetard {
    if (relanceLe == null || statut.terminee) return false;
    final today = DateTime.now();
    return !relanceLe!.isAfter(DateTime(today.year, today.month, today.day, 23, 59));
  }

  factory Candidature.fromJson(String id, Json m) {
    final analyseJson = mapOf(m, 'analyse');
    final ancienneAnalyse = analyseJson.isEmpty && m.containsKey('scoreMatching');
    return Candidature(
      id: id,
      entreprise: str(m, 'entreprise'),
      poste: str(m, 'poste'),
      type: enumOf(TypeContrat.values, m['type'], TypeContrat.alternance),
      lieu: str(m, 'lieu'),
      lien: str(m, 'lien', str(m, 'offreUrl')),
      rechercheId: strOrNull(m, 'rechercheId'),
      source: enumOf(SourceCandidature.values, m['source'], ancienneAnalyse ? SourceCandidature.analyse : SourceCandidature.manuelle),
      statut: enumOfNullable(Statut.values, m['statut']) ?? enumOf(Statut.values, _ancienStatut(m['statut']), Statut.aPostuler),
      historique: (mapList(m, 'historique').map(Evenement.fromJson).toList()..sort((a, b) => a.date.compareTo(b.date))),
      relanceLe: dateOf(m, 'relanceLe'),
      notes: str(m, 'notes'),
      contact: Contact.fromJson(mapOf(m, 'contact')),
      analyse: analyseJson.isNotEmpty ? Analyse.fromJson(analyseJson) : (ancienneAnalyse ? Analyse.fromJson({...m, 'id': id}) : null),
      texteOffre: str(m, 'texteOffre', str(m, 'offreTexteBrut')),
      aDesDocuments: boolOf(m, 'aDesDocuments') || m.containsKey('lmGeneree'),
      createdAt: dateOf(m, 'createdAt'),
      updatedAt: dateOf(m, 'updatedAt'),
    );
  }
}

T? enumOfNullable<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! String) return null;
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return null;
}
