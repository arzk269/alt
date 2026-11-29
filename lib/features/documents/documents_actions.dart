import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/telechargement.dart';
import '../../data/models/cv.dart';
import '../../data/repository.dart';
import '../../ui/toast.dart';
import 'cv_builder.dart';
import 'pdf/cv_pdf.dart';
import 'pdf/lm_pdf.dart';
import '../../demo/demo.dart';

Future<Uint8List?> chargerPhoto(WidgetRef ref) async {
  final uid = ref.read(uidProvider);
  final profil = ref.read(profilProvider).valueOrNull;
  if (uid == null || profil?.photoUrl == null) return null;
  final enLigne = octetsDataUri(profil!.photoUrl);
  if (enLigne != null) return enLigne;
  try {
    return await FirebaseStorage.instance.ref('profils/$uid/photo').getData(6 * 1024 * 1024);
  } catch (_) {
    return null;
  }
}

Future<CvData?> cvCourant(WidgetRef ref, {String? candidatureId, CvContenu? contenu}) async {
  final donnees = ref.read(donneesProfilProvider).valueOrNull;
  if (donnees == null) return null;
  final c = contenu ?? (candidatureId != null ? ref.read(cvContenuProvider(candidatureId)).valueOrNull : null) ?? donnees.profil.cvGeneral ?? CvContenu(templateId: donnees.profil.templateCv);
  return construireCv(donnees, contenu: c);
}

Future<void> telechargerCv(WidgetRef ref, {String? candidatureId, CvContenu? contenu, String entreprise = '', CvData? fige}) async {
  try {
    final cv = fige ?? await cvCourant(ref, candidatureId: candidatureId, contenu: contenu);
    if (cv == null) return;
    final afficherPhoto = contenu?.afficherPhoto ?? (candidatureId != null ? ref.read(cvContenuProvider(candidatureId)).valueOrNull?.afficherPhoto : ref.read(profilProvider).valueOrNull?.cvGeneral?.afficherPhoto) ?? false;
    final photo = afficherPhoto ? await chargerPhoto(ref) : null;
    final octets = await genererCvPdf(cv, photo: photo);
    telechargerFichier(octets, nomFichierCv(cv.nom, entreprise), 'application/pdf');
  } catch (_) {
    toastErreur('Impossible de générer le PDF. Réessaie.');
  }
}

Future<void> telechargerLettre(WidgetRef ref, {required String candidatureId, required String entreprise, LettreMotivation? lettre}) async {
  try {
    final profil = ref.read(profilProvider).valueOrNull;
    final lm = lettre ?? ref.read(lettreProvider(candidatureId)).valueOrNull;
    if (profil == null || lm == null) return;
    final octets = await genererLmPdf(profil: profil, lettre: lm, entreprise: entreprise);
    final base = nomFichierCv(profil.nomComplet, entreprise).replaceFirst('CV_', 'Lettre_');
    telechargerFichier(octets, base, 'application/pdf');
  } catch (_) {
    toastErreur('Impossible de générer la lettre en PDF. Réessaie.');
  }
}

Future<void> figerCvEnvoye(WidgetRef ref, String candidatureId) async {
  final repo = ref.read(repositoryProvider);
  final contenu = ref.read(cvContenuProvider(candidatureId)).valueOrNull;
  if (repo == null || contenu == null) return;
  final cv = await cvCourant(ref, candidatureId: candidatureId, contenu: contenu);
  if (cv != null) await repo.figerCv(candidatureId, cv);
}
