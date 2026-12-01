import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/cfa_repository.dart';
import '../../data/models/candidature.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../candidatures/statut_ui.dart';
import '../documents/cv_builder.dart';
import '../profil/completude.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;
    final candidatures = ref.watch(candidaturesProvider);
    final donnees = ref.watch(donneesProfilProvider).valueOrNull;
    final maintenant = DateTime.now();
    final salut = maintenant.hour < 5 || maintenant.hour >= 18 ? 'Bonsoir' : 'Bonjour';
    final prenom = profil?.prenom ?? '';

    return JPage(
      maxWidth: 1120,
      children: [
        JCartouche(
          titre: prenom.isEmpty ? salut : '$salut $prenom',
          reference: majuscule(DateFormatFr.jour(maintenant)),
          actions: [JButton(label: 'Nouvelle candidature', icon: JIcons.nouvelle, onPressed: () => context.go('/candidatures/nouvelle'))],
        ),
        const _BandeauCfa(),
        candidatures.when(
          loading: () => const Column(children: [JSkeletonPanel(lignes: 2), SizedBox(height: 16), JSkeletonPanel(lignes: 5)]),
          error: (_, _) => const JEmptyState(titre: 'Impossible de charger tes candidatures', message: 'Vérifie ta connexion puis recharge la page.'),
          data: (liste) {
            final cote = [
              if (donnees != null) _PanneauProfil(completude: calculerCompletude(donnees)),
              if (profil != null && profil.recherchesActives.isNotEmpty) ...[const SizedBox(height: 20), _PanneauRecherche(lignes: profil.recherchesActives.map(disponibiliteDe).toList())],
            ];
            if (liste.isEmpty) {
              return _Disposition(
                principal: [
                  JEmptyState(
                    titre: 'Ta première candidature commence ici',
                    message: 'Colle le texte d\'une offre : Jalon la note par rapport à ton profil, prépare un CV et une lettre adaptés, puis suit les relances pour toi.',
                    action: JButton(label: 'Analyser une offre', icon: JIcons.flecheDroite, size: JButtonSize.large, onPressed: () => context.go('/candidatures/nouvelle')),
                  ),
                ],
                cote: cote,
              );
            }
            return _Disposition(
              principal: [
                _Chiffres(liste: liste),
                const SizedBox(height: 20),
                _AFaire(liste: liste),
                const SizedBox(height: 20),
                _Activite(liste: liste),
              ],
              cote: cote,
            );
          },
        ),
      ],
    );
  }
}

/// Nouveautés du CFA (messages, annonces, offres) quand l'apprenti y est rattaché.
class _BandeauCfa extends ConsumerWidget {
  const _BandeauCfa();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(rattachementProvider);
    if (r == null) return const SizedBox.shrink();
    final messages = ref.watch(nonLusApprentiProvider).valueOrNull ?? 0;
    final lues = ref.watch(annoncesLuesProvider).valueOrNull ?? const <String>{};
    final annonces = (ref.watch(annoncesApprentiProvider).valueOrNull ?? const []).where((a) => !lues.contains(a.id)).length;
    if (messages == 0 && annonces == 0) return const SizedBox.shrink();
    final parts = [
      if (messages > 0) pluriel(messages, 'nouveau message', 'nouveaux messages'),
      if (annonces > 0) pluriel(annonces, 'nouvelle annonce', 'nouvelles annonces'),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(color: JColors.primairePale, borderRadius: JRadius.panel, border: Border.all(color: JColors.primaire.withValues(alpha: 0.25))),
        child: Row(children: [
          const Icon(JIcons.ecole, size: 18, color: JColors.primaireFonce),
          const SizedBox(width: 10),
          Expanded(child: Text('${r.cfaNom} : ${parts.join(' et ')}', style: JText.label.copyWith(color: JColors.primaireFonce))),
          JButton.secondary(label: 'Ouvrir', size: JButtonSize.small, onPressed: () => context.go('/mon-cfa')),
        ]),
      ),
    );
  }
}

abstract final class DateFormatFr {
  static const _jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
  static String jour(DateTime d) => '${_jours[d.weekday - 1]} ${dateLongue(d)}';
}

class _Disposition extends StatelessWidget {
  const _Disposition({required this.principal, required this.cote});
  final List<Widget> principal;
  final List<Widget> cote;

  @override
  Widget build(BuildContext context) {
    if (!context.estOrdinateur) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...principal, if (cote.isNotEmpty) const SizedBox(height: 20), ...cote]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 8, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: principal)),
      const SizedBox(width: 20),
      Expanded(flex: 4, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cote)),
    ]);
  }
}

class _Chiffres extends StatelessWidget {
  const _Chiffres({required this.liste});
  final List<Candidature> liste;

  @override
  Widget build(BuildContext context) {
    final envoyees = liste.where((c) => c.statut != Statut.aPostuler).length;
    final attente = liste.where((c) => c.statut == Statut.envoyee || c.statut == Statut.relancee).length;
    final entretiens = liste.where((c) => c.statut == Statut.entretien || c.statut == Statut.signee || c.historique.any((e) => e.statut == Statut.entretien)).length;
    final reponses = liste.where((c) => c.statut == Statut.entretien || c.statut == Statut.signee || c.statut == Statut.refusee).length;
    final taux = envoyees == 0 ? null : (100 * reponses / envoyees).round();

    final tuiles = [
      _Tuile(valeur: '$envoyees', libelle: envoyees > 1 ? 'Envoyées' : 'Envoyée'),
      _Tuile(valeur: '$attente', libelle: 'En attente'),
      _Tuile(valeur: '$entretiens', libelle: entretiens > 1 ? 'Entretiens' : 'Entretien', accent: entretiens > 0),
      _Tuile(valeur: taux == null ? '–' : '$taux %', libelle: 'Taux de réponse'),
    ];
    return LayoutBuilder(builder: (context, c) {
      final colonnes = c.maxWidth < 520 ? 2 : 4;
      final largeur = (c.maxWidth - (colonnes - 1) * 10) / colonnes;
      return Wrap(spacing: 10, runSpacing: 10, children: [for (final t in tuiles) SizedBox(width: largeur, child: t)]);
    });
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({required this.valeur, required this.libelle, this.accent = false});
  final String valeur;
  final String libelle;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JMonoLabel(libelle),
        const SizedBox(height: 6),
        Text(valeur, style: JText.h1.copyWith(fontFamily: JText.mono, fontWeight: FontWeight.w500, color: accent ? JColors.rouge : JColors.encre)),
      ]),
    );
  }
}

class _AFaire extends ConsumerWidget {
  const _AFaire({required this.liste});
  final List<Candidature> liste;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auj = DateTime.now();
    final finJournee = DateTime(auj.year, auj.month, auj.day, 23, 59);
    final relances = liste.where((c) => !c.statut.terminee && c.statut != Statut.aPostuler && c.relanceLe != null && c.relanceLe!.isBefore(finJournee)).toList()
      ..sort((a, b) => a.relanceLe!.compareTo(b.relanceLe!));
    final aEnvoyer = liste.where((c) => c.statut == Statut.aPostuler).toList()..sort((a, b) => (a.createdAt ?? auj).compareTo(b.createdAt ?? auj));
    final entretiens = liste.where((c) => c.statut == Statut.entretien).toList();

    final lignes = <Widget>[
      for (final c in relances)
        _LigneAction(
          c: c,
          detail: c.relanceEnRetard ? 'Relance en retard, prévue ${relative(c.relanceLe!)}' : 'Relance prévue aujourd\'hui',
          urgent: c.relanceEnRetard,
          action: JButton.secondary(
            label: 'J\'ai relancé',
            size: JButtonSize.small,
            onPressed: () async {
              await ref.read(repositoryProvider)!.changerStatut(c, Statut.relancee);
              toastSucces('Relance notée. Prochaine dans 10 jours.');
            },
          ),
        ),
      for (final c in aEnvoyer.take(4))
        _LigneAction(
          c: c,
          detail: c.createdAt == null ? 'À envoyer' : 'À envoyer, ajoutée ${relative(c.createdAt!)}',
          action: JButton.ghost(label: 'Ouvrir', size: JButtonSize.small, onPressed: () => context.go('/candidatures/${c.id}')),
        ),
      for (final c in entretiens.take(3))
        _LigneAction(
          c: c,
          detail: 'Entretien : prépare tes questions dans les notes',
          action: JButton.ghost(label: 'Ouvrir', size: JButtonSize.small, onPressed: () => context.go('/candidatures/${c.id}')),
        ),
    ];

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(
          titre: 'À faire',
          badge: lignes.isEmpty ? null : JBadge(label: '${lignes.length}', fg: relances.any((c) => c.relanceEnRetard) ? JColors.danger : JColors.graphite, mono: true),
        ),
        if (lignes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              const Icon(JIcons.valider, size: 16, color: JColors.vert),
              const SizedBox(width: 10),
              Expanded(child: Text('Rien d\'urgent. Les relances apparaîtront ici le jour venu.', style: JText.body.copyWith(fontSize: 14))),
            ]),
          )
        else
          for (final (i, l) in lignes.indexed) ...[if (i > 0) const Divider(height: 1), l],
      ]),
    );
  }
}

class _LigneAction extends StatelessWidget {
  const _LigneAction({required this.c, required this.detail, required this.action, this.urgent = false});
  final Candidature c;
  final String detail;
  final Widget action;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/candidatures/${c.id}'),
      hoverColor: JColors.papier,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        child: Row(children: [
          Container(width: 3, height: 34, color: urgent ? JColors.danger : JColors.trait),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c.entreprise} · ${c.poste}', style: JText.bodyStrong.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(detail, style: JText.small.copyWith(color: urgent ? JColors.danger : JColors.gris)),
            ]),
          ),
          const SizedBox(width: 10),
          action,
        ]),
      ),
    );
  }
}

class _Activite extends StatelessWidget {
  const _Activite({required this.liste});
  final List<Candidature> liste;

  @override
  Widget build(BuildContext context) {
    final evenements = [
      for (final c in liste)
        for (final e in c.historique) (c: c, e: e),
    ]..sort((a, b) => b.e.date.compareTo(a.e.date));
    final recents = evenements.take(7).toList();

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Activité récente', trailing: JLink(label: 'Tout le suivi', onTap: () => context.go('/candidatures'))),
        for (final r in recents)
          InkWell(
            onTap: () => context.go('/candidatures/${r.c.id}'),
            hoverColor: JColors.papier,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                SizedBox(width: 86, child: Text(dateCourte(r.e.date), style: JText.monoSmall)),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: r.c.entreprise, style: JText.bodyStrong.copyWith(fontSize: 13.5)),
                      TextSpan(text: '  ${r.e.creation ? 'ajoutée au suivi' : r.e.statut.evenement(r.c.type).toLowerCase()}', style: JText.body.copyWith(fontSize: 13.5, color: JColors.graphite)),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!context.estTelephone) PastilleStatut(statut: r.c.statut, type: r.c.type),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _PanneauProfil extends StatelessWidget {
  const _PanneauProfil({required this.completude});
  final Completude completude;

  @override
  Widget build(BuildContext context) {
    final c = completude;
    final conseils = [...c.conseils.where((x) => x.prioritaire), ...c.conseils.where((x) => !x.prioritaire)].take(3).toList();
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Ton profil', trailing: Text('${c.score} %', style: JText.monoValue.copyWith(color: c.score >= 80 ? JColors.vert : JColors.encre))),
        JJalonBar(valeur: c.score / 100),
        const SizedBox(height: 12),
        if (conseils.isEmpty)
          Text('Profil complet : les CV générés auront de la matière.', style: JText.small)
        else
          for (final k in conseils)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 10),
                  child: SizedBox(width: 6, height: 6, child: ColoredBox(color: k.prioritaire ? JColors.rouge : JColors.traitFort)),
                ),
                Expanded(child: Text(k.message, style: JText.body.copyWith(fontSize: 13.5))),
              ]),
            ),
        const SizedBox(height: 4),
        Align(alignment: Alignment.centerLeft, child: JButton.secondary(label: 'Compléter mon profil', size: JButtonSize.small, onPressed: () => context.go('/profil'))),
      ]),
    );
  }
}

class _PanneauRecherche extends StatelessWidget {
  const _PanneauRecherche({required this.lignes});
  final List<String> lignes;

  @override
  Widget build(BuildContext context) {
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Ce que tu cherches', trailing: JIconButton(icon: JIcons.modifier, tooltip: 'Modifier', onPressed: () => context.go('/profil'))),
        for (final l in lignes)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 2, right: 10), child: Icon(JIcons.drapeau, size: 14, color: JColors.rouge)),
              Expanded(child: Text(l, style: JText.body.copyWith(fontSize: 13.5))),
            ]),
          ),
      ]),
    );
  }
}
