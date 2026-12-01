import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'json.dart';
import 'models/cfa.dart';
import 'models/cv.dart';
import 'models/profil.dart';
import 'repository.dart';

/// Accès Firestore du côté CFA (équipe) et des fonctions CFA vues par l'apprenti.
class CfaRepository {
  CfaRepository(this.db, this.uid);
  final FirebaseFirestore db;
  final String uid;

  DocumentReference<Json> cfa(String cfaId) => db.collection('cfas').doc(cfaId);
  CollectionReference<Json> _col(String cfaId, String nom) => cfa(cfaId).collection(nom);

  // ----- Équipe -----

  Future<void> majEspace(String cfaId, Json champs) => cfa(cfaId).update(champs);

  Future<String> creerPromo(String cfaId, {required String nom, String formation = '', DateTime? rentree}) async {
    final ref = await _col(cfaId, 'promos').add({'nom': nom, 'formation': formation, 'rentree': rentree, 'archivee': false});
    return ref.id;
  }

  Future<void> majPromo(String cfaId, String promoId, Json champs) => _col(cfaId, 'promos').doc(promoId).update(champs);
  Future<void> supprimerPromo(String cfaId, String promoId) => _col(cfaId, 'promos').doc(promoId).delete();

  Future<void> changerRole(String cfaId, String membreUid, RoleCfa role) => _col(cfaId, 'membres').doc(membreUid).update({'role': role.name});

  Future<int> inviterEmails(String cfaId, {required String promoId, required List<String> emails, String? chargeId}) async {
    final batch = db.batch();
    var n = 0;
    for (final e in emails.map((e) => e.trim().toLowerCase()).toSet()) {
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) continue;
      batch.set(_col(cfaId, 'invites').doc(e), {'email': e, 'promoId': promoId, 'chargeId': chargeId, 'rejoint': false, 'createdAt': FieldValue.serverTimestamp()});
      n++;
    }
    await batch.commit();
    return n;
  }

  Future<void> supprimerInvite(String cfaId, String email) => _col(cfaId, 'invites').doc(email).delete();

  Future<void> majSuivi(String cfaId, String apprentiUid, Json champs) => _col(cfaId, 'apprentis').doc(apprentiUid).update(champs);

  Future<void> ajouterNote(String cfaId, String apprentiUid, {required String texte, required String auteurNom}) =>
      _col(cfaId, 'apprentis').doc(apprentiUid).collection('notes').add({'texte': texte, 'auteurUid': uid, 'auteurNom': auteurNom, 'createdAt': FieldValue.serverTimestamp()});

  Future<void> supprimerNote(String cfaId, String apprentiUid, String noteId) => _col(cfaId, 'apprentis').doc(apprentiUid).collection('notes').doc(noteId).delete();

  Future<void> envoyerMessage(
    String cfaId,
    String apprentiUid, {
    required String texte,
    required AuteurMessage auteur,
    required String auteurNom,
    String? candidatureId,
    String candidatureLibelle = '',
  }) =>
      _col(cfaId, 'fils').doc(apprentiUid).collection('messages').add({
        'texte': texte,
        'auteur': auteur.name,
        'auteurUid': uid,
        'auteurNom': auteurNom,
        'candidatureId': candidatureId,
        'candidatureLibelle': candidatureLibelle,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> marquerLuCfa(String cfaId, String apprentiUid) async {
    final fil = await _col(cfaId, 'fils').doc(apprentiUid).get();
    if (fil.exists && (fil.data()?['nonLuCfa'] ?? 0) != 0) await fil.reference.update({'nonLuCfa': 0});
    final suivi = await _col(cfaId, 'apprentis').doc(apprentiUid).get();
    if ((suivi.data()?['nonLuCfa'] ?? 0) != 0) await suivi.reference.update({'nonLuCfa': 0});
  }

  Future<void> marquerLuApprenti(String cfaId) async {
    final fil = await _col(cfaId, 'fils').doc(uid).get();
    if (fil.exists && (fil.data()?['nonLuApprenti'] ?? 0) != 0) await fil.reference.update({'nonLuApprenti': 0});
  }

  Future<void> publierAnnonce(String cfaId, {required String titre, required String texte, required List<String> cibles, required String auteurNom}) =>
      _col(cfaId, 'annonces').add({
        'titre': titre,
        'texte': texte,
        'cibles': cibles.isEmpty ? ['toutes'] : cibles,
        'auteurUid': uid,
        'auteurNom': auteurNom,
        'nbLectures': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> supprimerAnnonce(String cfaId, String annonceId) => _col(cfaId, 'annonces').doc(annonceId).delete();

  Future<void> marquerAnnonceLue(String cfaId, String annonceId) async {
    await db.collection('users').doc(uid).update({'annoncesLues': FieldValue.arrayUnion([annonceId])});
    final lecture = _col(cfaId, 'annonces').doc(annonceId).collection('lectures').doc(uid);
    if (!(await lecture.get()).exists) await lecture.set({'le': FieldValue.serverTimestamp()});
  }

  Future<void> partagerOffre(
    String cfaId, {
    String? id,
    required String entreprise,
    required String poste,
    required String texte,
    required TypeContrat type,
    String lieu = '',
    String lien = '',
    String mot = '',
    required List<String> destinataires,
    required String auteurNom,
  }) {
    final data = {
      'entreprise': entreprise,
      'poste': poste,
      'texte': texte,
      'type': type.name,
      'lieu': lieu,
      'lien': lien,
      'mot': mot,
      'destinataires': destinataires,
      'auteurUid': uid,
      'auteurNom': auteurNom,
      'createdAt': FieldValue.serverTimestamp(),
    };
    return id == null ? _col(cfaId, 'offres').add(data) : _col(cfaId, 'offres').doc(id).set(data);
  }

  Future<void> supprimerOffre(String cfaId, String offreId) => _col(cfaId, 'offres').doc(offreId).delete();
}

final cfaRepositoryProvider = Provider<CfaRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return CfaRepository(ref.watch(firestoreProvider), uid);
});

/// Accès de l'utilisateur connecté à l'équipe d'un CFA (null pour un étudiant).
final accesCfaProvider = Provider<AccesCfa?>((ref) => ref.watch(profilProvider).valueOrNull?.accesCfa);

/// Rattachement de l'apprenti connecté à son CFA (null s'il n'en a pas).
final rattachementProvider = Provider<RattachementCfa?>((ref) => ref.watch(profilProvider).valueOrNull?.cfa);

String? _cfaIdEquipe(Ref ref) => ref.watch(accesCfaProvider)?.cfaId;

final espaceCfaProvider = StreamProvider<EspaceCfa?>((ref) {
  final id = _cfaIdEquipe(ref) ?? ref.watch(rattachementProvider)?.cfaId;
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return Stream.value(null);
  return repo.cfa(id).snapshots().map((d) => d.exists ? EspaceCfa.fromJson(d.id, d.data() ?? {}) : null);
});

Stream<List<T>> _liste<T>(Ref ref, String nom, T Function(String, Json) lire, {bool equipe = true}) {
  final id = equipe ? _cfaIdEquipe(ref) : ref.watch(rattachementProvider)?.cfaId;
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return Stream.value(<T>[]);
  return repo.cfa(id).collection(nom).snapshots().map((s) => [for (final d in s.docs) lire(d.id, d.data())]);
}

final membresProvider = StreamProvider<List<MembreCfa>>((ref) => _liste(ref, 'membres', MembreCfa.fromJson).map((l) => l..sort((a, b) => a.nomComplet.compareTo(b.nomComplet))));

final promosProvider = StreamProvider<List<Promo>>((ref) {
  final equipe = _cfaIdEquipe(ref) != null;
  return _liste(ref, 'promos', Promo.fromJson, equipe: equipe).map((l) => l..sort((a, b) => (a.rentree ?? DateTime(2100)).compareTo(b.rentree ?? DateTime(2100))));
});

final apprentisSuivisProvider = StreamProvider<List<ApprentiSuivi>>((ref) => _liste(ref, 'apprentis', ApprentiSuivi.fromJson).map((l) => l..sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()))));

/// Fils d'échange de l'équipe, du plus récent au plus ancien.
final filsProvider = StreamProvider<List<Fil>>((ref) => _liste(ref, 'fils', Fil.fromJson).map((l) => l..sort(_parDate((f) => f.derniereActivite))));

final invitesProvider = StreamProvider<List<Invite>>((ref) => _liste(ref, 'invites', Invite.fromJson));

final annoncesEquipeProvider = StreamProvider<List<Annonce>>((ref) => _liste(ref, 'annonces', Annonce.fromJson).map((l) => l..sort(_parDate((a) => a.createdAt))));

final offresEquipeProvider = StreamProvider<List<OffrePartagee>>((ref) => _liste(ref, 'offres', OffrePartagee.fromJson).map((l) => l..sort(_parDate((a) => a.createdAt))));

int Function(T, T) _parDate<T>(DateTime? Function(T) date) => (a, b) => (date(b) ?? DateTime(2100)).compareTo(date(a) ?? DateTime(2100));

final suiviProvider = StreamProvider.family<ApprentiSuivi?, String>((ref, apprentiUid) {
  final id = _cfaIdEquipe(ref);
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return Stream.value(null);
  return repo.cfa(id).collection('apprentis').doc(apprentiUid).snapshots().map((d) => d.exists ? ApprentiSuivi.fromJson(d.id, d.data() ?? {}) : null);
});

final candidaturesSuiviesProvider = StreamProvider.family<List<CandidatureSuivie>, String>((ref, apprentiUid) {
  final id = _cfaIdEquipe(ref);
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return Stream.value(const []);
  return repo.cfa(id).collection('apprentis').doc(apprentiUid).collection('candidatures').snapshots().map((s) => [for (final d in s.docs) CandidatureSuivie.fromJson(d.id, d.data())]
    ..sort((a, b) => (b.derniereActivite ?? DateTime(1900)).compareTo(a.derniereActivite ?? DateTime(1900))));
});

/// CV figé à l'envoi d'une candidature, et lettre telle qu'elle était à ce moment.
final documentsEnvoyesProvider = FutureProvider.family<({CvData cv, LettreMotivation? lettre})?, (String, String)>((ref, cle) async {
  final id = _cfaIdEquipe(ref);
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return null;
  final d = await repo.cfa(id).collection('apprentis').doc(cle.$1).collection('documents').doc(cle.$2).get();
  if (!d.exists) return null;
  final m = d.data() ?? {};
  final l = m['lettre'];
  return (cv: CvData.fromJson(m), lettre: l is Map<String, dynamic> && str(l, 'texte').isNotEmpty ? LettreMotivation.fromJson(l) : null);
});

final notesProvider = StreamProvider.family<List<NoteInterne>, String>((ref, apprentiUid) {
  final id = _cfaIdEquipe(ref);
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return Stream.value(const []);
  return repo.cfa(id).collection('apprentis').doc(apprentiUid).collection('notes').orderBy('createdAt', descending: true).snapshots().map((s) => [for (final d in s.docs) NoteInterne.fromJson(d.id, d.data())]);
});

/// Messages d'un fil. Côté équipe : le fil de l'apprenti donné ; côté apprenti : son propre fil.
final messagesProvider = StreamProvider.family<List<Message>, String>((ref, apprentiUid) {
  final id = _cfaIdEquipe(ref) ?? ref.watch(rattachementProvider)?.cfaId;
  final repo = ref.watch(cfaRepositoryProvider);
  if (id == null || repo == null) return Stream.value(const []);
  return repo.cfa(id).collection('fils').doc(apprentiUid).collection('messages').orderBy('createdAt').snapshots().map((s) => [for (final d in s.docs) Message.fromJson(d.id, d.data())]);
});

/// Nombre de messages du CFA non lus par l'apprenti connecté.
final nonLusApprentiProvider = StreamProvider<int>((ref) {
  final r = ref.watch(rattachementProvider);
  final repo = ref.watch(cfaRepositoryProvider);
  if (r == null || repo == null) return Stream.value(0);
  return repo.cfa(r.cfaId).collection('fils').doc(repo.uid).snapshots().map((d) => (d.data()?['nonLuApprenti'] as num?)?.toInt() ?? 0);
});

/// Remarques du CFA rattachées à une candidature de l'apprenti connecté.
final remarquesCandidatureProvider = StreamProvider.family<List<Message>, String>((ref, candidatureId) {
  final r = ref.watch(rattachementProvider);
  final repo = ref.watch(cfaRepositoryProvider);
  if (r == null || repo == null) return Stream.value(const []);
  return repo
      .cfa(r.cfaId)
      .collection('fils')
      .doc(repo.uid)
      .collection('messages')
      .where('candidatureId', isEqualTo: candidatureId)
      .orderBy('createdAt')
      .snapshots()
      .map((s) => [for (final d in s.docs) Message.fromJson(d.id, d.data())]);
});

final annoncesApprentiProvider = StreamProvider<List<Annonce>>((ref) {
  final r = ref.watch(rattachementProvider);
  return _liste(ref, 'annonces', Annonce.fromJson, equipe: false)
      .map((l) => l.where((a) => a.pourTous || (r != null && a.cibles.contains(r.promoId))).toList()..sort(_parDate((a) => a.createdAt)));
});

/// Identifiants des annonces déjà lues par l'apprenti (stockés sur son profil).
final annoncesLuesProvider = StreamProvider<Set<String>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value(<String>{});
  return repo.suivreProfil().map((m) => {...?(m?['annoncesLues'] as List?)?.whereType<String>()});
});

final offresRecuesProvider = StreamProvider<List<OffrePartagee>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null || ref.watch(rattachementProvider) == null) return Stream.value(const []);
  return repo.userDoc.collection('offres_cfa').snapshots().map((s) => [for (final d in s.docs) OffrePartagee.fromJson(d.id, d.data())]..sort(_parDate((a) => a.createdAt)));
});
