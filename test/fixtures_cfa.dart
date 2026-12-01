import 'package:jalon/data/models/candidature.dart';
import 'package:jalon/data/models/cfa.dart';
import 'package:jalon/data/models/profil.dart';

final _maintenant = DateTime.now();
DateTime _il(int jours) => _maintenant.subtract(Duration(days: jours));

const cfaIdDemo = 'cfa-demo';
const moiDemo = 'charge-1';

const espaceDemo = EspaceCfa(id: cfaIdDemo, nom: 'CFA Industrie Île-de-France', ville: 'Saint-Quentin-en-Yvelines');

const membresDemo = [
  MembreCfa(uid: 'admin-1', role: RoleCfa.admin, prenom: 'Nadia', nom: 'Benali', email: 'nadia.benali@demo.jalon.fr'),
  MembreCfa(uid: moiDemo, role: RoleCfa.charge, prenom: 'Thomas', nom: 'Lefèvre', email: 'thomas.lefevre@demo.jalon.fr'),
  MembreCfa(uid: 'charge-2', role: RoleCfa.charge, prenom: 'Sarah', nom: 'Haddad', email: 'sarah.haddad@demo.jalon.fr'),
];

final promosDemo = [
  Promo(id: 'bts', nom: 'BTS CPI 2026-2028', formation: 'BTS Conception des produits industriels', rentree: _maintenant.add(const Duration(days: 40)), code: 'K7MPX2QA'),
  Promo(id: 'ing', nom: 'Ingénieur Mécanique 2027-2030', formation: 'Cycle ingénieur Mécanique et Énergétique', rentree: _maintenant.add(const Duration(days: 280)), code: 'R4TBN8WE'),
];

ApprentiSuivi _a(
  String uid,
  String prenom,
  String nom,
  String promo,
  SituationApprenti s, {
  String? charge = moiDemo,
  int n = 0,
  int env = 0,
  int ent = 0,
  int refus = 0,
  int activite = 2,
  int rejoint = 60,
  String entreprise = '',
  String poste = '',
  int nonLu = 0,
}) =>
    ApprentiSuivi(
      uid: uid,
      prenom: prenom,
      nom: nom,
      email: '${prenom.toLowerCase()}.${nom.toLowerCase()}@demo.jalon.fr',
      telephone: '06 12 34 56 78',
      ville: 'Versailles',
      titre: promo == 'bts' ? 'Étudiant en BTS CPI' : 'Élève ingénieur en mécanique',
      promoId: promo,
      chargeId: charge,
      situation: s,
      nbCandidatures: n,
      nbEnvoyees: env,
      nbEntretiens: ent,
      nbRefus: refus,
      derniereActivite: n == 0 ? null : _il(activite),
      entrepriseSignee: entreprise,
      posteSigne: poste,
      signeLe: s == SituationApprenti.signe ? _il(activite) : null,
      recherche: 'Alternance de 24 mois à partir de septembre 2026',
      rejointLe: _il(rejoint),
      nonLuCfa: nonLu,
    );

final apprentisDemo = [
  _a('a1', 'Inès', 'Moreau', 'bts', SituationApprenti.signe, n: 6, env: 5, ent: 2, refus: 2, activite: 12, entreprise: 'Safran Aircraft Engines', poste: 'Apprentie technicienne méthodes'),
  _a('a2', 'Yanis', 'Belkacem', 'bts', SituationApprenti.sansCandidature, rejoint: 24),
  _a('a3', 'Léa', 'Fontaine', 'bts', SituationApprenti.entretien, n: 8, env: 7, ent: 1, refus: 3, activite: 3, nonLu: 2),
  _a('a4', 'Hugo', 'Petit', 'bts', SituationApprenti.enRecherche, n: 4, env: 4, refus: 1, activite: 26, charge: 'charge-2'),
  _a('a5', 'Maëlle', 'Dubois-Lemaire de la Tour', 'bts', SituationApprenti.enRecherche, n: 12, env: 11, refus: 8, activite: 5),
  _a('a6', 'Karim', 'Traoré', 'ing', SituationApprenti.signe, n: 3, env: 3, ent: 1, activite: 30, entreprise: 'Airbus', poste: 'Alternant ingénieur calcul de structures'),
  _a('a7', 'Chloé', 'Martin', 'ing', SituationApprenti.enRecherche, n: 2, env: 1, activite: 9, charge: null),
  _a('a8', 'Adam', 'Nguyen', 'ing', SituationApprenti.entretien, n: 5, env: 5, ent: 2, refus: 1, activite: 1, charge: 'charge-2'),
];

Evenement _e(String id, Statut s, int jours, {bool creation = false, String note = ''}) => Evenement(id: id, statut: s, date: _il(jours), creation: creation, note: note);

final candidaturesSuiviesDemo = [
  CandidatureSuivie(
    id: 'c1',
    entreprise: 'Thales',
    poste: 'Apprentie technicienne d\'essais en environnement',
    lieu: 'Élancourt (78)',
    statut: Statut.entretien,
    score: 82,
    createdAt: _il(20),
    aCvEnvoye: true,
    historique: [_e('e1', Statut.aPostuler, 20, creation: true), _e('e2', Statut.envoyee, 18), _e('e3', Statut.entretien, 3, note: 'Entretien technique jeudi 10 h')],
  ),
  CandidatureSuivie(
    id: 'c2',
    entreprise: 'Renault Group',
    poste: 'Alternante technicienne bureau d\'études carrosserie',
    lieu: 'Guyancourt (78)',
    statut: Statut.relancee,
    score: 74,
    createdAt: _il(30),
    aCvEnvoye: true,
    historique: [_e('e4', Statut.aPostuler, 30, creation: true), _e('e5', Statut.envoyee, 28), _e('e6', Statut.relancee, 14)],
  ),
  CandidatureSuivie(
    id: 'c3',
    entreprise: 'Alstom',
    poste: 'Apprentie dessinatrice projeteuse',
    lieu: 'Saint-Ouen (93)',
    statut: Statut.refusee,
    score: 61,
    createdAt: _il(40),
    historique: [_e('e7', Statut.aPostuler, 40, creation: true), _e('e8', Statut.envoyee, 39), _e('e9', Statut.refusee, 25)],
  ),
];

final messagesDemo = [
  Message(id: 'm1', auteur: AuteurMessage.cfa, auteurUid: moiDemo, auteurNom: 'Thomas Lefèvre', texte: 'Bonjour Léa, bravo pour l\'entretien chez Thales ! Tu veux qu\'on le prépare ensemble mercredi ?', createdAt: _il(2)),
  Message(id: 'm2', auteur: AuteurMessage.apprenti, auteurUid: 'a3', auteurNom: 'Léa Fontaine', texte: 'Oui avec plaisir, mercredi 14 h ça vous va ?', createdAt: _il(1)),
  Message(
    id: 'm3',
    auteur: AuteurMessage.apprenti,
    auteurUid: 'a3',
    auteurNom: 'Léa Fontaine',
    texte: 'Et j\'ai relancé Renault, toujours pas de réponse.',
    candidatureId: 'c2',
    candidatureLibelle: 'Renault Group · Alternante technicienne bureau d\'études carrosserie',
    createdAt: _il(1),
  ),
];

final filsDemo = [
  Fil(apprentiUid: 'a3', dernierMessage: 'Et j\'ai relancé Renault, toujours pas de réponse.', dernierAuteur: AuteurMessage.apprenti, derniereActivite: _il(1), nonLuCfa: 2),
  Fil(apprentiUid: 'a1', dernierMessage: 'Merci pour votre aide, je commence le 5 janvier !', dernierAuteur: AuteurMessage.apprenti, derniereActivite: _il(12)),
  Fil(apprentiUid: 'a4', dernierMessage: 'Hugo, où en es-tu de tes candidatures ?', derniereActivite: _il(6)),
];

final notesDemo = [
  NoteInterne(id: 'n1', texte: 'Appel du 12 : très motivée, vise plutôt l\'aéronautique. Lui proposer les offres Safran.', auteurUid: moiDemo, auteurNom: 'Thomas Lefèvre', createdAt: _il(9)),
  NoteInterne(id: 'n2', texte: 'Entretien blanc fait avec Sarah, à l\'aise sur la partie technique.', auteurUid: 'charge-2', auteurNom: 'Sarah Haddad', createdAt: _il(4)),
];

final annoncesDemo = [
  Annonce(
    id: 'an1',
    titre: 'Forum entreprises le 12 décembre',
    texte: 'Une vingtaine d\'entreprises du secteur (Safran, Thales, Dassault Aviation, EDF…) seront présentes au CFA de 9 h à 16 h. Pensez à imprimer quelques CV et à préparer une présentation de deux minutes.',
    cibles: const ['toutes'],
    auteurNom: 'Nadia Benali',
    createdAt: _il(3),
    nbLectures: 5,
  ),
  Annonce(id: 'an2', titre: 'Atelier CV jeudi', texte: 'Atelier CV et lettre de motivation jeudi à 14 h en salle B12.', cibles: const ['bts'], auteurNom: 'Thomas Lefèvre', createdAt: _il(8), nbLectures: 4),
];

final offresDemo = [
  OffrePartagee(
    id: 'o1',
    entreprise: 'Dassault Aviation',
    poste: 'Apprenti technicien méthodes industrialisation',
    texte: 'Au sein de la direction industrielle, vous participez à l\'industrialisation de pièces aéronautiques. Missions : rédaction de gammes, suivi des essais, amélioration continue. Profil : BTS CPI ou équivalent, rigueur, curiosité.',
    lieu: 'Argenteuil (95)',
    destinataires: const ['a2', 'a3', 'a4', 'a5'],
    auteurNom: 'Thomas Lefèvre',
    mot: 'Entreprise partenaire, candidature avant le 15 décembre.',
    createdAt: _il(2),
  ),
];

const invitesDemo = [
  Invite(email: 'jules.robert@exemple.fr', promoId: 'bts'),
  Invite(email: 'sofia.amrani@exemple.fr', promoId: 'bts'),
];

Profil profilEquipeDemo() => const Profil(
      uid: moiDemo,
      prenom: 'Thomas',
      nom: 'Lefèvre',
      emailCompte: 'thomas.lefevre@demo.jalon.fr',
      onboardingTermine: true,
      typeCompte: 'cfa',
      accesCfa: AccesCfa(cfaId: cfaIdDemo, role: RoleCfa.charge, cfaNom: 'CFA Industrie Île-de-France'),
    );

Profil profilAdminDemo() => const Profil(
      uid: 'admin-1',
      prenom: 'Nadia',
      nom: 'Benali',
      emailCompte: 'nadia.benali@demo.jalon.fr',
      onboardingTermine: true,
      typeCompte: 'cfa',
      accesCfa: AccesCfa(cfaId: cfaIdDemo, role: RoleCfa.admin, cfaNom: 'CFA Industrie Île-de-France'),
    );

RattachementCfa rattachementDemo() => RattachementCfa(cfaId: cfaIdDemo, cfaNom: 'CFA Industrie Île-de-France', promoId: 'bts', promoNom: 'BTS CPI 2026-2028', rejointLe: _il(60));
