import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/repository.dart';
import '../data/models/profil.dart';
import '../features/auth/auth_screens.dart';
import '../features/cfa/annonces_screen.dart';
import '../features/cfa/apprenti_screen.dart';
import '../features/cfa/cfa_shell.dart';
import '../features/cfa/creer_espace_screen.dart';
import '../features/cfa/equipe_screen.dart';
import '../features/cfa/offres_screen.dart';
import '../features/cfa/promos_screen.dart';
import '../features/cfa/rejoindre_screen.dart';
import '../features/cfa/reglages_cfa_screen.dart';
import '../features/cfa/tableau_screen.dart';
import '../features/mon_cfa/mon_cfa_screen.dart';
import '../features/candidatures/candidature_screen.dart';
import '../features/candidatures/candidatures_screen.dart';
import '../features/candidatures/nouvelle_candidature_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/documents/editeur_cv_screen.dart';
import '../features/documents/editeur_lettre_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profil/profil_screen.dart';
import '../features/settings/reglages_screen.dart';
import '../features/shell/app_shell.dart';
import '../ui/button.dart';
import '../ui/tokens.dart';
import '../demo/demo.dart';
import 'session.dart';

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(utilisateurProvider, (_, _) => notifyListeners());
    emailConfirme.addListener(notifyListeners);
    codeInvitationEnAttente.addListener(notifyListeners);
    if (modeDemo) demoConnecte.addListener(notifyListeners);
    ref.listen(profilProvider, (prev, next) {
      final a = prev?.valueOrNull;
      final b = next.valueOrNull;
      if (prev?.hasValue != next.hasValue ||
          a?.onboardingTermine != b?.onboardingTermine ||
          a?.accesCfa?.cfaId != b?.accesCfa?.cfaId ||
          a?.typeCompte != b?.typeCompte ||
          a?.cfa?.cfaId != b?.cfa?.cfaId) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    emailConfirme.removeListener(notifyListeners);
    codeInvitationEnAttente.removeListener(notifyListeners);
    super.dispose();
  }
}

const _routesPubliques = {'/connexion', '/inscription', '/mot-de-passe-oublie'};

Page<void> _sansTransition(Widget child, GoRouterState state) => NoTransitionPage(key: state.pageKey, child: child);

/// Décide où envoyer l'utilisateur. Séparé pour rester lisible et testable.
String? redirection({
  required String chemin,
  required bool chargement,
  required bool connecte,
  required bool emailVerifie,
  required Profil? profil,
  required bool profilCharge,
  required String? codeEnAttente,
}) {
  if (chargement) return null;
  final publique = _routesPubliques.contains(chemin);
  final rejoindre = chemin.startsWith('/rejoindre/');
  if (!connecte) {
    if (rejoindre) return '/inscription';
    return publique ? null : '/connexion';
  }
  if (!emailVerifie) return chemin == '/verifier-email' ? null : '/verifier-email';
  if (publique || chemin == '/verifier-email') return '/';
  if (codeEnAttente != null && !rejoindre) return '/rejoindre/$codeEnAttente';
  if (rejoindre) return null;
  if (!profilCharge || profil == null) return null;

  final cfa = chemin == '/cfa' || chemin.startsWith('/cfa/');
  if (profil.estEquipeCfa) {
    if (!cfa || chemin == '/cfa/creer') return '/cfa';
    return null;
  }
  if (profil.attendEspaceCfa) return chemin == '/cfa/creer' ? null : '/cfa/creer';
  if (cfa) return '/accueil';
  if (chemin == '/mon-cfa' && profil.cfa == null) return '/accueil';
  if (!profil.onboardingTermine && chemin != '/bienvenue') return '/bienvenue';
  if (profil.onboardingTermine && chemin == '/bienvenue') return '/accueil';
  if (chemin == '/') return '/accueil';
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    errorBuilder: (context, state) => const _PageIntrouvable(),
    redirect: (context, state) {
      final auth = ref.read(utilisateurProvider);
      final chemin = state.matchedLocation;
      if (chemin.startsWith('/rejoindre/')) {
        final code = state.pathParameters['code'];
        if (code != null && codeInvitationEnAttente.value != code) codeInvitationEnAttente.definir(code);
      }
      final user = auth.valueOrNull;
      final profil = ref.read(profilProvider);
      return redirection(
        chemin: chemin,
        chargement: auth.isLoading && !modeDemo,
        connecte: modeDemo ? demoConnecte.value : user != null,
        emailVerifie: modeDemo || emailConfirme.value || (user?.emailVerified ?? false) || (ref.read(authProvider).currentUser?.emailVerified ?? false),
        profil: profil.valueOrNull,
        profilCharge: profil.hasValue,
        codeEnAttente: codeInvitationEnAttente.value,
      );
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const _Chargement()),
      GoRoute(path: '/connexion', pageBuilder: (_, s) => _sansTransition(const ConnexionScreen(), s)),
      GoRoute(path: '/inscription', pageBuilder: (_, s) => _sansTransition(const InscriptionScreen(), s)),
      GoRoute(path: '/mot-de-passe-oublie', pageBuilder: (_, s) => _sansTransition(const MotDePasseOublieScreen(), s)),
      GoRoute(path: '/verifier-email', pageBuilder: (_, s) => _sansTransition(const VerificationEmailScreen(), s)),
      GoRoute(path: '/rejoindre/:code', pageBuilder: (_, s) => _sansTransition(RejoindreScreen(code: s.pathParameters['code']!), s)),
      GoRoute(path: '/bienvenue', pageBuilder: (_, s) => _sansTransition(const OnboardingScreen(), s)),
      GoRoute(path: '/cfa/creer', pageBuilder: (_, s) => _sansTransition(const CreerEspaceScreen(), s)),
      ShellRoute(
        pageBuilder: (context, state, child) => _sansTransition(AppShell(child: child), state),
        routes: [
          GoRoute(path: '/accueil', pageBuilder: (_, s) => _sansTransition(const DashboardScreen(), s)),
          GoRoute(path: '/profil', pageBuilder: (_, s) => _sansTransition(const ProfilScreen(), s)),
          GoRoute(path: '/cv', pageBuilder: (_, s) => _sansTransition(const EditeurCvScreen(candidatureId: null), s)),
          GoRoute(path: '/reglages', pageBuilder: (_, s) => _sansTransition(const ReglagesScreen(), s)),
          GoRoute(path: '/mon-cfa', pageBuilder: (_, s) => _sansTransition(const MonCfaScreen(), s)),
          GoRoute(
            path: '/candidatures',
            pageBuilder: (_, s) => _sansTransition(const CandidaturesScreen(), s),
            routes: [
              GoRoute(
                path: 'nouvelle',
                pageBuilder: (_, s) => _sansTransition(NouvelleCandidatureScreen(offreId: s.uri.queryParameters['offre']), s),
              ),
              GoRoute(
                path: ':id',
                pageBuilder: (_, s) => _sansTransition(CandidatureScreen(id: s.pathParameters['id']!), s),
                routes: [
                  GoRoute(path: 'cv', pageBuilder: (_, s) => _sansTransition(EditeurCvScreen(candidatureId: s.pathParameters['id']), s)),
                  GoRoute(path: 'lettre', pageBuilder: (_, s) => _sansTransition(EditeurLettreScreen(candidatureId: s.pathParameters['id']!), s)),
                ],
              ),
            ],
          ),
        ],
      ),
      ShellRoute(
        pageBuilder: (context, state, child) => _sansTransition(CfaShell(child: child), state),
        routes: [
          GoRoute(path: '/cfa', pageBuilder: (_, s) => _sansTransition(const TableauCfaScreen(), s)),
          GoRoute(path: '/cfa/apprentis/:uid', pageBuilder: (_, s) => _sansTransition(ApprentiCfaScreen(uid: s.pathParameters['uid']!), s)),
          GoRoute(path: '/cfa/promos', pageBuilder: (_, s) => _sansTransition(const PromosScreen(), s)),
          GoRoute(path: '/cfa/messages', pageBuilder: (_, s) => _sansTransition(const AnnoncesScreen(), s)),
          GoRoute(path: '/cfa/offres', pageBuilder: (_, s) => _sansTransition(const OffresCfaScreen(), s)),
          GoRoute(path: '/cfa/equipe', pageBuilder: (_, s) => _sansTransition(const EquipeScreen(), s)),
          GoRoute(path: '/cfa/reglages', pageBuilder: (_, s) => _sansTransition(const ReglagesCfaScreen(), s)),
        ],
      ),
    ],
  );
});

class _Chargement extends StatelessWidget {
  const _Chargement();

  @override
  Widget build(BuildContext context) => const Scaffold(backgroundColor: JColors.papier, body: Center(child: JSpinner()));
}

class _PageIntrouvable extends StatelessWidget {
  const _PageIntrouvable();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('404', style: JText.monoValue.copyWith(fontSize: 14, color: JColors.rouge)),
          const SizedBox(height: 8),
          const Text('Cette page n\'existe pas.', style: JText.h2),
          const SizedBox(height: 16),
          JButton.secondary(label: 'Retour à l\'accueil', onPressed: () => context.go('/accueil')),
        ]),
      ),
    );
  }
}
