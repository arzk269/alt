import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/repository.dart';
import '../features/auth/auth_screens.dart';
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

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(utilisateurProvider, (_, _) => notifyListeners());
    if (modeDemo) demoConnecte.addListener(notifyListeners);
    ref.listen(profilProvider, (prev, next) {
      if (prev?.valueOrNull?.onboardingTermine != next.valueOrNull?.onboardingTermine || prev?.hasValue != next.hasValue) {
        notifyListeners();
      }
    });
  }
}

const _routesPubliques = {'/connexion', '/inscription', '/mot-de-passe-oublie'};

Page<void> _sansTransition(Widget child, GoRouterState state) => NoTransitionPage(key: state.pageKey, child: child);

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/accueil',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(utilisateurProvider);
      if (auth.isLoading && !modeDemo) return null;
      final connecte = modeDemo ? demoConnecte.value : auth.valueOrNull != null;
      final chemin = state.matchedLocation;
      final publique = _routesPubliques.contains(chemin);
      if (!connecte) return publique ? null : '/connexion';
      if (publique) return '/accueil';
      final profil = ref.read(profilProvider).valueOrNull;
      if (profil != null && !profil.onboardingTermine && chemin != '/bienvenue') return '/bienvenue';
      if (profil != null && profil.onboardingTermine && chemin == '/bienvenue') return '/accueil';
      return null;
    },
    errorBuilder: (context, state) => const _PageIntrouvable(),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/accueil'),
      GoRoute(path: '/connexion', pageBuilder: (_, s) => _sansTransition(const ConnexionScreen(), s)),
      GoRoute(path: '/inscription', pageBuilder: (_, s) => _sansTransition(const InscriptionScreen(), s)),
      GoRoute(path: '/mot-de-passe-oublie', pageBuilder: (_, s) => _sansTransition(const MotDePasseOublieScreen(), s)),
      GoRoute(path: '/bienvenue', pageBuilder: (_, s) => _sansTransition(const OnboardingScreen(), s)),
      ShellRoute(
        pageBuilder: (context, state, child) => _sansTransition(AppShell(child: child), state),
        routes: [
          GoRoute(path: '/accueil', pageBuilder: (_, s) => _sansTransition(const DashboardScreen(), s)),
          GoRoute(path: '/profil', pageBuilder: (_, s) => _sansTransition(const ProfilScreen(), s)),
          GoRoute(path: '/cv', pageBuilder: (_, s) => _sansTransition(const EditeurCvScreen(candidatureId: null), s)),
          GoRoute(path: '/reglages', pageBuilder: (_, s) => _sansTransition(const ReglagesScreen(), s)),
          GoRoute(
            path: '/candidatures',
            pageBuilder: (_, s) => _sansTransition(const CandidaturesScreen(), s),
            routes: [
              GoRoute(path: 'nouvelle', pageBuilder: (_, s) => _sansTransition(const NouvelleCandidatureScreen(), s)),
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
    ],
  );
});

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
