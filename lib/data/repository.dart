import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/documents/cv_builder.dart';
import 'json.dart';
import 'models/candidature.dart';
import 'models/cv.dart';
import 'models/parcours.dart';
import 'models/profil.dart';

final firestoreProvider = Provider<FirebaseFirestore>((_) => FirebaseFirestore.instance);
final authProvider = Provider<FirebaseAuth>((_) => FirebaseAuth.instance);

final utilisateurProvider = StreamProvider<User?>((ref) => ref.watch(authProvider).userChanges());

final uidProvider = Provider<String?>((ref) => ref.watch(utilisateurProvider).valueOrNull?.uid);

final repositoryProvider = Provider<JalonRepository?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return null;
  return JalonRepository(ref.watch(firestoreProvider), uid);
});

Stream<List<T>> _vide<T>() => Stream.value(<T>[]);

final profilProvider = StreamProvider<Profil?>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.suivreProfil().map((m) => m == null ? null : Profil.fromJson(repo.uid, m));
});

final formationsProvider = StreamProvider<List<Formation>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return _vide();
  return repo.suivreCollection('formations').map((docs) => docs.map((d) => Formation.fromJson(d.$1, d.$2)).toList()
    ..sort((a, b) => (b.dateDebut ?? DateTime(1900)).compareTo(a.dateDebut ?? DateTime(1900))));
});

final experiencesProvider = StreamProvider<List<Experience>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return _vide();
  return repo.suivreCollection('experiences').map((docs) => docs.map((d) => Experience.fromJson(d.$1, d.$2)).toList()
    ..sort((a, b) => (b.dateDebut ?? DateTime(1900)).compareTo(a.dateDebut ?? DateTime(1900))));
});

final projetsProvider = StreamProvider<List<Projet>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return _vide();
  return repo.suivreCollection('projets').map((docs) => docs.map((d) => Projet.fromJson(d.$1, d.$2)).toList()
    ..sort((a, b) => (b.dateDebut ?? DateTime(1900)).compareTo(a.dateDebut ?? DateTime(1900))));
});

final engagementsProvider = StreamProvider<List<Engagement>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return _vide();
  return repo.suivreCollection('engagements').map((docs) => docs.map((d) => Engagement.fromJson(d.$1, d.$2)).toList()
    ..sort((a, b) => (b.dateDebut ?? DateTime(1900)).compareTo(a.dateDebut ?? DateTime(1900))));
});

final donneesProfilProvider = Provider<AsyncValue<DonneesProfil>>((ref) {
  final profil = ref.watch(profilProvider);
  final f = ref.watch(formationsProvider);
  final e = ref.watch(experiencesProvider);
  final p = ref.watch(projetsProvider);
  final g = ref.watch(engagementsProvider);
  for (final v in [profil, f, e, p, g]) {
    if (v.hasError) return AsyncValue.error(v.error!, v.stackTrace ?? StackTrace.current);
  }
  if (!profil.hasValue || !f.hasValue || !e.hasValue || !p.hasValue || !g.hasValue) return const AsyncValue.loading();
  final pr = profil.value;
  if (pr == null) return const AsyncValue.loading();
  return AsyncValue.data(DonneesProfil(profil: pr, formations: f.value!, experiences: e.value!, projets: p.value!, engagements: g.value!));
});

final candidaturesProvider = StreamProvider<List<Candidature>>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return _vide();
  return repo.suivreCollection('candidatures').map((docs) => docs.map((d) => Candidature.fromJson(d.$1, d.$2)).toList()
    ..sort((a, b) => b.derniereActivite.compareTo(a.derniereActivite)));
});

final candidatureProvider = StreamProvider.family<Candidature?, String>((ref, id) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.suivreCandidature(id).map((m) => m == null ? null : Candidature.fromJson(id, m));
});

final cvContenuProvider = StreamProvider.family<CvContenu?, String>((ref, id) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.suivreDocument(id, 'cv').map((m) => m == null ? null : CvContenu.fromJson(m));
});

final lettreProvider = StreamProvider.family<LettreMotivation?, String>((ref, id) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.suivreDocument(id, 'lm').map((m) => m == null ? null : LettreMotivation.fromJson(m));
});

final cvEnvoyeProvider = StreamProvider.family<CvData?, String>((ref, id) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value(null);
  return repo.suivreDocument(id, 'cv_envoye').map((m) => m == null ? null : CvData.fromJson(m));
});

final usageProvider = StreamProvider<({int analyses, int generations, int limite})>((ref) {
  final repo = ref.watch(repositoryProvider);
  if (repo == null) return Stream.value((analyses: 0, generations: 0, limite: 30));
  final mois = DateTime.now();
  final cle = '${mois.year}-${mois.month.toString().padLeft(2, '0')}';
  return repo.suivreUsage().map((m) {
    final courant = m['mois'] == cle;
    return (
      analyses: courant ? intOf(m, 'analyses') : 0,
      generations: courant ? intOf(m, 'generations') : 0,
      limite: intOf(m, 'limite', 30),
    );
  });
});

class JalonRepository {
  JalonRepository(this.db, this.uid);
  final FirebaseFirestore db;
  final String uid;

  DocumentReference<Json> get userDoc => db.collection('users').doc(uid);
  CollectionReference<Json> col(String nom) => userDoc.collection(nom);
  CollectionReference<Json> documents(String candidatureId) => col('candidatures').doc(candidatureId).collection('documents');

  Stream<Json?> suivreProfil() => userDoc.snapshots().map((d) => d.exists ? (d.data() ?? {}) : null);
  Stream<List<(String, Json)>> suivreCollection(String nom) => col(nom).snapshots().map((s) => [for (final d in s.docs) (d.id, d.data())]);
  Stream<Json?> suivreCandidature(String id) => col('candidatures').doc(id).snapshots().map((d) => d.exists ? (d.data() ?? {}) : null);
  Stream<Json?> suivreDocument(String candidatureId, String nom) => documents(candidatureId).doc(nom).snapshots().map((d) => d.exists ? (d.data() ?? {}) : null);
  Stream<Json> suivreUsage() => userDoc.collection('prive').doc('usage').snapshots().map((d) => d.data() ?? {});

  /// Toutes les données du compte, pour l'export RGPD.
  Future<Json> exporter() async {
    Object? propre(Object? v) => switch (v) {
          Timestamp t => t.toDate().toIso8601String(),
          DateTime d => d.toIso8601String(),
          Map m => {for (final e in m.entries) '${e.key}': propre(e.value)},
          List l => l.map(propre).toList(),
          _ => v,
        };
    Future<List<Json>> collection(String nom) async => [for (final (id, m) in await suivreCollection(nom).first) {'id': id, ...(propre(m) as Json)}];
    final candidatures = await collection('candidatures');
    for (final c in candidatures) {
      c['documents'] = {
        for (final nom in ['cv', 'lm', 'cv_envoye'])
          if (await suivreDocument(c['id'] as String, nom).first case final m?) nom: propre(m),
      };
    }
    return {
      'exporteLe': DateTime.now().toIso8601String(),
      'profil': propre(await suivreProfil().first),
      for (final nom in ['formations', 'experiences', 'projets', 'engagements']) nom: await collection(nom),
      'candidatures': candidatures,
    };
  }

  Future<void> creerProfilSiAbsent({required String email, String prenom = '', String nom = '', String? typeCompte}) async {
    final snap = await userDoc.get();
    if (snap.exists) {
      // Profil créé sans identité (inscription interrompue) : on complète sans écraser.
      final m = snap.data() ?? {};
      final manquants = <String, dynamic>{
        if ((m['prenom'] as String? ?? '').isEmpty && prenom.isNotEmpty) 'prenom': prenom,
        if ((m['nom'] as String? ?? '').isEmpty && nom.isNotEmpty) 'nom': nom,
        if ((m['emailCompte'] as String? ?? '').isEmpty && email.isNotEmpty) 'emailCompte': email,
        if ((m['emailCv'] as String? ?? '').isEmpty && email.isNotEmpty) 'emailCv': email,
      };
      if (manquants.isNotEmpty) await majProfil(manquants);
      return;
    }
    await userDoc.set({
      'prenom': prenom,
      'nom': nom,
      'emailCompte': email,
      'emailCv': email,
      'typeCompte': typeCompte ?? 'etudiant',
      'onboardingTermine': false,
      'templateCv': 'cartouche',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> majProfil(Json champs) => userDoc.set({...champs, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));

  Future<void> sauverListe(String champ, List<Json> valeurs) => majProfil({champ: valeurs});

  Future<String> sauverDoc(String collection, String id, Json data) async {
    final ref = id.isEmpty ? col(collection).doc() : col(collection).doc(id);
    await ref.set({...data, 'updatedAt': FieldValue.serverTimestamp()});
    await userDoc.set({'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    return ref.id;
  }

  Future<void> supprimerDoc(String collection, String id) async {
    await col(collection).doc(id).delete();
    await userDoc.set({'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  Future<void> restaurerDoc(String collection, String id, Json data) => col(collection).doc(id).set(data);

  Future<String> creerCandidature({
    required String entreprise,
    required String poste,
    required TypeContrat type,
    String lieu = '',
    String lien = '',
    String? rechercheId,
    Statut statut = Statut.aPostuler,
    DateTime? date,
    String notes = '',
  }) async {
    final maintenant = date ?? DateTime.now();
    final ref = col('candidatures').doc();
    await ref.set({
      'entreprise': entreprise,
      'poste': poste,
      'type': type.name,
      'lieu': lieu,
      'lien': lien,
      'rechercheId': rechercheId,
      'source': SourceCandidature.manuelle.name,
      'statut': statut.name,
      'notes': notes,
      'historique': [
        Evenement(id: newId(), statut: Statut.aPostuler, date: maintenant, creation: true).toJson(),
        if (statut != Statut.aPostuler) Evenement(id: newId(), statut: statut, date: maintenant).toJson(),
      ],
      'relanceLe': statut == Statut.envoyee ? Timestamp.fromDate(maintenant.add(const Duration(days: 7))) : null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> majCandidature(String id, Json champs) =>
      col('candidatures').doc(id).set({...champs, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));

  Future<void> changerStatut(Candidature c, Statut statut, {DateTime? date, String note = ''}) async {
    final d = date ?? DateTime.now();
    final evenements = [...c.historique, Evenement(id: newId(), statut: statut, date: d, note: note)]..sort((a, b) => a.date.compareTo(b.date));
    DateTime? relance = c.relanceLe;
    if (statut == Statut.envoyee) relance = d.add(const Duration(days: 7));
    if (statut == Statut.relancee) relance = d.add(const Duration(days: 10));
    if (statut.terminee || statut == Statut.entretien) relance = null;
    await majCandidature(c.id, {
      'statut': evenements.last.statut.name,
      'historique': evenements.map((e) => e.toJson()).toList(),
      'relanceLe': relance != null ? Timestamp.fromDate(relance) : null,
    });
  }

  Future<void> supprimerEvenement(Candidature c, String evenementId) async {
    final evenements = c.historique.where((e) => e.id != evenementId).toList();
    final statut = evenements.isEmpty ? Statut.aPostuler : evenements.last.statut;
    await majCandidature(c.id, {'statut': statut.name, 'historique': evenements.map((e) => e.toJson()).toList()});
  }

  Future<void> supprimerCandidature(String id) async {
    final docs = await documents(id).get();
    for (final d in docs.docs) {
      await d.reference.delete();
    }
    await col('candidatures').doc(id).delete();
  }

  Future<void> sauverCv(String candidatureId, CvContenu contenu) =>
      documents(candidatureId).doc('cv').set({...contenu.toJson(), 'modifieLe': FieldValue.serverTimestamp()});

  Future<void> sauverCvGeneral(CvContenu contenu) =>
      majProfil({'cvGeneral': {...contenu.toJson(), 'modifieLe': FieldValue.serverTimestamp()}, 'templateCv': contenu.templateId});

  Future<void> sauverLettre(String candidatureId, LettreMotivation lettre) =>
      documents(candidatureId).doc('lm').set({...lettre.toJson(), 'modifieLe': FieldValue.serverTimestamp()});

  Future<void> figerCv(String candidatureId, CvData cv) =>
      documents(candidatureId).doc('cv_envoye').set({...cv.toJson(), 'figeLe': FieldValue.serverTimestamp()});
}

/// Sépare « Prénom Nom » enregistré sur le compte d'authentification.
({String prenom, String nom}) identiteDepuis(String? displayName) {
  final parties = (displayName ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parties.isEmpty) return (prenom: '', nom: '');
  return (prenom: parties.first, nom: parties.skip(1).join(' '));
}
