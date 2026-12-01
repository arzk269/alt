import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/functions.dart';
import '../data/json.dart';
import '../data/models/candidature.dart';
import '../data/models/cv.dart';
import '../data/models/profil.dart';
import '../data/repository.dart';
import 'donnees_demo.dart';

/// Version de démonstration : aucune connexion à Firebase, données fictives
/// gardées en mémoire le temps de la visite. Activée par --dart-define=DEMO=true.
const modeDemo = bool.fromEnvironment('DEMO');

/// En démo, la « connexion » est un simple interrupteur.
final demoConnecte = ValueNotifier<bool>(false);

class _Stockage {
  Json profil = {};
  final collections = <String, Map<String, Json>>{
    'formations': {},
    'experiences': {},
    'projets': {},
    'engagements': {},
    'candidatures': {},
  };
  final documents = <String, Map<String, Json>>{};
  final analyses = <String, Json>{};
  int nbAnalyses = 7;
  int nbGenerations = 4;

  final _changements = StreamController<void>.broadcast();
  void changer() => _changements.add(null);

  Stream<T> suivre<T>(T Function() lire) {
    StreamSubscription<void>? abonnement;
    late final StreamController<T> sortie;
    sortie = StreamController<T>(
      onListen: () {
        sortie.add(lire());
        abonnement = _changements.stream.listen((_) => sortie.add(lire()));
      },
      onCancel: () => abonnement?.cancel(),
    );
    return sortie.stream;
  }
}

final _s = _Stockage();

Future<void> preparerDemo() async {
  final d = donneesDemo();
  final photo = await rootBundle.load('assets/demo/photo.jpg');
  _s.profil = {
    ...d.profil.toJson(),
    'onboardingTermine': true,
    'photoUrl': 'data:image/jpeg;base64,${base64Encode(photo.buffer.asUint8List())}',
  };
  for (final f in d.formations) {
    _s.collections['formations']![f.id] = f.toJson();
  }
  for (final e in d.experiences) {
    _s.collections['experiences']![e.id] = e.toJson();
  }
  for (final p in d.projets) {
    _s.collections['projets']![p.id] = p.toJson();
  }
  for (final e in d.engagements) {
    _s.collections['engagements']![e.id] = e.toJson();
  }
  for (final (id, m) in candidaturesDemo()) {
    _s.collections['candidatures']![id] = m;
  }
  _s.documents['k8Qa1'] = {
    'cv': {...const CvContenu(templateId: 'cartouche', titre: 'Alternance ingénieur calcul thermomécanique').toJson(), 'modifieLe': DateTime.now().subtract(const Duration(days: 19))},
    'lm': {..._lettre('Vectral Industries', 'ingénieur calcul thermomécanique').toJson(), 'modifieLe': DateTime.now().subtract(const Duration(days: 19))},
  };
}

LettreMotivation _lettre(String entreprise, String poste, {String ton = 'standard'}) {
  final ouverture = switch (ton) {
    'direct' => 'Je postule à votre offre d\'alternance $poste chez $entreprise : le calcul thermomécanique est exactement ce que je pratique depuis deux ans.',
    'chaleureux' => 'C\'est avec un réel enthousiasme que j\'ai découvert votre offre d\'alternance $poste chez $entreprise, tant elle rejoint ce que j\'aime faire au quotidien.',
    _ => 'Votre offre d\'alternance $poste chez $entreprise a retenu mon attention, car elle porte sur le dimensionnement de pièces soumises à des chargements thermiques et mécaniques combinés.',
  };
  return LettreMotivation(
    objet: 'Candidature : alternance $poste',
    destinataire: 'Madame, Monsieur,',
    texte: '$ouverture\n\n'
        'Pendant mon stage chez Vectral Industries, j\'ai modélisé sous Ansys Mechanical un support moteur en aluminium soumis à des gradients thermiques, puis automatisé en Python le post-traitement des résultats. La production de chaque note de calcul est passée de trois heures à vingt minutes, et la méthode est aujourd\'hui reprise par le bureau d\'études.\n\n'
        'En master Mécanique et Énergétique à Sorbonne Université, je suis des modules d\'éléments finis, de transferts thermiques et de vibrations. Mon projet de poutre de pont roulant m\'a appris à confronter un calcul analytique à une simulation, avec un écart final inférieur à 4 %.\n\n'
        'Je serais heureuse de vous présenter ces travaux lors d\'un entretien et de voir comment je peux contribuer à vos études dès septembre 2027.',
  );
}

Json _sansFieldValue(Json m) => {for (final e in m.entries) e.key: e.value is FieldValue ? DateTime.now() : e.value};

class _SansFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError('Firestore indisponible en démo');
}

class DemoRepository extends JalonRepository {
  DemoRepository() : super(_SansFirestore(), 'demo');

  @override
  Stream<Json?> suivreProfil() => _s.suivre(() => Json.of(_s.profil));
  @override
  Stream<List<(String, Json)>> suivreCollection(String nom) => _s.suivre(() => [for (final e in (_s.collections[nom] ?? {}).entries) (e.key, Json.of(e.value))]);
  @override
  Stream<Json?> suivreCandidature(String id) => _s.suivre(() => _s.collections['candidatures']![id]);
  @override
  Stream<Json?> suivreDocument(String candidatureId, String nom) => _s.suivre(() => _s.documents[candidatureId]?[nom]);
  @override
  Stream<Json> suivreUsage() {
    final mois = DateTime.now();
    final cle = '${mois.year}-${mois.month.toString().padLeft(2, '0')}';
    return _s.suivre(() => {'mois': cle, 'analyses': _s.nbAnalyses, 'generations': _s.nbGenerations, 'limite': 30});
  }

  @override
  Future<void> creerProfilSiAbsent({required String email, String prenom = '', String nom = '', String? typeCompte}) async {}

  @override
  Future<void> majProfil(Json champs) async {
    _s.profil = {..._s.profil, ..._sansFieldValue(champs)};
    _s.changer();
  }

  @override
  Future<String> sauverDoc(String collection, String id, Json data) async {
    final cle = id.isEmpty ? newId() : id;
    _s.collections[collection]![cle] = _sansFieldValue(data);
    _s.changer();
    return cle;
  }

  @override
  Future<void> supprimerDoc(String collection, String id) async {
    _s.collections[collection]!.remove(id);
    _s.changer();
  }

  @override
  Future<void> restaurerDoc(String collection, String id, Json data) => sauverDoc(collection, id, data);

  @override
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
    final id = newId();
    _s.collections['candidatures']![id] = {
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
      'relanceLe': statut == Statut.envoyee ? maintenant.add(const Duration(days: 7)) : null,
      'createdAt': maintenant,
      'updatedAt': maintenant,
    };
    _s.changer();
    return id;
  }

  @override
  Future<void> majCandidature(String id, Json champs) async {
    final actuel = _s.collections['candidatures']![id];
    if (actuel == null) return;
    _s.collections['candidatures']![id] = {...actuel, ..._sansFieldValue(champs), 'updatedAt': DateTime.now()};
    _s.changer();
  }

  @override
  Future<void> supprimerCandidature(String id) async {
    _s.collections['candidatures']!.remove(id);
    _s.documents.remove(id);
    _s.changer();
  }

  void _document(String candidatureId, String nom, Json data) {
    (_s.documents[candidatureId] ??= {})[nom] = {...data, 'modifieLe': DateTime.now()};
    _s.changer();
  }

  @override
  Future<void> sauverCv(String candidatureId, CvContenu contenu) async => _document(candidatureId, 'cv', contenu.toJson());
  @override
  Future<void> sauverCvGeneral(CvContenu contenu) => majProfil({'cvGeneral': {...contenu.toJson(), 'modifieLe': DateTime.now()}, 'templateCv': contenu.templateId});
  @override
  Future<void> sauverLettre(String candidatureId, LettreMotivation lettre) async => _document(candidatureId, 'lm', lettre.toJson());
  @override
  Future<void> figerCv(String candidatureId, CvData cv) async => _document(candidatureId, 'cv_envoye', cv.toJson());

  @override
  Future<Json> exporter() async => {
        'exporteLe': DateTime.now().toIso8601String(),
        'profil': {..._s.profil, 'photoUrl': null},
        ..._s.collections.map((k, v) => MapEntry(k, [for (final e in v.entries) {'id': e.key, ...e.value}])),
      }.map((k, v) => MapEntry(k, jsonDecode(jsonEncode(v, toEncodable: (o) => o is DateTime ? o.toIso8601String() : (o is Timestamp ? o.toDate().toIso8601String() : '$o')))));
}

class DemoFunctions implements JalonFunctions {
  static const _entreprises = ['Hélia Propulsion', 'Thermocad Ingénierie', 'Nord Structures', 'Arvalis Énergie'];
  int _n = 0;

  @override
  Future<Analyse> analyserOffre({String texte = '', String lien = '', String? rechercheId}) async {
    await Future<void>.delayed(const Duration(seconds: 7));
    final entreprise = _entreprises[_n++ % _entreprises.length];
    final id = newId();
    final m = {
      ...analyseDemo,
      'id': id,
      'entreprise': entreprise,
      'score': [82, 71, 58, 88][_n % 4],
      'lien': lien,
      'texteOffre': texte,
    };
    _s.analyses[id] = m;
    _s.nbAnalyses++;
    _s.changer();
    return Analyse.fromJson(m);
  }

  @override
  Future<ResultatGeneration> genererDocuments({required String analyseId, required String templateId, String? rechercheId}) async {
    await Future<void>.delayed(const Duration(seconds: 10));
    final a = _s.analyses[analyseId] ?? analyseDemo;
    final id = newId();
    final maintenant = DateTime.now();
    _s.collections['candidatures']![id] = {
      'entreprise': a['entreprise'],
      'poste': a['poste'],
      'type': 'alternance',
      'lieu': (a['infos'] as Map?)?['lieu'] ?? '',
      'lien': a['lien'] ?? '',
      'source': SourceCandidature.analyse.name,
      'statut': Statut.aPostuler.name,
      'analyse': a,
      'aDesDocuments': true,
      'historique': [Evenement(id: newId(), statut: Statut.aPostuler, date: maintenant, creation: true).toJson()],
      'createdAt': maintenant,
      'updatedAt': maintenant,
    };
    _s.documents[id] = {
      'cv': {...CvContenu(templateId: templateId, titre: 'Alternance ${a['poste']}').toJson(), 'modifieLe': maintenant},
      'lm': {..._lettre('${a['entreprise']}', 'ingénieur calcul thermomécanique').toJson(), 'modifieLe': maintenant},
    };
    _s.nbGenerations++;
    _s.changer();
    return ResultatGeneration(candidatureId: id);
  }

  @override
  Future<Json> regenererLettre({required String candidatureId, String ton = 'standard', String longueur = 'standard'}) async {
    await Future<void>.delayed(const Duration(seconds: 5));
    final c = _s.collections['candidatures']![candidatureId];
    final lettre = _lettre('${c?['entreprise'] ?? 'votre entreprise'}', 'ingénieur calcul thermomécanique', ton: ton).toJson();
    (_s.documents[candidatureId] ??= {})['lm'] = {...lettre, 'modifieLe': DateTime.now()};
    _s.changer();
    return lettre;
  }

  @override
  Future<PropositionDecoupage> decouperExperience(String texte, {String poste = ''}) async {
    await Future<void>.delayed(const Duration(seconds: 3));
    final phrases = texte.split(RegExp(r'(?<=[.!?])\s+|\n+')).map((s) => s.trim()).where((s) => s.length > 3).toList();
    final chiffrees = phrases.where((s) => RegExp(r'\d').hasMatch(s)).toList();
    return PropositionDecoupage(
      missions: phrases.where((s) => !chiffrees.contains(s)).toList(),
      realisations: chiffrees,
      outils: [for (final o in ['Ansys', 'Python', 'SolidWorks', 'CATIA', 'MATLAB', 'Excel']) if (texte.toLowerCase().contains(o.toLowerCase())) o],
    );
  }

  @override
  Future<Json> importerCv(String pdfBase64) async => throw ErreurJalon('L\'import de CV n\'est pas disponible dans la démo.');

  @override
  Future<void> supprimerCompte() async => throw ErreurJalon('La suppression de compte est désactivée dans la démo.');

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError('Indisponible en démo');
}

List<Override> overridesDemo() => [
      utilisateurProvider.overrideWith((_) => Stream.value(null)),
      uidProvider.overrideWithValue('demo'),
      repositoryProvider.overrideWithValue(DemoRepository()),
      functionsProvider.overrideWithValue(DemoFunctions()),
    ];

/// Photo du profil quand elle est stockée en ligne de données (démo).
Uint8List? octetsDataUri(String? url) => url != null && url.startsWith('data:') ? UriData.parse(url).contentAsBytes() : null;
