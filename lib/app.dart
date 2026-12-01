import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'data/repository.dart';
import 'demo/demo.dart';
import 'ui/tokens.dart';
import 'ui/theme.dart';
import 'ui/toast.dart';

class JalonApp extends ConsumerWidget {
  const JalonApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Compte sans document de profil (création interrompue) : on le crée.
    ref.listen(profilProvider, (_, suivant) {
      final user = ref.read(utilisateurProvider).valueOrNull;
      final p = suivant.valueOrNull;
      final incomplet = p == null || p.prenom.isEmpty || p.nom.isEmpty;
      if (!modeDemo && user != null && suivant.hasValue && incomplet && (p == null || (user.displayName ?? '').trim().isNotEmpty)) {
        final identite = identiteDepuis(user.displayName);
        ref.read(repositoryProvider)?.creerProfilSiAbsent(email: user.email ?? '', prenom: identite.prenom, nom: identite.nom);
      }
    });
    return MaterialApp.router(
      title: 'Jalon',
      debugShowCheckedModeBanner: false,
      theme: buildJalonTheme(),
      routerConfig: router,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final contenu = JToastHost(child: child ?? const SizedBox.shrink());
        if (!modeDemo) return contenu;
        return Column(children: [const _BandeauDemo(), Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: contenu))]);
      },
    );
  }
}

class _BandeauDemo extends StatelessWidget {
  const _BandeauDemo();

  @override
  Widget build(BuildContext context) {
    final etroit = MediaQuery.sizeOf(context).width < 600;
    return Material(
      color: JColors.encre,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 26,
          child: Center(
            child: Text(
              etroit ? 'DÉMO · données fictives' : 'VERSION DE DÉMONSTRATION · données fictives, rien n\'est enregistré',
              style: JText.monoLabel.copyWith(color: Colors.white, fontSize: 10.5),
            ),
          ),
        ),
      ),
    );
  }
}
