import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cfa_repository.dart';
import '../../data/models/cfa.dart';
import '../../data/repository.dart';
import '../../ui/icons.dart';
import '../shell/shell.dart';

/// Cadre de l'espace équipe d'un CFA.
class CfaShell extends ConsumerWidget {
  const CfaShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;
    final acces = ref.watch(accesCfaProvider);
    final espace = ref.watch(espaceCfaProvider).valueOrNull;
    final nonLus = (ref.watch(filsProvider).valueOrNull ?? const <Fil>[]).fold<int>(0, (n, f) => n + f.nonLuCfa);

    const tableau = NavDest('/cfa', 'Tableau de bord', JIcons.accueil, labelCourt: 'Suivi');
    const promos = NavDest('/cfa/promos', 'Promos et invitations', JIcons.ecole, labelCourt: 'Promos');
    final messages = NavDest('/cfa/messages', 'Messages et annonces', JIcons.message, badge: nonLus, labelCourt: 'Messages');
    const offres = NavDest('/cfa/offres', 'Offres partagées', JIcons.mallette, labelCourt: 'Offres');
    const equipe = NavDest('/cfa/equipe', 'Équipe', JIcons.equipe);
    const reglages = NavDest('/cfa/reglages', 'Réglages', JIcons.reglages);

    return ShellJalon(
      destinations: [tableau, promos, messages, offres, equipe],
      reglages: reglages,
      action: const ActionPrincipale(label: 'Partager une offre', chemin: '/cfa/offres?nouvelle=1', icon: JIcons.envoyer),
      sousTitre: espace?.nom ?? acces?.cfaNom,
      barreBas: [tableau, messages, offres, promos],
      identite: profil == null
          ? null
          : Identite(
              nom: profil.nomComplet.isEmpty ? 'Mon compte' : profil.nomComplet,
              detail: acces?.role.label ?? profil.emailCompte,
              initiales: profil.initiales,
              photoUrl: profil.photoUrl,
            ),
      child: child,
    );
  }
}
