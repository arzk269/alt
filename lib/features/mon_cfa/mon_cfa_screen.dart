import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/cfa_repository.dart';
import '../../data/models/cfa.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/tokens.dart';
import '../cfa/cfa_ui.dart';

enum _Onglet { messages, annonces, offres }

/// Espace « Mon CFA » de l'apprenti : annonces, échanges avec l'équipe et offres reçues.
class MonCfaScreen extends ConsumerStatefulWidget {
  const MonCfaScreen({super.key});

  @override
  ConsumerState<MonCfaScreen> createState() => _MonCfaScreenState();
}

class _MonCfaScreenState extends ConsumerState<MonCfaScreen> {
  _Onglet _onglet = _Onglet.messages;
  final Set<String> _marquees = {};

  void _marquerLues(String cfaId, List<Annonce> annonces, Set<String> lues) {
    final aMarquer = annonces.where((a) => !lues.contains(a.id) && !_marquees.contains(a.id)).toList();
    if (aMarquer.isEmpty) return;
    _marquees.addAll(aMarquer.map((a) => a.id));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final repo = ref.read(cfaRepositoryProvider);
      if (repo == null) return;
      for (final a in aMarquer) {
        try {
          await repo.marquerAnnonceLue(cfaId, a.id);
        } catch (_) {}
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(rattachementProvider);
    final profil = ref.watch(profilProvider).valueOrNull;
    if (r == null || profil == null) return const JPage(children: [JSkeletonPanel(lignes: 4)]);

    final annonces = ref.watch(annoncesApprentiProvider).valueOrNull ?? const <Annonce>[];
    final lues = ref.watch(annoncesLuesProvider).valueOrNull ?? const <String>{};
    final offres = ref.watch(offresRecuesProvider).valueOrNull ?? const <OffrePartagee>[];
    final nonLus = ref.watch(nonLusApprentiProvider).valueOrNull ?? 0;
    final nonLues = annonces.where((a) => !lues.contains(a.id)).length;
    final ordinateur = context.estOrdinateur;

    final echanges = JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Échanges avec ton CFA', style: JText.h3),
        Text('Ton chargé de relations entreprises te répond ici. Tu reçois un email à chaque nouveau message.', style: JText.small),
        const SizedBox(height: 8),
        const Divider(height: 1),
        FilMessages(
          cfaId: r.cfaId,
          apprentiUid: profil.uid,
          auteur: AuteurMessage.apprenti,
          auteurNom: profil.nomComplet.isEmpty ? profil.emailCompte : profil.nomComplet,
          vide: 'Pose une question, partage une bonne nouvelle ou demande un coup de main.',
        ),
      ]),
    );

    Widget listeAnnonces() {
      if (ordinateur || _onglet == _Onglet.annonces) _marquerLues(r.cfaId, annonces, lues);
      if (annonces.isEmpty) {
        return const _Vide(icon: JIcons.annonce, texte: 'Aucune annonce de ton CFA pour l\'instant.');
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final a in annonces) ...[_CarteAnnonce(annonce: a, nouvelle: !lues.contains(a.id)), const SizedBox(height: 10)],
      ]);
    }

    Widget listeOffres() {
      if (offres.isEmpty) {
        return const _Vide(icon: JIcons.mallette, texte: 'Quand ton CFA te partage une offre, elle apparaît ici, prête à être analysée.');
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final o in offres) ...[_CarteOffre(offre: o), const SizedBox(height: 10)],
      ]);
    }

    final entete = JCartouche(
      titre: r.cfaNom.isEmpty ? 'Mon CFA' : r.cfaNom,
      reference: [if (r.promoNom.isNotEmpty) 'Promo ${r.promoNom}', if (r.rejointLe != null) 'suivi partagé depuis le ${dateCourte(r.rejointLe!)}'].join(' · '),
      actions: [JButton.ghost(label: 'Ce que mon CFA voit', icon: JIcons.bouclier, size: JButtonSize.small, onPressed: () => context.go('/reglages'))],
    );

    if (ordinateur) {
      return JPage(maxWidth: 1180, children: [
        entete,
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 7, child: echanges),
          const SizedBox(width: 20),
          Expanded(
            flex: 5,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _Titre('Offres partagées', offres.length),
              listeOffres(),
              const SizedBox(height: 16),
              _Titre('Annonces', nonLues),
              listeAnnonces(),
            ]),
          ),
        ]),
      ]);
    }

    return JPage(children: [
      entete,
      JTabs<_Onglet>(
        items: const [(_Onglet.messages, 'Messages'), (_Onglet.annonces, 'Annonces'), (_Onglet.offres, 'Offres')],
        value: _onglet,
        compteurs: {_Onglet.messages: nonLus, _Onglet.annonces: nonLues, _Onglet.offres: offres.length},
        onChanged: (o) => setState(() => _onglet = o),
      ),
      const SizedBox(height: 16),
      switch (_onglet) {
        _Onglet.messages => echanges,
        _Onglet.annonces => listeAnnonces(),
        _Onglet.offres => listeOffres(),
      },
    ]);
  }
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte, this.n);
  final String texte;
  final int n;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Text(texte, style: JText.h3),
          if (n > 0) ...[const SizedBox(width: 8), JBadge(label: '$n', fg: JColors.primaireFonce, bg: JColors.primairePale)],
        ]),
      );
}

class _Vide extends StatelessWidget {
  const _Vide({required this.icon, required this.texte});
  final IconData icon;
  final String texte;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
        child: Row(children: [
          Icon(icon, size: 18, color: JColors.grisClair),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: JText.small.copyWith(fontSize: 13.5))),
        ]),
      );
}

class _CarteAnnonce extends StatefulWidget {
  const _CarteAnnonce({required this.annonce, required this.nouvelle});
  final Annonce annonce;
  final bool nouvelle;

  @override
  State<_CarteAnnonce> createState() => _CarteAnnonceState();
}

class _CarteAnnonceState extends State<_CarteAnnonce> {
  bool _deplie = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.annonce;
    final long = a.texte.length > 240 || '\n'.allMatches(a.texte).length > 3;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JColors.surface,
        borderRadius: JRadius.panel,
        border: Border.all(color: widget.nouvelle ? JColors.primaire : JColors.trait, width: widget.nouvelle ? 1.5 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (widget.nouvelle) ...[const JBadge(label: 'Nouveau', fg: Colors.white, bg: JColors.primaire), const SizedBox(width: 8)],
          Expanded(child: Text(a.titre, style: JText.h3)),
        ]),
        const SizedBox(height: 2),
        Text([if (a.auteurNom.isNotEmpty) a.auteurNom, if (a.createdAt != null) relative(a.createdAt!)].join(' · '), style: JText.small.copyWith(fontSize: 12)),
        const SizedBox(height: 8),
        _deplie || !long ? SelectableText(a.texte, style: JText.body) : Text(a.texte, style: JText.body, maxLines: 4, overflow: TextOverflow.ellipsis),
        if (long) JLink(label: _deplie ? 'Réduire' : 'Lire la suite', onTap: () => setState(() => _deplie = !_deplie)),
      ]),
    );
  }
}

class _CarteOffre extends StatelessWidget {
  const _CarteOffre({required this.offre});
  final OffrePartagee offre;

  @override
  Widget build(BuildContext context) {
    final o = offre;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(o.poste, style: JText.h3),
        Text(o.entreprise, style: JText.body.copyWith(color: JColors.graphite)),
        const SizedBox(height: 4),
        Text(
          [o.type.label, if (o.lieu.isNotEmpty) o.lieu, if (o.auteurNom.isNotEmpty) 'partagée par ${o.auteurNom}', if (o.createdAt != null) relative(o.createdAt!)].join(' · '),
          style: JText.small.copyWith(fontSize: 12),
        ),
        if (o.mot.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: JColors.surfaceAlt, borderRadius: JRadius.control),
            child: Text(o.mot, style: JText.body.copyWith(fontSize: 13.5, fontStyle: FontStyle.italic)),
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: JButton(
            label: 'Analyser cette offre',
            icon: JIcons.cible,
            size: JButtonSize.small,
            onPressed: () => context.go('/candidatures/nouvelle?offre=${Uri.encodeComponent(o.id)}'),
          ),
        ),
      ]),
    );
  }
}
