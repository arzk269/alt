import '../json.dart';
import 'candidature.dart';
import 'profil.dart' show TypeContrat;

enum RoleCfa { admin, charge }

extension RoleCfaLabel on RoleCfa {
  String get label => switch (this) {
        RoleCfa.admin => 'Administrateur du CFA',
        RoleCfa.charge => 'Chargé de relations entreprises',
      };
}

/// Lien d'un compte étudiant avec son CFA, stocké sur le profil de l'apprenti.
class RattachementCfa {
  const RattachementCfa({required this.cfaId, required this.cfaNom, required this.promoId, this.promoNom = '', this.rejointLe});
  final String cfaId;
  final String cfaNom;
  final String promoId;
  final String promoNom;
  final DateTime? rejointLe;

  factory RattachementCfa.fromJson(Json m) => RattachementCfa(
        cfaId: str(m, 'cfaId'),
        cfaNom: str(m, 'cfaNom'),
        promoId: str(m, 'promoId'),
        promoNom: str(m, 'promoNom'),
        rejointLe: dateOf(m, 'rejointLe'),
      );
}

/// Accès d'un membre de l'équipe CFA, stocké sur son profil.
class AccesCfa {
  const AccesCfa({required this.cfaId, required this.role, this.cfaNom = ''});
  final String cfaId;
  final RoleCfa role;
  final String cfaNom;

  bool get admin => role == RoleCfa.admin;

  factory AccesCfa.fromJson(Json m) => AccesCfa(
        cfaId: str(m, 'cfaId'),
        role: enumOf(RoleCfa.values, m['role'], RoleCfa.charge),
        cfaNom: str(m, 'cfaNom'),
      );
}

class EspaceCfa {
  const EspaceCfa({required this.id, required this.nom, this.ville = '', this.seuilInactiviteJours = 21, this.createdAt});
  final String id;
  final String nom;
  final String ville;
  final int seuilInactiviteJours;
  final DateTime? createdAt;

  factory EspaceCfa.fromJson(String id, Json m) => EspaceCfa(
        id: id,
        nom: str(m, 'nom'),
        ville: str(m, 'ville'),
        seuilInactiviteJours: intOf(m, 'seuilInactiviteJours', 21),
        createdAt: dateOf(m, 'createdAt'),
      );
}

class MembreCfa {
  const MembreCfa({required this.uid, required this.role, this.prenom = '', this.nom = '', this.email = ''});
  final String uid;
  final RoleCfa role;
  final String prenom;
  final String nom;
  final String email;

  String get nomComplet => '$prenom $nom'.trim().isEmpty ? email : '$prenom $nom'.trim();
  String get initiales => '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'.toUpperCase();

  factory MembreCfa.fromJson(String uid, Json m) => MembreCfa(
        uid: uid,
        role: enumOf(RoleCfa.values, m['role'], RoleCfa.charge),
        prenom: str(m, 'prenom'),
        nom: str(m, 'nom'),
        email: str(m, 'email'),
      );
}

class Promo {
  const Promo({required this.id, required this.nom, this.formation = '', this.rentree, this.code = '', this.archivee = false});
  final String id;
  final String nom;
  final String formation;
  final DateTime? rentree;
  final String code;
  final bool archivee;

  factory Promo.fromJson(String id, Json m) => Promo(
        id: id,
        nom: str(m, 'nom'),
        formation: str(m, 'formation'),
        rentree: dateOf(m, 'rentree'),
        code: str(m, 'code'),
        archivee: boolOf(m, 'archivee'),
      );

  Json toJson() => {'nom': nom, 'formation': formation, 'rentree': rentree, 'code': code, 'archivee': archivee};
}

/// Situation globale d'un apprenti, calculée à partir de ses candidatures.
enum SituationApprenti { sansCandidature, enRecherche, entretien, signe }

extension SituationApprentiLabel on SituationApprenti {
  String get label => switch (this) {
        SituationApprenti.sansCandidature => 'Sans candidature',
        SituationApprenti.enRecherche => 'En recherche',
        SituationApprenti.entretien => 'En entretien',
        SituationApprenti.signe => 'Contrat signé',
      };
}

/// Fiche de suivi d'un apprenti vue par le CFA. Copie partielle tenue à jour par le serveur :
/// le CFA ne lit jamais directement les données personnelles de l'étudiant.
class ApprentiSuivi {
  const ApprentiSuivi({
    required this.uid,
    this.prenom = '',
    this.nom = '',
    this.email = '',
    this.telephone = '',
    this.ville = '',
    this.titre = '',
    this.promoId = '',
    this.chargeId,
    this.situation = SituationApprenti.sansCandidature,
    this.nbCandidatures = 0,
    this.nbEnvoyees = 0,
    this.nbEntretiens = 0,
    this.nbRefus = 0,
    this.derniereActivite,
    this.entrepriseSignee = '',
    this.posteSigne = '',
    this.signeLe,
    this.recherche = '',
    this.rejointLe,
    this.nonLuCfa = 0,
  });

  final String uid;
  final String prenom;
  final String nom;
  final String email;
  final String telephone;
  final String ville;
  final String titre;
  final String promoId;
  final String? chargeId;
  final SituationApprenti situation;
  final int nbCandidatures;
  final int nbEnvoyees;
  final int nbEntretiens;
  final int nbRefus;
  final DateTime? derniereActivite;
  final String entrepriseSignee;
  final String posteSigne;
  final DateTime? signeLe;
  final String recherche;
  final DateTime? rejointLe;
  final int nonLuCfa;

  String get nomComplet => '$prenom $nom'.trim().isEmpty ? email : '$prenom $nom'.trim();
  String get initiales => '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'.toUpperCase();

  int joursSansActivite(DateTime maintenant) => maintenant.difference(derniereActivite ?? rejointLe ?? maintenant).inDays;

  factory ApprentiSuivi.fromJson(String uid, Json m) => ApprentiSuivi(
        uid: uid,
        prenom: str(m, 'prenom'),
        nom: str(m, 'nom'),
        email: str(m, 'email'),
        telephone: str(m, 'telephone'),
        ville: str(m, 'ville'),
        titre: str(m, 'titre'),
        promoId: str(m, 'promoId'),
        chargeId: strOrNull(m, 'chargeId'),
        situation: enumOf(SituationApprenti.values, m['situation'], SituationApprenti.sansCandidature),
        nbCandidatures: intOf(m, 'nbCandidatures'),
        nbEnvoyees: intOf(m, 'nbEnvoyees'),
        nbEntretiens: intOf(m, 'nbEntretiens'),
        nbRefus: intOf(m, 'nbRefus'),
        derniereActivite: dateOf(m, 'derniereActivite'),
        entrepriseSignee: str(m, 'entrepriseSignee'),
        posteSigne: str(m, 'posteSigne'),
        signeLe: dateOf(m, 'signeLe'),
        recherche: str(m, 'recherche'),
        rejointLe: dateOf(m, 'rejointLe'),
        nonLuCfa: intOf(m, 'nonLuCfa'),
      );
}

/// Alerte calculée côté client à partir de la fiche de suivi et de la promo.
enum TypeAlerte { inactif, aucuneCandidature, rentreeProche, refus }

class Alerte {
  const Alerte(this.type, this.message, this.gravite);
  final TypeAlerte type;
  final String message;
  final int gravite;
}

List<Alerte> alertesDe(ApprentiSuivi a, {Promo? promo, int seuilJours = 21, DateTime? maintenant}) {
  final now = maintenant ?? DateTime.now();
  if (a.situation == SituationApprenti.signe) return const [];
  final alertes = <Alerte>[];
  final jours = a.joursSansActivite(now);
  if (a.nbCandidatures == 0 && jours >= 7) {
    alertes.add(Alerte(TypeAlerte.aucuneCandidature, 'Aucune candidature depuis son arrivée ($jours jours)', 3));
  } else if (a.nbCandidatures > 0 && jours >= seuilJours) {
    alertes.add(Alerte(TypeAlerte.inactif, 'Sans activité depuis ${(jours / 7).floor()} semaines', 2));
  }
  final rentree = promo?.rentree;
  if (rentree != null) {
    final avant = rentree.difference(now).inDays;
    if (avant >= 0 && avant <= 60) alertes.add(Alerte(TypeAlerte.rentreeProche, 'Rentrée dans ${(avant / 7).ceil()} semaines, toujours pas de contrat', avant <= 21 ? 3 : 2));
  }
  if (a.nbRefus >= 5 && a.nbRefus >= (a.nbEnvoyees * 0.6)) {
    alertes.add(Alerte(TypeAlerte.refus, '${a.nbRefus} refus sur ${a.nbEnvoyees} candidatures envoyées', 1));
  }
  alertes.sort((x, y) => y.gravite.compareTo(x.gravite));
  return alertes;
}

/// Copie d'une candidature visible par le CFA (sans les notes personnelles de l'apprenti).
class CandidatureSuivie {
  const CandidatureSuivie({
    required this.id,
    required this.entreprise,
    required this.poste,
    this.type = TypeContrat.alternance,
    this.lieu = '',
    this.lien = '',
    this.statut = Statut.aPostuler,
    this.historique = const [],
    this.score,
    this.relanceLe,
    this.createdAt,
    this.aCvEnvoye = false,
  });

  final String id;
  final String entreprise;
  final String poste;
  final TypeContrat type;
  final String lieu;
  final String lien;
  final Statut statut;
  final List<Evenement> historique;
  final int? score;
  final DateTime? relanceLe;
  final DateTime? createdAt;
  final bool aCvEnvoye;

  DateTime? get derniereActivite => historique.isEmpty ? createdAt : historique.map((e) => e.date).reduce((a, b) => a.isAfter(b) ? a : b);

  DateTime? dateDe(Statut s) {
    for (final e in historique.reversed) {
      if (!e.creation && e.statut == s) return e.date;
    }
    return null;
  }

  factory CandidatureSuivie.fromJson(String id, Json m) => CandidatureSuivie(
        id: id,
        entreprise: str(m, 'entreprise'),
        poste: str(m, 'poste'),
        type: enumOf(TypeContrat.values, m['type'], TypeContrat.alternance),
        lieu: str(m, 'lieu'),
        lien: str(m, 'lien'),
        statut: enumOf(Statut.values, m['statut'], Statut.aPostuler),
        historique: mapList(m, 'historique').map(Evenement.fromJson).toList(),
        score: intOrNull(m, 'score'),
        relanceLe: dateOf(m, 'relanceLe'),
        createdAt: dateOf(m, 'createdAt'),
        aCvEnvoye: boolOf(m, 'aCvEnvoye'),
      );
}

enum AuteurMessage { cfa, apprenti }

class Message {
  const Message({
    required this.id,
    required this.auteur,
    required this.texte,
    this.auteurUid = '',
    this.auteurNom = '',
    this.candidatureId,
    this.candidatureLibelle = '',
    this.createdAt,
  });

  final String id;
  final AuteurMessage auteur;
  final String auteurUid;
  final String auteurNom;
  final String texte;
  final String? candidatureId;
  final String candidatureLibelle;
  final DateTime? createdAt;

  factory Message.fromJson(String id, Json m) => Message(
        id: id,
        auteur: enumOf(AuteurMessage.values, m['auteur'], AuteurMessage.cfa),
        auteurUid: str(m, 'auteurUid'),
        auteurNom: str(m, 'auteurNom'),
        texte: str(m, 'texte'),
        candidatureId: strOrNull(m, 'candidatureId'),
        candidatureLibelle: str(m, 'candidatureLibelle'),
        createdAt: dateOf(m, 'createdAt'),
      );
}

class Annonce {
  const Annonce({required this.id, required this.titre, required this.texte, this.cibles = const [], this.auteurNom = '', this.createdAt, this.nbLectures = 0});
  final String id;
  final String titre;
  final String texte;
  final List<String> cibles;
  final String auteurNom;
  final DateTime? createdAt;
  final int nbLectures;

  bool get pourTous => cibles.isEmpty || cibles.contains('toutes');

  factory Annonce.fromJson(String id, Json m) => Annonce(
        id: id,
        titre: str(m, 'titre'),
        texte: str(m, 'texte'),
        cibles: strList(m, 'cibles'),
        auteurNom: str(m, 'auteurNom'),
        createdAt: dateOf(m, 'createdAt'),
        nbLectures: intOf(m, 'nbLectures'),
      );
}

class OffrePartagee {
  const OffrePartagee({
    required this.id,
    required this.entreprise,
    required this.poste,
    required this.texte,
    this.type = TypeContrat.alternance,
    this.lieu = '',
    this.lien = '',
    this.destinataires = const [],
    this.auteurNom = '',
    this.mot = '',
    this.createdAt,
  });

  final String id;
  final String entreprise;
  final String poste;
  final String texte;
  final TypeContrat type;
  final String lieu;
  final String lien;
  final List<String> destinataires;
  final String auteurNom;
  final String mot;
  final DateTime? createdAt;

  factory OffrePartagee.fromJson(String id, Json m) => OffrePartagee(
        id: id,
        entreprise: str(m, 'entreprise'),
        poste: str(m, 'poste'),
        texte: str(m, 'texte'),
        type: enumOf(TypeContrat.values, m['type'], TypeContrat.alternance),
        lieu: str(m, 'lieu'),
        lien: str(m, 'lien'),
        destinataires: strList(m, 'destinataires'),
        auteurNom: str(m, 'auteurNom'),
        mot: str(m, 'mot'),
        createdAt: dateOf(m, 'createdAt'),
      );
}

class NoteInterne {
  const NoteInterne({required this.id, required this.texte, this.auteurUid = '', this.auteurNom = '', this.createdAt});
  final String id;
  final String texte;
  final String auteurUid;
  final String auteurNom;
  final DateTime? createdAt;

  factory NoteInterne.fromJson(String id, Json m) =>
      NoteInterne(id: id, texte: str(m, 'texte'), auteurUid: str(m, 'auteurUid'), auteurNom: str(m, 'auteurNom'), createdAt: dateOf(m, 'createdAt'));
}

class Invite {
  const Invite({required this.email, required this.promoId, this.rejoint = false, this.createdAt});
  final String email;
  final String promoId;
  final bool rejoint;
  final DateTime? createdAt;

  factory Invite.fromJson(String id, Json m) => Invite(email: str(m, 'email', id), promoId: str(m, 'promoId'), rejoint: boolOf(m, 'rejoint'), createdAt: dateOf(m, 'createdAt'));
}

/// Invitation lue avant de rejoindre un CFA (aperçu public d'un code).
class ApercuInvitation {
  const ApercuInvitation({required this.code, required this.cfaNom, required this.type, this.promoNom = '', this.role});
  final String code;
  final String cfaNom;
  final String promoNom;
  final String type;
  final RoleCfa? role;

  bool get pourEquipe => type == 'equipe';

  factory ApercuInvitation.fromJson(Json m) => ApercuInvitation(
        code: str(m, 'code'),
        cfaNom: str(m, 'cfaNom'),
        promoNom: str(m, 'promoNom'),
        type: str(m, 'type', 'apprenti'),
        role: m['role'] == null ? null : enumOf(RoleCfa.values, m['role'], RoleCfa.charge),
      );
}

/// Résumé d'un fil d'échange, tenu à jour par le serveur à chaque message.
class Fil {
  const Fil({required this.apprentiUid, this.dernierMessage = '', this.dernierAuteur = AuteurMessage.cfa, this.derniereActivite, this.nonLuCfa = 0, this.nonLuApprenti = 0});
  final String apprentiUid;
  final String dernierMessage;
  final AuteurMessage dernierAuteur;
  final DateTime? derniereActivite;
  final int nonLuCfa;
  final int nonLuApprenti;

  factory Fil.fromJson(String id, Json m) => Fil(
        apprentiUid: id,
        dernierMessage: str(m, 'dernierMessage'),
        dernierAuteur: enumOf(AuteurMessage.values, m['dernierAuteur'], AuteurMessage.cfa),
        derniereActivite: dateOf(m, 'derniereActivite'),
        nonLuCfa: intOf(m, 'nonLuCfa'),
        nonLuApprenti: intOf(m, 'nonLuApprenti'),
      );
}

/// Lien d'invitation à partager pour un code donné.
String lienInvitation(String code, {String? origine}) {
  final base = Uri.base;
  final o = origine ?? (base.scheme == 'http' || base.scheme == 'https' ? base.origin : 'https://jallon.web.app');
  return '$o/#/rejoindre/$code';
}
