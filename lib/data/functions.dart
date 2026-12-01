import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/bootstrap.dart';
import 'json.dart';
import 'models/candidature.dart';
import 'models/cfa.dart';

class ErreurJalon implements Exception {
  ErreurJalon(this.message);
  final String message;
  @override
  String toString() => message;
}

String messageErreur(Object e) {
  if (e is ErreurJalon) return e.message;
  if (e is FirebaseFunctionsException) {
    final m = e.message;
    switch (e.code) {
      case 'resource-exhausted':
        return m ?? 'Tu as atteint ta limite d\'analyses pour ce mois-ci.';
      case 'unauthenticated':
        return 'Ta session a expiré. Reconnecte-toi.';
      case 'invalid-argument':
      case 'failed-precondition':
      case 'not-found':
        return m ?? 'Données incomplètes.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Le service est surchargé. Réessaie dans une minute.';
      case 'internal':
      case 'unknown':
        return 'Le service d\'analyse ne répond pas. Réessaie dans un instant.';
      default:
        return m ?? 'Une erreur est survenue. Réessaie dans un instant.';
    }
  }
  return 'Une erreur est survenue. Vérifie ta connexion et réessaie.';
}

class ResultatGeneration {
  const ResultatGeneration({required this.candidatureId});
  final String candidatureId;
}

class PropositionDecoupage {
  const PropositionDecoupage({required this.missions, required this.realisations, required this.outils});
  final List<String> missions;
  final List<String> realisations;
  final List<String> outils;
}

class JalonFunctions {
  JalonFunctions(this._f);
  final FirebaseFunctions _f;

  Future<Json> _appel(String nom, Json data, {Duration timeout = const Duration(seconds: 120)}) async {
    final callable = _f.httpsCallable(nom, options: HttpsCallableOptions(timeout: timeout));
    final r = await callable.call<Object?>(data);
    final d = r.data;
    if (d is Map) return Map<String, dynamic>.from(d);
    return {};
  }

  Future<Analyse> analyserOffre({String texte = '', String lien = '', String? rechercheId}) async {
    final r = await _appel('analyserOffre', {'texte': texte, 'lien': lien, 'rechercheId': rechercheId});
    return Analyse.fromJson(r);
  }

  Future<ResultatGeneration> genererDocuments({required String analyseId, required String templateId, String? rechercheId}) async {
    final r = await _appel('genererDocuments', {'analyseId': analyseId, 'templateId': templateId, 'rechercheId': rechercheId}, timeout: const Duration(seconds: 180));
    return ResultatGeneration(candidatureId: str(r, 'candidatureId'));
  }

  Future<PropositionDecoupage> decouperExperience(String texte, {String poste = ''}) async {
    final r = await _appel('decouperExperience', {'texte': texte, 'poste': poste});
    return PropositionDecoupage(missions: strList(r, 'missions'), realisations: strList(r, 'realisations'), outils: strList(r, 'outils'));
  }

  Future<Json> importerCv(String pdfBase64) => _appel('importerCv', {'pdf': pdfBase64}, timeout: const Duration(seconds: 180));

  Future<Json> regenererLettre({required String candidatureId, String ton = 'standard', String longueur = 'standard'}) =>
      _appel('regenererLettre', {'candidatureId': candidatureId, 'ton': ton, 'longueur': longueur}, timeout: const Duration(seconds: 150));

  Future<void> supprimerCompte() async => _appel('supprimerCompte', {});

  Future<String> creerEspaceCfa({required String nom, String ville = ''}) async => str(await _appel('creerEspaceCfa', {'nom': nom, 'ville': ville}), 'cfaId');

  Future<String> creerCodeInvitation({required String cfaId, required String type, String? promoId, String role = 'charge'}) async =>
      str(await _appel('creerCodeInvitation', {'cfaId': cfaId, 'type': type, 'promoId': promoId, 'role': role}), 'code');

  Future<ApercuInvitation> apercuInvitation(String code) async => ApercuInvitation.fromJson(await _appel('apercuInvitation', {'code': code}));

  Future<String> rejoindreCfa(String code, {bool consentement = false}) async => str(await _appel('rejoindreCfa', {'code': code, 'consentement': consentement}), 'type');

  Future<void> quitterCfa() async => _appel('quitterCfa', {});

  Future<void> retirerMembre({required String cfaId, required String uid}) async => _appel('retirerMembre', {'cfaId': cfaId, 'uid': uid});
}

final functionsProvider = Provider<JalonFunctions>((_) => JalonFunctions(FirebaseFunctions.instanceFor(region: regionFunctions)));
