// Rendu des écrans principaux en taille ordinateur, tablette et téléphone.
// Échoue sur tout débordement de mise en page ; les PNG servent à la revue visuelle.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jalon/data/cfa_repository.dart';
import 'package:jalon/data/functions.dart';
import 'package:jalon/data/models/candidature.dart';
import 'package:jalon/data/models/cfa.dart';
import 'package:jalon/data/models/cv.dart';
import 'package:jalon/data/models/profil.dart';
import 'package:jalon/ui/icons.dart';
import 'package:jalon/data/repository.dart';
import 'package:jalon/features/auth/auth_screens.dart';
import 'package:jalon/features/candidatures/candidature_screen.dart';
import 'package:jalon/features/cfa/annonces_screen.dart';
import 'package:jalon/features/cfa/apprenti_screen.dart';
import 'package:jalon/features/cfa/cfa_shell.dart';
import 'package:jalon/features/cfa/creer_espace_screen.dart';
import 'package:jalon/features/cfa/equipe_screen.dart';
import 'package:jalon/features/cfa/offres_screen.dart';
import 'package:jalon/features/cfa/promos_screen.dart';
import 'package:jalon/features/cfa/rejoindre_screen.dart';
import 'package:jalon/features/cfa/reglages_cfa_screen.dart';
import 'package:jalon/features/cfa/tableau_screen.dart';
import 'package:jalon/features/mon_cfa/mon_cfa_screen.dart';
import 'package:jalon/features/candidatures/candidatures_screen.dart';
import 'package:jalon/features/candidatures/nouvelle_candidature_screen.dart';
import 'package:jalon/features/dashboard/dashboard_screen.dart';
import 'package:jalon/features/documents/apercu_pdf.dart';
import 'package:jalon/features/documents/cv_builder.dart';
import 'package:jalon/features/documents/editeur_cv_screen.dart';
import 'package:jalon/features/documents/editeur_lettre_screen.dart';
import 'package:jalon/features/documents/pdf/cv_pdf.dart';
import 'package:jalon/features/documents/pdf/lm_pdf.dart';
import 'package:jalon/features/onboarding/onboarding_screen.dart';
import 'package:jalon/features/profil/profil_screen.dart';
import 'package:jalon/features/settings/reglages_screen.dart';
import 'package:jalon/features/shell/app_shell.dart';
import 'package:jalon/ui/theme.dart';
import 'package:jalon/ui/toast.dart';

import 'fixtures.dart';
import 'fixtures_cfa.dart';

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

class _FauxFirestore extends Fake implements FirebaseFirestore {}

class _FauxFunctions extends Fake implements JalonFunctions {
  @override
  Future<ApercuInvitation> apercuInvitation(String code) async => ApercuInvitation(code: code, cfaNom: 'CFA Industrie Île-de-France', promoNom: 'BTS CPI 2026-2028', type: 'apprenti');
}

List<Candidature> _candidatures() => [for (final (id, m) in candidaturesDemo()) Candidature.fromJson(id, m)];

List<Override> _overrides({DonneesProfil? donnees, List<Candidature>? candidatures}) {
  final d = donnees ?? donneesDemo();
  final liste = candidatures ?? _candidatures();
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

DonneesProfil _donnees(Profil p) => DonneesProfil(profil: p, formations: const [], experiences: const [], projets: const [], engagements: const []);

/// Espace équipe d'un CFA : chargé de relations entreprises par défaut, administrateur sur demande.
List<Override> _overridesCfa({bool admin = false, List<ApprentiSuivi>? apprentis}) {
  final liste = apprentis ?? apprentisDemo;
  return [
    ..._overrides(donnees: _donnees(admin ? profilAdminDemo() : profilEquipeDemo())),
    cfaRepositoryProvider.overrideWithValue(CfaRepository(_FauxFirestore(), admin ? 'admin-1' : moiDemo)),
    espaceCfaProvider.overrideWith((_) => Stream.value(espaceDemo)),
    membresProvider.overrideWith((_) => Stream.value(membresDemo)),
    promosProvider.overrideWith((_) => Stream.value(promosDemo)),
    apprentisSuivisProvider.overrideWith((_) => Stream.value(liste)),
    invitesProvider.overrideWith((_) => Stream.value(invitesDemo)),
    annoncesEquipeProvider.overrideWith((_) => Stream.value(annoncesDemo)),
    offresEquipeProvider.overrideWith((_) => Stream.value(offresDemo)),
    filsProvider.overrideWith((_) => Stream.value(filsDemo)),
    suiviProvider.overrideWith((ref, uid) => Stream.value(liste.where((a) => a.uid == uid).firstOrNull)),
    candidaturesSuiviesProvider.overrideWith((ref, uid) => Stream.value(candidaturesSuiviesDemo)),
    notesProvider.overrideWith((ref, uid) => Stream.value(notesDemo)),
    messagesProvider.overrideWith((ref, uid) => Stream.value(messagesDemo)),
    functionsProvider.overrideWithValue(_FauxFunctions()),
  ];
}

/// Apprenti rattaché à son CFA.
List<Override> _overridesApprenti() {
  final p = donneesDemo().profil;
  final profil = Profil(uid: p.uid, prenom: p.prenom, nom: p.nom, emailCompte: p.emailCompte, titre: p.titre, onboardingTermine: true, cfa: rattachementDemo());
  final d = donneesDemo();
  return [
    ..._overrides(donnees: DonneesProfil(profil: profil, formations: d.formations, experiences: d.experiences, projets: d.projets, engagements: d.engagements)),
    cfaRepositoryProvider.overrideWithValue(CfaRepository(_FauxFirestore(), p.uid)),
    annoncesApprentiProvider.overrideWith((_) => Stream.value(annoncesDemo)),
    annoncesLuesProvider.overrideWith((_) => Stream.value({'an2'})),
    offresRecuesProvider.overrideWith((_) => Stream.value(offresDemo)),
    nonLusApprentiProvider.overrideWith((_) => Stream.value(1)),
    messagesProvider.overrideWith((ref, uid) => Stream.value(messagesDemo)),
    remarquesCandidatureProvider.overrideWith((ref, id) => Stream.value([messagesDemo.first])),
  ];
}

Widget _app(String chemin, Widget ecran, {bool shell = true, bool cfa = false, List<Override>? overrides}) {
  final router = GoRouter(
    initialLocation: chemin,
    routes: [
      if (shell)
        ShellRoute(
          builder: (c, s, child) => cfa ? CfaShell(child: child) : AppShell(child: child),
          routes: [GoRoute(path: Uri.parse(chemin).path, builder: (_, _) => ecran)],
        )
      else
        GoRoute(path: Uri.parse(chemin).path, builder: (_, _) => ecran),
    ],
  );
  return ProviderScope(
    overrides: overrides ?? _overrides(),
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


const _tailles = {
  'ordinateur': Size(1440, 900),
  'tablette': Size(820, 1180),
  'telephone': Size(390, 844),
  'l599': Size(599, 900),
  'l600': Size(600, 900),
  'l1023': Size(1023, 800),
  'l1024': Size(1024, 800),
  'paysage': Size(844, 390),
};

const _base = ['ordinateur', 'tablette', 'telephone'];
const _limites = ['l599', 'l600', 'l1023', 'l1024'];

class _Scenario {
  const _Scenario(this.nom, this.chemin, this.ecran, {this.shell = true, this.cfa = false, this.tailles = _base, this.action, this.overrides, this.pleineHauteur = true, this.apercu});
  final String nom;
  final String chemin;
  final Widget ecran;
  final bool shell;
  final bool cfa;
  final List<String> tailles;
  final Future<void> Function(WidgetTester t)? action;
  final List<Override> Function()? overrides;
  final bool pleineHauteur;
  final String? apercu;
}

Future<void> _taper(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump(const Duration(milliseconds: 50));
  await t.tap(f, warnIfMissed: false);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> Function(WidgetTester) _crayon(int i) => (t) => _taper(t, find.byIcon(JIcons.modifier).at(i));
Future<void> Function(WidgetTester) _texte(String s) => (t) => _taper(t, find.text(s).first);

const _long = 'Société Européenne de Construction Aéronautique et Spatiale du Grand Sud-Ouest';

List<Candidature> _candidaturesLongues() => [
      for (final (id, m) in candidaturesDemo())
        Candidature.fromJson(id, {
          ...m,
          'entreprise': _long,
          'poste': 'Alternance ingénieur calcul de structures composites et thermomécanique des assemblages boulonnés',
          if (m['analyse'] != null) 'analyse': {...(m['analyse'] as Map<String, dynamic>), 'entreprise': _long},
        }),
    ];

DonneesProfil _profilVide() => DonneesProfil(
      profil: const Profil(uid: 'demo', prenom: 'Lucas', nom: 'Morel', emailCompte: 'lucas@exemple.fr'),
      formations: const [],
      experiences: const [],
      projets: const [],
      engagements: const [],
    );

final _scenarios = <_Scenario>[
  const _Scenario('connexion', '/connexion', ConnexionScreen(), shell: false, tailles: [..._base, ..._limites, 'paysage']),
  const _Scenario('inscription', '/inscription', InscriptionScreen(), shell: false),
  const _Scenario('mot_de_passe', '/mot-de-passe-oublie', MotDePasseOublieScreen(), shell: false),
  const _Scenario('onboarding', '/bienvenue', OnboardingScreen(), shell: false, tailles: [..._base, 'paysage']),
  const _Scenario('accueil', '/accueil', DashboardScreen(), tailles: [..._base, ..._limites, 'paysage']),
  const _Scenario('candidatures', '/candidatures', CandidaturesScreen(), tailles: [..._base, ..._limites]),
  const _Scenario('candidature', '/candidatures/k8Qa1', CandidatureScreen(id: 'k8Qa1'), tailles: [..._base, ..._limites, 'paysage']),
  const _Scenario('nouvelle', '/candidatures/nouvelle', NouvelleCandidatureScreen(), tailles: [..._base, ..._limites]),
  _Scenario('nouvelle_analyse', '/candidatures/nouvelle', NouvelleCandidatureScreen(analyseInitiale: Analyse.fromJson(analyseDemo)), tailles: [..._base, 'l600']),
  const _Scenario('profil', '/profil', ProfilScreen(), tailles: [..._base, ..._limites]),
  const _Scenario('reglages', '/reglages', ReglagesScreen()),
  const _Scenario('cv', '/candidatures/k8Qa1/cv', EditeurCvScreen(candidatureId: 'k8Qa1'), tailles: [..._base, ..._limites], apercu: 'cv'),
  const _Scenario('cv_general', '/cv', EditeurCvScreen(candidatureId: null), apercu: 'cv'),
  _Scenario('cv_mise_en_page', '/cv', const EditeurCvScreen(candidatureId: null), apercu: 'cv', action: _texte('Mise en page')),
  _Scenario('cv_competences', '/cv', const EditeurCvScreen(candidatureId: null), apercu: 'cv', action: _texte('Compétences')),
  _Scenario('cv_points', '/cv', const EditeurCvScreen(candidatureId: null), apercu: 'cv', action: (t) => _taper(t, find.byTooltip('Modifier les points').first)),
  const _Scenario('lettre', '/candidatures/k8Qa1/lettre', EditeurLettreScreen(candidatureId: 'k8Qa1'), tailles: [..._base, ..._limites], apercu: 'lm'),
  // États vides et textes longs.
  _Scenario('accueil_vide', '/accueil', const DashboardScreen(), overrides: () => _overrides(donnees: _profilVide(), candidatures: const [])),
  _Scenario('candidatures_vide', '/candidatures', const CandidaturesScreen(), overrides: () => _overrides(donnees: _profilVide(), candidatures: const [])),
  _Scenario('profil_vide', '/profil', const ProfilScreen(), overrides: () => _overrides(donnees: _profilVide(), candidatures: const [])),
  _Scenario('candidatures_longues', '/candidatures', const CandidaturesScreen(), tailles: [..._base, 'l1024'], overrides: () => _overrides(candidatures: _candidaturesLongues())),
  _Scenario('candidature_longue', '/candidatures/k8Qa1', const CandidatureScreen(id: 'k8Qa1'), overrides: () => _overrides(candidatures: _candidaturesLongues())),
  _Scenario('accueil_long', '/accueil', const DashboardScreen(), tailles: ['ordinateur', 'telephone'], overrides: () => _overrides(candidatures: _candidaturesLongues())),
  // Modales, menus et confirmations, à la vraie hauteur d'écran.
  for (final i in [0, 1, 3, 5, 6, 7])
    _Scenario('modale_profil_$i', '/profil', const ProfilScreen(), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: _crayon(i)),
  _Scenario('popover_mois', '/profil', const ProfilScreen(), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: (t) async {
    await _crayon(0)(t);
    await _taper(t, find.byIcon(JIcons.calendrier).first);
  }),
  _Scenario('select_modale', '/profil', const ProfilScreen(), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: (t) async {
    await _crayon(3)(t);
    await _taper(t, find.byIcon(JIcons.basculeBas).last);
  }),
  _Scenario('modale_ajout', '/candidatures', const CandidaturesScreen(), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: _texte('Ajouter manuellement')),
  _Scenario('modale_infos', '/candidatures/k8Qa1', const CandidatureScreen(id: 'k8Qa1'), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: (t) => _taper(t, find.byTooltip('Modifier').first)),
  _Scenario('menu_statut', '/candidatures/k8Qa1', const CandidatureScreen(id: 'k8Qa1'), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: _texte('Autre statut')),
  _Scenario('modale_supprimer', '/candidatures/k8Qa1', const CandidatureScreen(id: 'k8Qa1'), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: (t) async {
    await _taper(t, find.byTooltip('Plus d\'actions'));
    await _taper(t, find.text('Supprimer la candidature'));
  }),
  _Scenario('menu_tri', '/candidatures', const CandidaturesScreen(), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: _texte('Activité récente')),
  _Scenario('modale_compte', '/reglages', const ReglagesScreen(), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, action: _texte('Supprimer')),
  _Scenario('modale_reecrire', '/candidatures/k8Qa1/lettre', const EditeurLettreScreen(candidatureId: 'k8Qa1'), tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, apercu: 'lm', action: _texte('Réécrire')),
  _Scenario('onboarding_recherche', '/bienvenue', const OnboardingScreen(), shell: false, tailles: const ['ordinateur', 'telephone'], action: (t) async {
    final etat = t.state<State>(find.byType(OnboardingScreen));
    // Passe à l'étape 2 sans écriture distante.
    (etat as dynamic).allerEtape(1);
    await t.pump(const Duration(milliseconds: 400));
  }),
  // Espace CFA.
  _Scenario('cfa_tableau', '/cfa', const TableauCfaScreen(), cfa: true, tailles: [..._base, ..._limites, 'paysage'], overrides: _overridesCfa),
  _Scenario('cfa_tableau_vide', '/cfa', const TableauCfaScreen(), cfa: true, overrides: () => _overridesCfa(admin: true, apprentis: const [])),
  _Scenario('cfa_filtre', '/cfa', const TableauCfaScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], overrides: _overridesCfa, action: _texte('En entretien')),
  _Scenario('cfa_panneau', '/cfa', const TableauCfaScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: _overridesCfa, action: (t) => _taper(t, find.byTooltip('Voir les candidatures').first)),
  _Scenario('cfa_export', '/cfa', const TableauCfaScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: _overridesCfa, action: _texte('Exporter')),
  _Scenario('cfa_modale_annonce', '/cfa', const TableauCfaScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: _overridesCfa, action: _texte('Annonce')),
  _Scenario('cfa_apprenti', '/cfa/apprentis/a3', const ApprentiCfaScreen(uid: 'a3'), cfa: true, tailles: [..._base, ..._limites], overrides: _overridesCfa),
  _Scenario('cfa_apprenti_echanges', '/cfa/apprentis/a3', const ApprentiCfaScreen(uid: 'a3'), cfa: true, overrides: _overridesCfa, action: (t) => _taper(t, find.text('Échanges').first)),
  _Scenario('cfa_apprenti_notes', '/cfa/apprentis/a3', const ApprentiCfaScreen(uid: 'a3'), cfa: true, overrides: _overridesCfa, action: _texte('Notes internes')),
  _Scenario('cfa_apprenti_long', '/cfa/apprentis/a5', const ApprentiCfaScreen(uid: 'a5'), cfa: true, tailles: const ['ordinateur', 'telephone'], overrides: _overridesCfa),
  _Scenario('cfa_promos', '/cfa/promos', const PromosScreen(), cfa: true, tailles: [..._base, ..._limites], overrides: () => _overridesCfa(admin: true)),
  _Scenario('cfa_modale_promo', '/cfa/promos', const PromosScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: () => _overridesCfa(admin: true), action: _texte('Nouvelle promo')),
  _Scenario('cfa_modale_invitation', '/cfa/promos', const PromosScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: () => _overridesCfa(admin: true), action: _texte('Inviter par email')),
  _Scenario('cfa_messages', '/cfa/messages', const AnnoncesScreen(), cfa: true, tailles: [..._base, 'l1024'], overrides: _overridesCfa, action: (t) async {
    if (find.text('Léa Fontaine').evaluate().isNotEmpty) await _taper(t, find.text('Léa Fontaine').first);
  }),
  _Scenario('cfa_annonces', '/cfa/messages', const AnnoncesScreen(), cfa: true, overrides: _overridesCfa, action: _texte('Annonces')),
  _Scenario('cfa_offres', '/cfa/offres', const OffresCfaScreen(), cfa: true, overrides: _overridesCfa),
  _Scenario('cfa_modale_offre', '/cfa/offres', const OffresCfaScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: _overridesCfa, action: (t) => _taper(t, find.text('Partager une offre').last)),
  _Scenario('cfa_equipe', '/cfa/equipe', const EquipeScreen(), cfa: true, tailles: [..._base, 'l600'], overrides: () => _overridesCfa(admin: true)),
  _Scenario('cfa_equipe_charge', '/cfa/equipe', const EquipeScreen(), cfa: true, tailles: const ['telephone'], overrides: _overridesCfa),
  _Scenario('cfa_modale_membre', '/cfa/equipe', const EquipeScreen(), cfa: true, tailles: const ['ordinateur', 'telephone'], pleineHauteur: false, overrides: () => _overridesCfa(admin: true), action: _texte('Inviter un membre')),
  _Scenario('cfa_reglages', '/cfa/reglages', const ReglagesCfaScreen(), cfa: true, overrides: () => _overridesCfa(admin: true)),
  _Scenario('cfa_creer', '/cfa/creer', const CreerEspaceScreen(), shell: false, overrides: () => _overrides(donnees: _donnees(const Profil(uid: 'x', prenom: 'Nadia', typeCompte: 'cfa')))),
  _Scenario('rejoindre', '/rejoindre/K7MPX2QA', const RejoindreScreen(code: 'K7MPX2QA'), shell: false, tailles: [..._base, 'paysage'], overrides: _overridesCfa),
  // Côté apprenti rattaché.
  _Scenario('mon_cfa', '/mon-cfa', const MonCfaScreen(), tailles: [..._base, ..._limites], overrides: _overridesApprenti),
  _Scenario('mon_cfa_offres', '/mon-cfa', const MonCfaScreen(), tailles: const ['telephone'], overrides: _overridesApprenti, action: _texte('Offres')),
  _Scenario('accueil_cfa', '/accueil', const DashboardScreen(), tailles: const ['ordinateur', 'telephone'], overrides: _overridesApprenti),
  _Scenario('candidature_cfa', '/candidatures/k8Qa1', const CandidatureScreen(id: 'k8Qa1'), tailles: const ['ordinateur', 'telephone'], overrides: _overridesApprenti),
  _Scenario('reglages_cfa_apprenti', '/reglages', const ReglagesScreen(), tailles: const ['ordinateur', 'telephone'], overrides: _overridesApprenti),
  _Scenario('nouvelle_offre_cfa', '/candidatures/nouvelle?offre=o1', const NouvelleCandidatureScreen(offreId: 'o1'), tailles: const ['ordinateur', 'telephone'], overrides: _overridesApprenti),
];

final _apercus = <String, List<Uint8List>>{};

Future<List<Uint8List>> _rasteriser(Uint8List pdf) async {
  final dir = await Directory.systemTemp.createTemp('apercu');
  final f = File('${dir.path}/doc.pdf')..writeAsBytesSync(pdf);
  final r = await Process.run('pdftoppm', ['-png', '-r', '110', f.path, '${dir.path}/p']);
  if (r.exitCode != 0) return [];
  final pages = dir.listSync().whereType<File>().where((x) => x.path.endsWith('.png')).toList()..sort((a, b) => a.path.compareTo(b.path));
  return pages.map((x) => x.readAsBytesSync()).toList();
}

void main() {
  setUpAll(() async {
    await _chargerPolices();
    final d = donneesDemo();
    try {
      _apercus['cv'] = await _rasteriser(await genererCvPdf(construireCv(d, templateId: 'cartouche')));
      _apercus['lm'] = await _rasteriser(await genererLmPdf(profil: d.profil, lettre: const LettreMotivation(objet: 'Candidature', destinataire: 'Madame, Monsieur,', texte: 'Texte de démonstration.'), entreprise: 'Vectral Industries'));
    } catch (_) {
      _apercus['cv'] = const [];
      _apercus['lm'] = const [];
    }
  });

  for (final sc in _scenarios) {
    for (final nomTaille in sc.tailles) {
      testWidgets('${sc.nom} $nomTaille', (tester) async {
        final taille = _tailles[nomTaille]!;
        final hauteur = sc.pleineHauteur && nomTaille != 'paysage' ? (taille.width < 600 ? 2400.0 : 1800.0) : taille.height;
        tester.view.physicalSize = Size(taille.width, hauteur);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final pages = _apercus[sc.apercu] ?? const <Uint8List>[];
        rasteriserPdf = (_) async => pages;

        await tester.pumpWidget(_app(sc.chemin, sc.ecran, shell: sc.shell, cfa: sc.cfa, overrides: sc.overrides?.call()));
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        if (sc.action != null) await sc.action!(tester);
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate().toList()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await tester.pump(const Duration(milliseconds: 100));

        final dossier = Directory('build/ecrans')..createSync(recursive: true);
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('capture')));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${dossier.path}/${sc.nom}_$nomTaille.png').writeAsBytesSync(png!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    }
  }
}
