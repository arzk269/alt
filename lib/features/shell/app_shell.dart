import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cfa_repository.dart';
import '../../data/repository.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/tokens.dart';
import 'shell.dart';

/// Cadre de l'espace étudiant.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;
    final usage = ref.watch(usageProvider).valueOrNull;
    final rattache = profil?.cfa != null;
    final nonLus = rattache ? (ref.watch(nonLusApprentiProvider).valueOrNull ?? 0) : 0;
    final lues = rattache ? (ref.watch(annoncesLuesProvider).valueOrNull ?? const <String>{}) : const <String>{};
    final annoncesNonLues = rattache ? (ref.watch(annoncesApprentiProvider).valueOrNull ?? const []).where((a) => !lues.contains(a.id)).length : 0;

    const accueil = NavDest('/accueil', 'Accueil', JIcons.accueil);
    const candidatures = NavDest('/candidatures', 'Candidatures', JIcons.suivi, labelCourt: 'Suivi');
    const profilDest = NavDest('/profil', 'Profil', JIcons.profil);
    const cv = NavDest('/cv', 'CV général', JIcons.fichier);
    final monCfa = NavDest('/mon-cfa', 'Mon CFA', JIcons.ecole, badge: nonLus + annoncesNonLues);
    const reglages = NavDest('/reglages', 'Réglages', JIcons.reglages);

    return ShellJalon(
      destinations: [accueil, candidatures, profilDest, cv, if (rattache) monCfa],
      reglages: reglages,
      action: const ActionPrincipale(label: 'Nouvelle candidature', chemin: '/candidatures/nouvelle', raccourci: 'Alt + N'),
      sousTitre: profil?.cfa?.cfaNom,
      barreBas: [accueil, candidatures, if (rattache) monCfa else reglages, profilDest],
      piedSidebar: usage == null
          ? null
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('Analyses ce mois-ci', style: JText.small.copyWith(fontSize: 12.5))),
                Text('${usage.analyses} / ${usage.limite}', style: JText.monoSmall),
              ]),
              const SizedBox(height: 6),
              JJalonBar(valeur: usage.limite == 0 ? 0 : usage.analyses / usage.limite, hauteur: 5),
            ]),
      identite: profil == null ? null : Identite(nom: profil.nomComplet.isEmpty ? 'Mon compte' : profil.nomComplet, detail: profil.emailCompte, initiales: profil.initiales, photoUrl: profil.photoUrl),
      child: child,
    );
  }
}
