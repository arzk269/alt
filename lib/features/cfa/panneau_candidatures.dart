import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/telechargement.dart';
import '../../data/cfa_repository.dart';
import '../../data/models/candidature.dart';
import '../../data/models/cfa.dart';
import '../../data/models/cv.dart';
import '../../data/models/profil.dart';
import '../../ui/button.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../candidatures/statut_ui.dart';
import '../documents/apercu_pdf.dart';
import '../documents/pdf/cv_pdf.dart';
import 'cfa_ui.dart';

/// Candidatures correspondant à une situation : ce qui explique la pastille affichée.
bool correspond(CandidatureSuivie c, SituationApprenti s) => switch (s) {
      SituationApprenti.signe => c.statut == Statut.signee,
      SituationApprenti.entretien => c.statut == Statut.entretien,
      SituationApprenti.enRecherche => c.statut.enCours,
      SituationApprenti.sansCandidature => true,
    };

/// Ouvre le panneau latéral des candidatures liées à la situation d'un apprenti.
Future<void> ouvrirCandidaturesApprenti(BuildContext context, ApprentiSuivi a, {void Function(CandidatureSuivie)? onRemarque}) {
  return ouvrirPanneau(
    context: context,
    titre: a.nomComplet,
    sousTitre: a.situation.label,
    largeur: 520,
    builder: (_) => ListeCandidaturesSuivies(uid: a.uid, situation: a.situation, onRemarque: onRemarque),
  );
}

class ListeCandidaturesSuivies extends ConsumerStatefulWidget {
  const ListeCandidaturesSuivies({super.key, required this.uid, this.situation, this.onRemarque});
  final String uid;

  /// Filtre initial. Null : toutes les candidatures.
  final SituationApprenti? situation;
  final void Function(CandidatureSuivie)? onRemarque;

  @override
  ConsumerState<ListeCandidaturesSuivies> createState() => _ListeCandidaturesSuiviesState();
}

class _ListeCandidaturesSuiviesState extends ConsumerState<ListeCandidaturesSuivies> {
  late bool _toutes = widget.situation == null || widget.situation == SituationApprenti.sansCandidature;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(candidaturesSuiviesProvider(widget.uid));
    final toutes = async.valueOrNull ?? const <CandidatureSuivie>[];
    if (async.isLoading && toutes.isEmpty) return const JSkeletonPanel(lignes: 4);
    if (toutes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text('Aucune candidature enregistrée pour l\'instant.', style: JText.small.copyWith(fontSize: 14), textAlign: TextAlign.center),
      );
    }
    final correspondantes = widget.situation == null ? toutes : toutes.where((c) => correspond(c, widget.situation!)).toList();
    if (correspondantes.isEmpty) _toutes = true;
    final filtrees = _toutes ? toutes : correspondantes;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.situation != null && widget.situation != SituationApprenti.sansCandidature && correspondantes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            Expanded(
              child: Text(
                _toutes ? pluriel(toutes.length, 'candidature') : '${pluriel(filtrees.length, 'candidature')} « ${widget.situation!.label.toLowerCase()} »',
                style: JText.small,
              ),
            ),
            JLink(label: _toutes ? 'Filtrer' : 'Tout afficher (${toutes.length})', onTap: () => setState(() => _toutes = !_toutes)),
          ]),
        ),
      for (final c in filtrees) ...[
        CarteCandidatureSuivie(uid: widget.uid, c: c, onRemarque: widget.onRemarque),
        const SizedBox(height: 10),
      ],
    ]);
  }
}

class CarteCandidatureSuivie extends ConsumerWidget {
  const CarteCandidatureSuivie({super.key, required this.uid, required this.c, this.onRemarque, this.deplie = false});
  final String uid;
  final CandidatureSuivie c;
  final void Function(CandidatureSuivie)? onRemarque;
  final bool deplie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = <String>[
      if (c.createdAt != null) 'Ajoutée le ${dateCourte(c.createdAt!)}',
      if (c.dateDe(Statut.envoyee) != null) 'envoyée le ${dateCourte(c.dateDe(Statut.envoyee)!)}',
      if (c.dateDe(Statut.relancee) != null) 'relancée le ${dateCourte(c.dateDe(Statut.relancee)!)}',
      if (c.dateDe(Statut.entretien) != null) 'entretien le ${dateCourte(c.dateDe(Statut.entretien)!)}',
      if (c.dateDe(Statut.signee) != null) 'signée le ${dateCourte(c.dateDe(Statut.signee)!)}',
      if (c.dateDe(Statut.refusee) != null) 'refus le ${dateCourte(c.dateDe(Statut.refusee)!)}',
    ];
    final notes = c.historique.where((e) => e.note.trim().isNotEmpty).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.entreprise.isEmpty ? 'Entreprise non renseignée' : c.entreprise, style: JText.h3),
              const SizedBox(height: 2),
              Text(c.poste, style: JText.body.copyWith(color: JColors.graphite), maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 10),
          PastilleStatut(statut: c.statut, type: c.type),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 4, children: [
          if (c.lieu.isNotEmpty) _Meta(icon: JIcons.drapeau, texte: c.lieu),
          _Meta(icon: JIcons.mallette, texte: c.type.label),
          if (c.score != null) _Meta(icon: JIcons.cible, texte: 'Adéquation ${c.score} %'),
        ]),
        if (dates.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(majuscule(dates.join(', ')), style: JText.small.copyWith(fontSize: 12.5)),
        ],
        if (deplie && notes.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final e in notes.reversed.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${dateCourte(e.date)} · ${e.statut.evenement(c.type)} : ${e.note}', style: JText.small.copyWith(fontSize: 12.5, color: JColors.graphite)),
            ),
        ],
        if (c.aCvEnvoye || onRemarque != null) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (c.aCvEnvoye) ...[
              JButton.secondary(label: 'CV envoyé', icon: JIcons.fichier, size: JButtonSize.small, onPressed: () => ouvrirCvEnvoye(context, ref, uid, c)),
              JButton.secondary(label: 'Lettre', icon: JIcons.email, size: JButtonSize.small, onPressed: () => ouvrirLettreEnvoyee(context, ref, uid, c)),
            ],
            if (onRemarque != null) JButton.ghost(label: 'Écrire à ce sujet', icon: JIcons.message, size: JButtonSize.small, onPressed: () => onRemarque!(c)),
          ]),
        ],
      ]),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.texte});
  final IconData icon;
  final String texte;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: JColors.gris),
        const SizedBox(width: 4),
        Flexible(child: Text(texte, style: JText.small.copyWith(fontSize: 12.5), overflow: TextOverflow.ellipsis)),
      ]);
}

Future<void> ouvrirCvEnvoye(BuildContext context, WidgetRef ref, String uid, CandidatureSuivie c) async {
  final docs = await ref.read(documentsEnvoyesProvider((uid, c.id)).future).catchError((_) => null);
  if (!context.mounted) return;
  if (docs == null) {
    toastErreur('Le CV envoyé n\'est pas disponible.');
    return;
  }
  await showJModal<void>(
    context: context,
    titre: 'CV envoyé',
    sousTitre: '${c.entreprise} · ${c.poste}',
    largeur: 720,
    builder: (_) => _ApercuCv(cv: docs.cv, nomFichier: nomFichier('CV ${c.entreprise}')),
  );
}

Future<void> ouvrirLettreEnvoyee(BuildContext context, WidgetRef ref, String uid, CandidatureSuivie c) async {
  final docs = await ref.read(documentsEnvoyesProvider((uid, c.id)).future).catchError((_) => null);
  if (!context.mounted) return;
  final l = docs?.lettre;
  await showJModal<void>(
    context: context,
    titre: 'Lettre de motivation',
    sousTitre: '${c.entreprise} · ${c.poste}',
    largeur: 680,
    builder: (_) => l == null
        ? Text('Aucune lettre n\'accompagnait cette candidature.', style: JText.body.copyWith(color: JColors.gris))
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (l.objet.isNotEmpty) ...[Text('Objet : ${l.objet}', style: JText.bodyStrong), const SizedBox(height: 12)],
            SelectableText(l.texte, style: JText.body.copyWith(height: 1.6)),
          ]),
  );
}

class _ApercuCv extends StatefulWidget {
  const _ApercuCv({required this.cv, required this.nomFichier});
  final CvData cv;
  final String nomFichier;

  @override
  State<_ApercuCv> createState() => _ApercuCvState();
}

class _ApercuCvState extends State<_ApercuCv> {
  late final Future<(Uint8List, List<Uint8List>)> _rendu = _rendre();

  Future<(Uint8List, List<Uint8List>)> _rendre() async {
    final pdf = await genererCvPdf(widget.cv);
    return (pdf, await rasteriserPdf(pdf));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _rendu,
      builder: (context, snap) {
        if (snap.hasError) return Text('Impossible d\'afficher ce CV.', style: JText.body.copyWith(color: JColors.danger));
        if (!snap.hasData) return const SizedBox(height: 320, child: Center(child: JSpinner()));
        final (pdf, pages) = snap.data!;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: Alignment.centerRight,
            child: JButton.secondary(
              label: 'Télécharger le PDF',
              icon: JIcons.telecharger,
              size: JButtonSize.small,
              onPressed: () => telechargerFichier(pdf, '${widget.nomFichier}.pdf', 'application/pdf'),
            ),
          ),
          const SizedBox(height: 12),
          for (final p in pages)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: JColors.trait)),
                child: Image.memory(p, fit: BoxFit.fitWidth),
              ),
            ),
        ]);
      },
    );
  }
}

/// Indique, en une ligne, ce qui reste à faire pour un apprenti.
String resumeSuivi(ApprentiSuivi a) {
  if (a.situation == SituationApprenti.signe) {
    return [a.entrepriseSignee, a.posteSigne].where((s) => s.isNotEmpty).join(' · ');
  }
  if (a.nbCandidatures == 0) return 'Aucune candidature';
  final parts = [pluriel(a.nbEnvoyees, 'envoyée'), if (a.nbEntretiens > 0) pluriel(a.nbEntretiens, 'entretien'), if (a.nbRefus > 0) pluriel(a.nbRefus, 'refus', 'refus')];
  return parts.join(' · ');
}

/// Raccourci : pastille cliquable qui ouvre le panneau des candidatures.
class PastilleSituationCliquable extends StatelessWidget {
  const PastilleSituationCliquable({super.key, required this.apprenti});
  final ApprentiSuivi apprenti;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Voir les candidatures',
        child: PastilleSituation(
          situation: apprenti.situation,
          onTap: () => ouvrirCandidaturesApprenti(
            context,
            apprenti,
            onRemarque: (_) {
              Navigator.of(context, rootNavigator: true).pop();
              context.go('/cfa/apprentis/${apprenti.uid}?onglet=echanges');
            },
          ),
        ),
      );
}
