// Rendu des écrans principaux en taille ordinateur, tablette et téléphone.
// Échoue sur tout débordement de mise en page ; les PNG servent à la revue visuelle.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jalon/data/models/candidature.dart';
import 'package:jalon/data/models/cv.dart';
import 'package:jalon/data/repository.dart';
import 'package:jalon/features/auth/auth_screens.dart';
import 'package:jalon/features/candidatures/candidature_screen.dart';
import 'package:jalon/features/candidatures/candidatures_screen.dart';
import 'package:jalon/features/candidatures/nouvelle_candidature_screen.dart';
import 'package:jalon/features/dashboard/dashboard_screen.dart';
import 'package:jalon/features/documents/editeur_cv_screen.dart';
import 'package:jalon/features/documents/editeur_lettre_screen.dart';
import 'package:jalon/features/onboarding/onboarding_screen.dart';
import 'package:jalon/features/profil/profil_screen.dart';
import 'package:jalon/features/settings/reglages_screen.dart';
import 'package:jalon/features/shell/app_shell.dart';
import 'package:jalon/ui/theme.dart';
import 'package:jalon/ui/toast.dart';

import 'fixtures.dart';

Future<void> _chargerPolices() async {
  final manifeste = json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifeste.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final asset in (f['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(asset['asset'] as String));
    }
    await loader.load();
  }
}

DateTime _jours(int n) => DateTime.now().subtract(Duration(days: n));

Map<String, dynamic> _ev(Statut s, int ilYa, {bool creation = false}) => {'id': '${s.name}$ilYa', 'statut': s.name, 'date': _jours(ilYa).toIso8601String(), 'creation': creation};

final _analyse = {
  'id': 'a1',
  'poste': 'Ingénieur calcul thermomécanique en alternance',
  'entreprise': 'Vectral Industries',
  'score': 78,
  'domaine': 'Calcul de structures',
  'notes': [
    {'critere': 'Compétences techniques', 'points': 32, 'max': 40, 'justification': 'Ansys Mechanical et MEF demandés, maîtrisés.'},
    {'critere': 'Formation', 'points': 18, 'max': 20, 'justification': 'Master mécanique adapté.'},
    {'critere': 'Expériences', 'points': 14, 'max': 20, 'justification': 'Un stage calcul pertinent.'},
    {'critere': 'Contrat', 'points': 8, 'max': 10, 'justification': 'Rythme compatible.'},
    {'critere': 'Localisation', 'points': 6, 'max': 10, 'justification': 'Toulouse, hors zone principale.'},
  ],
  'bloquants': [
    {'critere': 'Date de début', 'statut': 'compatible', 'detail': 'Septembre 2027, comme ta recherche.'},
    {'critere': 'Lieu', 'statut': 'aVerifier', 'detail': 'Toulouse, à confirmer avec ta zone.'},
  ],
  'competencesTrouvees': ['Ansys Mechanical', 'MEF', 'Python', 'RDM'],
  'competencesManquantes': ['Abaqus', 'Fatigue'],
  'pointsForts': ['Stage calcul avec automatisation Python', 'Projet poutre de pont roulant'],
  'infos': {'typeContrat': 'Alternance', 'duree': '24 mois', 'dateDebut': 'Septembre 2027', 'lieu': 'Toulouse', 'remuneration': 'Selon grille'},
};

List<Candidature> _candidatures() => [
      Candidature.fromJson('k8Qa1', {
        'entreprise': 'Vectral Industries',
        'poste': 'Ingénieur calcul thermomécanique',
        'type': 'alternance',
        'lieu': 'Toulouse',
        'lien': 'https://exemple.fr/offre',
        'statut': 'relancee',
        'historique': [_ev(Statut.aPostuler, 21, creation: true), _ev(Statut.envoyee, 19), _ev(Statut.relancee, 9)],
        'relanceLe': _jours(1).toIso8601String(),
        'analyse': _analyse,
        'aDesDocuments': true,
        'createdAt': _jours(21).toIso8601String(),
        'contact': {'nom': 'Claire Martin', 'email': 'recrutement@vectral.fr'},
      }),
      Candidature.fromJson('b2', {
        'entreprise': 'Hélios Énergie',
        'poste': 'Alternance bureau d\'études thermique',
        'type': 'alternance',
        'lieu': 'Lyon',
        'statut': 'entretien',
        'historique': [_ev(Statut.aPostuler, 14, creation: true), _ev(Statut.envoyee, 13), _ev(Statut.entretien, 3)],
        'analyse': {..._analyse, 'score': 64},
        'createdAt': _jours(14).toIso8601String(),
      }),
      Candidature.fromJson('c3', {
        'entreprise': 'Aérostructures Sud',
        'poste': 'Ingénieur simulation structures',
        'type': 'alternance',
        'statut': 'aPostuler',
        'historique': [_ev(Statut.aPostuler, 2, creation: true)],
        'analyse': {..._analyse, 'score': 46},
        'createdAt': _jours(2).toIso8601String(),
      }),
      Candidature.fromJson('d4', {
        'entreprise': 'Nordmeca',
        'poste': 'Alternance méthodes',
        'type': 'alternance',
        'statut': 'refusee',
        'historique': [_ev(Statut.aPostuler, 30, creation: true), _ev(Statut.envoyee, 29), _ev(Statut.refusee, 12)],
        'createdAt': _jours(30).toIso8601String(),
      }),
    ];

class _FauxFirestore extends Fake implements FirebaseFirestore {}

List<Override> _overrides() {
  final d = donneesDemo();
  final liste = _candidatures();
  return [
    utilisateurProvider.overrideWith((_) => Stream.value(null)),
    repositoryProvider.overrideWithValue(JalonRepository(_FauxFirestore(), 'demo')),
    profilProvider.overrideWith((_) => Stream.value(d.profil)),
    formationsProvider.overrideWith((_) => Stream.value(d.formations)),
    experiencesProvider.overrideWith((_) => Stream.value(d.experiences)),
    projetsProvider.overrideWith((_) => Stream.value(d.projets)),
    engagementsProvider.overrideWith((_) => Stream.value(d.engagements)),
    candidaturesProvider.overrideWith((_) => Stream.value(liste)),
    candidatureProvider.overrideWith((ref, id) => Stream.value(liste.where((c) => c.id == id).firstOrNull)),
    cvContenuProvider.overrideWith((ref, id) => Stream.value(null)),
    lettreProvider.overrideWith(
      (ref, id) => Stream.value(const LettreMotivation(
        objet: 'Candidature : alternance ingénieur calcul thermomécanique',
        destinataire: 'Madame, Monsieur,',
        texte: 'Votre offre d\'alternance en calcul thermomécanique chez Vectral Industries a retenu mon attention, car elle porte sur le dimensionnement de pièces soumises à des chargements combinés.\n\nPendant mon stage, j\'ai automatisé le post-traitement des résultats Ansys en Python, ce qui a réduit de 3 h à 20 min la production de chaque note de calcul.\n\nJe serais ravie d\'en discuter avec vous lors d\'un entretien.',
      )),
    ),
    cvEnvoyeProvider.overrideWith((ref, id) => Stream.value(null)),
    usageProvider.overrideWith((_) => Stream.value((analyses: 7, generations: 4, limite: 30))),
  ];
}

Widget _app(String chemin, Widget ecran, {bool shell = true}) {
  final router = GoRouter(
    initialLocation: chemin,
    routes: [
      if (shell)
        ShellRoute(builder: (c, s, child) => AppShell(child: child), routes: [GoRoute(path: chemin, builder: (_, _) => ecran)])
      else
        GoRoute(path: chemin, builder: (_, _) => ecran),
    ],
  );
  return ProviderScope(
    overrides: _overrides(),
    child: RepaintBoundary(
      key: const ValueKey('capture'),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: buildJalonTheme(),
        routerConfig: router,
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        builder: (context, child) => JToastHost(child: child ?? const SizedBox.shrink()),
      ),
    ),
  );
}

const _tailles = {'ordinateur': Size(1440, 900), 'tablette': Size(820, 1180), 'telephone': Size(390, 844)};

final _ecrans = <String, (String, Widget, bool)>{
  'connexion': ('/connexion', const ConnexionScreen(), false),
  'onboarding': ('/bienvenue', const OnboardingScreen(), false),
  'accueil': ('/accueil', const DashboardScreen(), true),
  'candidatures': ('/candidatures', const CandidaturesScreen(), true),
  'candidature': ('/candidatures/k8Qa1', const CandidatureScreen(id: 'k8Qa1'), true),
  'nouvelle': ('/candidatures/nouvelle', const NouvelleCandidatureScreen(), true),
  'profil': ('/profil', const ProfilScreen(), true),
  'reglages': ('/reglages', const ReglagesScreen(), true),
  'cv': ('/candidatures/k8Qa1/cv', const EditeurCvScreen(candidatureId: 'k8Qa1'), true),
  'lettre': ('/candidatures/k8Qa1/lettre', const EditeurLettreScreen(candidatureId: 'k8Qa1'), true),
};

void main() {
  setUpAll(_chargerPolices);

  for (final e in _ecrans.entries) {
    for (final t in _tailles.entries) {
      testWidgets('${e.key} ${t.key}', (tester) async {
        final (chemin, ecran, shell) = e.value;
        final hauteur = t.key == 'telephone' ? 2400.0 : 1800.0;
        tester.view.physicalSize = Size(t.value.width, hauteur);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_app(chemin, ecran, shell: shell));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }

        final dossier = Directory('build/ecrans')..createSync(recursive: true);
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('capture')));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${dossier.path}/${e.key}_${t.key}.png').writeAsBytesSync(png!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
