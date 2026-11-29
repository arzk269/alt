import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../data/models/candidature.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/popover.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../documents/documents_actions.dart';
import '../documents/pdf/templates.dart';
import 'statut_ui.dart';

class CandidatureScreen extends ConsumerWidget {
  const CandidatureScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncC = ref.watch(candidatureProvider(id));
    return asyncC.when(
      loading: () => const JPage(children: [JSkeletonPanel(lignes: 2), SizedBox(height: 16), JSkeletonPanel(lignes: 4)]),
      error: (_, _) => const JPage(children: [JEmptyState(titre: 'Impossible de charger cette candidature', message: 'Vérifie ta connexion puis recharge la page.')]),
      data: (c) {
        if (c == null) {
          return JPage(children: [
            JEmptyState(
              titre: 'Candidature introuvable',
              message: 'Elle a peut-être été supprimée.',
              action: JButton.secondary(label: 'Retour au suivi', onPressed: () => context.go('/candidatures')),
            ),
          ]);
        }
        return _Contenu(c: c);
      },
    );
  }
}

class _Contenu extends ConsumerWidget {
  const _Contenu({required this.c});
  final Candidature c;

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final ok = await confirmer(context, titre: 'Supprimer cette candidature ?', message: '${c.entreprise}, ${c.poste}. Le suivi, le CV et la lettre associés seront supprimés définitivement.', confirmer: 'Supprimer', danger: true);
    if (!ok) return;
    await ref.read(repositoryProvider)!.supprimerCandidature(c.id);
    if (context.mounted) context.go('/candidatures');
    toast('Candidature supprimée.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordinateur = context.estOrdinateur;
    final principal = [
      _PanneauSuivi(c: c),
      const SizedBox(height: 20),
      _PanneauDocuments(c: c),
      if (c.analyse != null) ...[const SizedBox(height: 20), _PanneauAnalyse(a: c.analyse!)],
    ];
    final cote = [_PanneauInfos(c: c), const SizedBox(height: 20), _PanneauNotes(c: c)];

    return JPage(
      maxWidth: 1120,
      children: [
        JCartouche(
          retour: JLink(label: '← Candidatures', onTap: () => context.go('/candidatures'), style: JText.small.copyWith(fontSize: 13)),
          titre: c.entreprise,
          reference: 'CAND-${c.id.substring(0, 4).toUpperCase()} · ${c.poste}',
          etat: PastilleStatut(statut: c.statut, type: c.type),
          actions: [
            if (c.lien.isNotEmpty) JButton.secondary(label: 'Ouvrir l\'offre', icon: JIcons.lien, onPressed: () => launchUrl(Uri.parse(c.lien))),
            JMenu(
              items: [JMenuItem('Supprimer la candidature', () => _supprimer(context, ref), icon: JIcons.supprimer, danger: true)],
              anchor: (toggle) => JIconButton(icon: JIcons.plusDActions, tooltip: 'Plus d\'actions', onPressed: toggle),
            ),
          ],
        ),
        if (ordinateur)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 8, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: principal)),
            const SizedBox(width: 20),
            Expanded(flex: 4, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cote)),
          ])
        else ...[...principal, const SizedBox(height: 20), ...cote],
      ],
    );
  }
}

List<Statut> _suivants(Statut s) => switch (s) {
      Statut.aPostuler => [Statut.envoyee],
      Statut.envoyee => [Statut.relancee, Statut.entretien, Statut.refusee],
      Statut.relancee => [Statut.entretien, Statut.refusee, Statut.sansReponse],
      Statut.entretien => [Statut.signee, Statut.refusee],
      Statut.signee || Statut.refusee || Statut.sansReponse => [],
    };

class _PanneauSuivi extends ConsumerWidget {
  const _PanneauSuivi({required this.c});
  final Candidature c;

  Future<void> _changer(BuildContext context, WidgetRef ref, Statut s, {bool avecDate = false}) async {
    DateTime date = DateTime.now();
    if (avecDate) {
      final d = await _choisirDate(context, s.evenement(c.type));
      if (d == null) return;
      date = d;
    }
    final repo = ref.read(repositoryProvider)!;
    await repo.changerStatut(c, s, date: date);
    if (s == Statut.envoyee && c.aDesDocuments) await figerCvEnvoye(ref, c.id);
    toastSucces(s == Statut.envoyee ? 'Envoyée. Relance proposée dans 7 jours.' : s.evenement(c.type));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suivants = _suivants(c.statut);
    final autres = Statut.values.where((s) => s != c.statut && !suivants.contains(s)).toList();
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Suivi', sousTitre: c.historique.isEmpty ? null : 'Ajoutée ${relative(c.historique.first.date)}'),
        _Regle(c: c),
        const SizedBox(height: 18),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final (i, s) in suivants.indexed)
            i == 0
                ? JButton(label: _libelleAction(s, c.type), onPressed: () => _changer(context, ref, s))
                : JButton.secondary(label: _libelleAction(s, c.type), onPressed: () => _changer(context, ref, s)),
          JMenu(
            items: [
              for (final s in suivants) JMenuItem('${_libelleAction(s, c.type)} à une autre date', () => _changer(context, ref, s, avecDate: true), icon: JIcons.calendrier),
              for (final s in autres) JMenuItem(s.libelle(c.type), () => _changer(context, ref, s, avecDate: true)),
            ],
            anchor: (toggle) => JButton.ghost(label: 'Autre statut', trailingIcon: JIcons.basculeBas, onPressed: toggle),
          ),
        ]),
        if (c.historique.isNotEmpty) ...[
          const SizedBox(height: 20),
          const JMonoLabel('Historique'),
          const SizedBox(height: 8),
          for (final e in c.historique.reversed)
            _LigneHistorique(
              e: e,
              type: c.type,
              onSupprimer: e.creation
                  ? null
                  : () async {
                      await ref.read(repositoryProvider)!.supprimerEvenement(c, e.id);
                      toast('Étape retirée de l\'historique.');
                    },
            ),
        ],
      ]),
    );
  }
}

String _libelleAction(Statut s, TypeContrat t) => switch (s) {
      Statut.envoyee => 'Marquer comme envoyée',
      Statut.relancee => 'J\'ai relancé',
      Statut.entretien => 'Entretien obtenu',
      Statut.signee => t == TypeContrat.stage ? 'Convention signée' : 'Contrat signé',
      Statut.refusee => 'Refus reçu',
      Statut.sansReponse => 'Classer sans réponse',
      Statut.aPostuler => 'Remettre à postuler',
    };

Future<DateTime?> _choisirDate(BuildContext context, String titre) async {
  final ctrl = TextEditingController(text: dateCourte(DateTime.now()));
  String? erreur;
  DateTime? parse(String v) {
    final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(v.trim());
    if (m == null) return null;
    final d = DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!), 12);
    if (d.isAfter(DateTime.now().add(const Duration(days: 1)))) return null;
    return d;
  }

  return showJModal<DateTime>(
    context: context,
    titre: titre,
    largeur: 420,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => JTextField(
        label: 'Date (JJ/MM/AAAA)',
        controller: ctrl,
        autofocus: true,
        error: erreur,
        keyboardType: TextInputType.datetime,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9/]'))],
        onChanged: (_) => setState(() => erreur = null),
      ),
    ),
    actions: (ctx) => [
      JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop()),
      JButton(
        label: 'Valider',
        onPressed: () {
          final d = parse(ctrl.text);
          if (d == null) {
            toastErreur('Date invalide : format JJ/MM/AAAA, pas dans le futur.');
            return;
          }
          Navigator.of(ctx).pop(d);
        },
      ),
    ],
  );
}

class _LigneHistorique extends StatefulWidget {
  const _LigneHistorique({required this.e, required this.type, this.onSupprimer});
  final Evenement e;
  final TypeContrat type;
  final VoidCallback? onSupprimer;

  @override
  State<_LigneHistorique> createState() => _LigneHistoriqueState();
}

class _LigneHistoriqueState extends State<_LigneHistorique> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = couleursStatut(widget.e.statut);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          SizedBox(width: 92, child: Text(dateCourte(widget.e.date), style: JText.monoSmall)),
          Container(width: 6, height: 6, decoration: BoxDecoration(color: widget.e.creation ? JColors.grisClair : (c.bg == JColors.vert ? JColors.vert : c.fg), shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.e.creation ? 'Candidature créée' : widget.e.statut.evenement(widget.type), style: JText.body.copyWith(fontSize: 13.5))),
          if (widget.onSupprimer != null)
            Opacity(
              opacity: _hover || !context.estOrdinateur ? 1 : 0,
              child: JIconButton(icon: JIcons.fermer, tooltip: 'Retirer cette étape', size: 26, onPressed: widget.onSupprimer),
            ),
        ]),
      ),
    );
  }
}

class _Regle extends StatelessWidget {
  const _Regle({required this.c});
  final Candidature c;

  @override
  Widget build(BuildContext context) {
    final events = c.historique;
    if (events.isEmpty) return const SizedBox.shrink();
    return SizedBox(height: 92, width: double.infinity, child: CustomPaint(painter: _ReglePainter(c)));
  }
}

class _ReglePainter extends CustomPainter {
  _ReglePainter(this.c);
  final Candidature c;

  @override
  void paint(Canvas canvas, Size size) {
    final events = c.historique;
    final debut = DateTime(events.first.date.year, events.first.date.month, events.first.date.day);
    final now = DateTime.now();
    var fin = DateTime(now.year, now.month, now.day);
    if (c.relanceLe != null && !c.statut.terminee && c.relanceLe!.isAfter(fin)) fin = DateTime(c.relanceLe!.year, c.relanceLe!.month, c.relanceLe!.day);
    final jours = fin.difference(debut).inDays.clamp(7, 400);
    const gauche = 4.0;
    final droite = size.width - 4;
    final y = size.height - 18;
    double xDe(DateTime d) => gauche + (droite - gauche) * (DateTime(d.year, d.month, d.day).difference(debut).inDays / jours).clamp(0.0, 1.0);

    final encre = Paint()
      ..color = JColors.encre
      ..strokeWidth = 1;
    canvas.drawLine(Offset(gauche, y), Offset(droite, y), encre);
    final pas = jours > 120 ? 7 : 1;
    for (var j = 0; j <= jours; j += pas) {
      final x = gauche + (droite - gauche) * j / jours;
      final date = debut.add(Duration(days: j));
      final grand = pas == 1 ? date.weekday == DateTime.monday : date.day <= 7;
      canvas.drawLine(Offset(x, y), Offset(x, y + (grand ? 6 : 3)), Paint()
        ..color = JColors.graphite
        ..strokeWidth = 0.6);
    }

    final xAuj = xDe(now);
    canvas.drawLine(Offset(xAuj, y - 60), Offset(xAuj, y + 8), Paint()
      ..color = JColors.traitFort
      ..strokeWidth = 1);
    _texte(canvas, 'AUJ.', Offset(xAuj - 12, y + 9), JColors.gris);

    final etiquettes = <(String, double, double, Color)>[];
    if (c.relanceLe != null && !c.statut.terminee) {
      final xr = xDe(c.relanceLe!);
      final couleur = c.relanceEnRetard ? JColors.rouge : JColors.ambre;
      final p = Paint()
        ..color = couleur
        ..strokeWidth = 1;
      for (var yy = y - 44; yy < y; yy += 5) {
        canvas.drawLine(Offset(xr, yy), Offset(xr, yy + 2.5), p);
      }
      etiquettes.add(('RELANCE', xr, y - 46, couleur));
    }

    var dernierX = -100.0;
    var niveau = 0;
    for (final e in events) {
      final x = xDe(e.date);
      niveau = (x - dernierX < 70) ? (niveau + 1) % 3 : 0;
      dernierX = x;
      final h = 22.0 + niveau * 13;
      const seg = 4;
      final couleur = e.creation ? JColors.grisClair : (e.statut == Statut.refusee ? JColors.brique : JColors.rouge);
      for (var k = 0; k < seg; k++) {
        canvas.drawRect(Rect.fromLTWH(x - 2, y - h + k * h / seg, 4, h / seg), Paint()..color = k.isEven ? couleur : Colors.white);
      }
      canvas.drawRect(Rect.fromLTWH(x - 2, y - h, 4, h), Paint()
        ..style = PaintingStyle.stroke
        ..color = JColors.encre
        ..strokeWidth = 0.6);
      etiquettes.add(((e.creation ? 'Créée' : e.statut.libelle(c.type)).toUpperCase(), x, y - h - 1, JColors.encre));
    }

    // Étiquettes en dernier, sur fond papier, basculées à gauche près du bord droit.
    for (final (t, x, yy, couleur) in etiquettes) {
      final tp = TextPainter(text: TextSpan(text: t, style: JText.monoLabel.copyWith(fontSize: 9.5, color: couleur)), textDirection: TextDirection.ltr)..layout();
      final gaucheEtiquette = x + 5 + tp.width > droite ? x - 5 - tp.width : x + 5;
      canvas.drawRect(Rect.fromLTWH(gaucheEtiquette - 2, yy - 1, tp.width + 4, tp.height + 2), Paint()..color = JColors.surface);
      tp.paint(canvas, Offset(gaucheEtiquette, yy));
    }
  }

  void _texte(Canvas canvas, String t, Offset o, Color couleur) {
    final tp = TextPainter(text: TextSpan(text: t, style: JText.monoLabel.copyWith(fontSize: 9.5, color: couleur)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, o);
  }

  @override
  bool shouldRepaint(_ReglePainter old) => old.c != c;
}

class _PanneauDocuments extends ConsumerWidget {
  const _PanneauDocuments({required this.c});
  final Candidature c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cv = ref.watch(cvContenuProvider(c.id)).valueOrNull;
    final lm = ref.watch(lettreProvider(c.id)).valueOrNull;
    final fige = ref.watch(cvEnvoyeProvider(c.id)).valueOrNull;
    final tel = context.estTelephone;

    Widget carte({required String titre, required String detail, required List<Widget> actions}) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: JColors.papier, borderRadius: JRadius.control, border: Border.all(color: JColors.trait)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(JIcons.fichier, size: 16, color: JColors.graphite), const SizedBox(width: 8), Text(titre, style: JText.bodyStrong)]),
            const SizedBox(height: 4),
            Text(detail, style: JText.small),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ]),
        );

    final carteCv = carte(
      titre: 'CV',
      detail: cv == null ? 'Pas encore de CV pour cette candidature.' : 'Modèle ${templateParId(cv.templateId).nom}${cv.modifieLe != null ? ' · modifié ${relative(cv.modifieLe!)}' : ''}',
      actions: [
        JButton.secondary(label: cv == null ? 'Créer le CV' : 'Ouvrir l\'éditeur', size: JButtonSize.small, onPressed: () => context.go('/candidatures/${c.id}/cv')),
        if (cv != null) JButton.ghost(label: 'PDF', icon: JIcons.telecharger, size: JButtonSize.small, onPressed: () => telechargerCv(ref, candidatureId: c.id, contenu: cv, entreprise: c.entreprise)),
        if (fige != null) JButton.ghost(label: 'Version envoyée', icon: JIcons.telecharger, size: JButtonSize.small, onPressed: () => telechargerCv(ref, fige: fige, entreprise: c.entreprise, contenu: cv)),
      ],
    );
    final carteLm = carte(
      titre: 'Lettre de motivation',
      detail: lm == null ? 'Pas encore de lettre.' : '${lm.texte.split(RegExp(r'\s+')).length} mots${lm.modifieLe != null ? ' · modifiée ${relative(lm.modifieLe!)}' : ''}',
      actions: [
        JButton.secondary(label: lm == null ? 'Rédiger la lettre' : 'Ouvrir l\'éditeur', size: JButtonSize.small, onPressed: () => context.go('/candidatures/${c.id}/lettre')),
        if (lm != null) JButton.ghost(label: 'PDF', icon: JIcons.telecharger, size: JButtonSize.small, onPressed: () => telechargerLettre(ref, candidatureId: c.id, entreprise: c.entreprise, lettre: lm)),
      ],
    );

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Documents', sousTitre: 'Le CV envoyé est figé quand tu marques la candidature comme envoyée.'),
        if (tel)
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [carteCv, const SizedBox(height: 10), carteLm])
        else
          IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: carteCv), const SizedBox(width: 12), Expanded(child: carteLm)])),
      ]),
    );
  }
}

class _PanneauAnalyse extends StatelessWidget {
  const _PanneauAnalyse({required this.a});
  final Analyse a;

  @override
  Widget build(BuildContext context) {
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Analyse de l\'offre', sousTitre: a.domaine.isEmpty ? null : a.domaine),
        CoteScore(score: a.score),
        if (a.notes.isNotEmpty) ...[const SizedBox(height: 16), NotesCriteres(notes: a.notes)],
        if (a.bloquants.isNotEmpty) ...[const SizedBox(height: 16), Bloquants(bloquants: a.bloquants)],
        const SizedBox(height: 16),
        CompetencesAnalyse(trouvees: a.competencesTrouvees, manquantes: a.competencesManquantes),
      ]),
    );
  }
}

class CoteScore extends StatelessWidget {
  const CoteScore({super.key, required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    final couleur = couleurScore(score);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('$score', style: JText.display.copyWith(fontFamily: JText.mono, color: couleur)),
        Padding(padding: const EdgeInsets.only(bottom: 5, left: 2), child: Text('/100', style: JText.monoSmall)),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              score >= 75 ? 'Très bonne adéquation : candidature prioritaire.' : (score >= 50 ? 'Adéquation correcte : mets en avant tes points forts.' : 'Adéquation faible : candidature possible, mais moins ciblée.'),
              style: JText.small.copyWith(fontSize: 13.5),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      SizedBox(height: 26, child: CustomPaint(painter: _CotePainter(score, couleur))),
    ]);
  }
}

class _CotePainter extends CustomPainter {
  _CotePainter(this.score, this.couleur);
  final int score;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final y = 14.0;
    final fond = Paint()
      ..color = JColors.trait
      ..strokeWidth = 4;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), fond);
    final x = size.width * score / 100;
    canvas.drawLine(Offset(0, y), Offset(x, y), Paint()
      ..color = couleur
      ..strokeWidth = 4);
    final trait = Paint()
      ..color = JColors.encre
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(0.5, y - 8), Offset(0.5, y + 6), trait);
    canvas.drawLine(Offset(x, y - 8), Offset(x, y + 6), trait);
    final seuil = size.width * 0.75;
    for (var yy = 0.0; yy < size.height; yy += 4) {
      canvas.drawLine(Offset(seuil, yy), Offset(seuil, yy + 2), Paint()
        ..color = JColors.gris
        ..strokeWidth = 0.8);
    }
    final tp = TextPainter(text: TextSpan(text: '75', style: JText.monoLabel.copyWith(fontSize: 9.5)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(seuil + 3, 0));
  }

  @override
  bool shouldRepaint(_CotePainter old) => old.score != score;
}

class NotesCriteres extends StatelessWidget {
  const NotesCriteres({super.key, required this.notes});
  final List<NoteCritere> notes;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const JMonoLabel('Détail de la note'),
      const SizedBox(height: 8),
      for (final n in notes)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(n.critere, style: JText.label)),
              Text('${n.points} / ${n.max}', style: JText.monoValue.copyWith(fontSize: 12.5)),
            ]),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: JRadius.small,
              child: LinearProgressIndicator(value: n.max == 0 ? 0 : n.points / n.max, minHeight: 3, backgroundColor: JColors.surfaceAlt, color: JColors.encre),
            ),
            if (n.justification.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(n.justification, style: JText.small)),
          ]),
        ),
    ]);
  }
}

class Bloquants extends StatelessWidget {
  const Bloquants({super.key, required this.bloquants});
  final List<CritereBloquant> bloquants;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const JMonoLabel('Critères bloquants'),
      const SizedBox(height: 8),
      for (final b in bloquants)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 100,
              child: JBadge(
                label: switch (b.statut) {
                  Compatibilite.compatible => 'Compatible',
                  Compatibilite.incompatible => 'Incompatible',
                  Compatibilite.aVerifier => 'À vérifier',
                },
                fg: switch (b.statut) {
                  Compatibilite.compatible => JColors.vert,
                  Compatibilite.incompatible => JColors.brique,
                  Compatibilite.aVerifier => JColors.ambre,
                },
                bg: switch (b.statut) {
                  Compatibilite.compatible => JColors.vertPale,
                  Compatibilite.incompatible => JColors.briquePale,
                  Compatibilite.aVerifier => JColors.amberPale,
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '${b.critere}. ', style: JText.label),
                TextSpan(text: b.detail, style: JText.small),
              ])),
            ),
          ]),
        ),
    ]);
  }
}

class CompetencesAnalyse extends StatelessWidget {
  const CompetencesAnalyse({super.key, required this.trouvees, required this.manquantes});
  final List<String> trouvees;
  final List<String> manquantes;

  @override
  Widget build(BuildContext context) {
    Widget groupe(String titre, List<String> items, Color fg, Color bg) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JMonoLabel(titre),
          const SizedBox(height: 8),
          if (items.isEmpty) Text('Aucune', style: JText.small) else Wrap(spacing: 6, runSpacing: 6, children: items.map((i) => JBadge(label: i, fg: fg, bg: bg)).toList()),
        ]);
    final a = groupe('Ce que tu as', trouvees, JColors.vert, JColors.vertPale);
    final b = groupe('Ce qui manque', manquantes, JColors.brique, JColors.briquePale);
    if (context.estTelephone) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 14), b]);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 16), Expanded(child: b)]);
  }
}

class _PanneauInfos extends ConsumerWidget {
  const _PanneauInfos({required this.c});
  final Candidature c;

  Future<void> _editerInfos(BuildContext context, WidgetRef ref) async {
    final entreprise = TextEditingController(text: c.entreprise);
    final poste = TextEditingController(text: c.poste);
    final lieu = TextEditingController(text: c.lieu);
    final lien = TextEditingController(text: c.lien);
    final nom = TextEditingController(text: c.contact.nom);
    final email = TextEditingController(text: c.contact.email);
    final tel = TextEditingController(text: c.contact.telephone);
    final ok = await showJModal<bool>(
      context: context,
      titre: 'Informations de la candidature',
      builder: (_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JTextField(label: 'Entreprise', controller: entreprise),
        const SizedBox(height: 14),
        JTextField(label: 'Poste', controller: poste),
        const SizedBox(height: 14),
        JTextField(label: 'Lieu', controller: lieu, optional: true),
        const SizedBox(height: 14),
        JTextField(label: 'Lien de l\'offre', controller: lien, optional: true, keyboardType: TextInputType.url),
        const SizedBox(height: 20),
        const JMonoLabel('Contact'),
        const SizedBox(height: 10),
        JTextField(label: 'Nom', controller: nom, optional: true),
        const SizedBox(height: 14),
        JTextField(label: 'Email', controller: email, optional: true, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        JTextField(label: 'Téléphone', controller: tel, optional: true, keyboardType: TextInputType.phone),
      ]),
      actions: (ctx) => [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop(false)),
        JButton(label: 'Enregistrer', onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    if (ok != true) return;
    await ref.read(repositoryProvider)!.majCandidature(c.id, {
      'entreprise': entreprise.text.trim().isEmpty ? c.entreprise : entreprise.text.trim(),
      'poste': poste.text.trim().isEmpty ? c.poste : poste.text.trim(),
      'lieu': lieu.text.trim(),
      'lien': lien.text.trim(),
      'contact': Contact(nom: nom.text.trim(), email: email.text.trim(), telephone: tel.text.trim()).toJson(),
    });
    toastSucces('Informations enregistrées.');
  }

  Future<void> _planifierRelance(BuildContext context, WidgetRef ref) async {
    final d = await _choisirDateFuture(context);
    if (d == null) return;
    await ref.read(repositoryProvider)!.majCandidature(c.id, {'relanceLe': d});
    toastSucces('Relance prévue le ${dateCourte(d)}.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infos = c.analyse?.infos;
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Informations', trailing: JIconButton(icon: JIcons.modifier, tooltip: 'Modifier', onPressed: () => _editerInfos(context, ref))),
        JKeyValue(cle: 'Contrat', valeur: c.type.label),
        JKeyValue(cle: 'Poste', valeur: c.poste),
        if (c.lieu.isNotEmpty) JKeyValue(cle: 'Lieu', valeur: c.lieu),
        if (infos != null) for (final (k, v) in infos.lignes.where((l) => l.$1 != 'Lieu' && l.$1 != 'Contrat')) JKeyValue(cle: k, valeur: v),
        if (c.createdAt != null) JKeyValue(cle: 'Ajoutée le', valeur: dateLongue(c.createdAt!)),
        const Divider(height: 24),
        Row(children: [
          const Icon(JIcons.relance, size: 15, color: JColors.graphite),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              c.statut.terminee
                  ? 'Pas de relance : candidature terminée.'
                  : (c.relanceLe == null ? 'Aucune relance prévue.' : 'Relance ${relative(c.relanceLe!)} (${dateCourte(c.relanceLe!)})'),
              style: JText.body.copyWith(fontSize: 13.5, color: c.relanceEnRetard ? JColors.rouge : JColors.encre, fontWeight: c.relanceEnRetard ? FontWeight.w600 : null),
            ),
          ),
        ]),
        if (!c.statut.terminee) ...[
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: JButton.ghost(label: c.relanceLe == null ? 'Prévoir une relance' : 'Changer la date', size: JButtonSize.small, onPressed: () => _planifierRelance(context, ref))),
        ],
        if (!c.contact.vide) ...[
          const Divider(height: 24),
          const JMonoLabel('Contact'),
          const SizedBox(height: 8),
          if (c.contact.nom.isNotEmpty) Text(c.contact.nom, style: JText.bodyStrong),
          if (c.contact.email.isNotEmpty) JLink(label: c.contact.email, onTap: () => launchUrl(Uri.parse('mailto:${c.contact.email}')), style: JText.small.copyWith(fontSize: 13.5)),
          if (c.contact.telephone.isNotEmpty) Text(c.contact.telephone, style: JText.monoSmall),
        ],
      ]),
    );
  }
}

Future<DateTime?> _choisirDateFuture(BuildContext context) async {
  final proposee = DateTime.now().add(const Duration(days: 7));
  final ctrl = TextEditingController(text: dateCourte(proposee));
  return showJModal<DateTime>(
    context: context,
    titre: 'Date de relance',
    largeur: 420,
    builder: (_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(label: 'Date (JJ/MM/AAAA)', controller: ctrl, autofocus: true, keyboardType: TextInputType.datetime),
      const SizedBox(height: 8),
      Text('Une relance une semaine après l\'envoi, puis dix jours plus tard, est un rythme courant.', style: JText.small),
    ]),
    actions: (ctx) => [
      JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop()),
      JButton(
        label: 'Valider',
        onPressed: () {
          final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(ctrl.text.trim());
          if (m == null) {
            toastErreur('Format attendu : JJ/MM/AAAA.');
            return;
          }
          Navigator.of(ctx).pop(DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!), 9));
        },
      ),
    ],
  );
}

class _PanneauNotes extends ConsumerWidget {
  const _PanneauNotes({required this.c});
  final Candidature c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Notes', sousTitre: 'Questions d\'entretien, nom de l\'interlocuteur, impressions…'),
        JTextArea(
          initialValue: c.notes,
          hint: 'Écris ici. L\'enregistrement est automatique.',
          minLines: 4,
          maxLines: 14,
          onBlur: (v) {
            if (v.trim() != c.notes) ref.read(repositoryProvider)!.majCandidature(c.id, {'notes': v.trim()});
          },
        ),
      ]),
    );
  }
}
