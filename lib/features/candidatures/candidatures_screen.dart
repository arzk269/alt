import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/telechargement.dart';
import '../../data/models/candidature.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/month_field.dart';
import '../../ui/popover.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import 'statut_ui.dart';

enum _Filtre { toutes, aPostuler, enCours, entretiens, terminees }

enum _Tri { activite, creation, score, entreprise }

bool _correspond(Candidature c, _Filtre f) => switch (f) {
      _Filtre.toutes => true,
      _Filtre.aPostuler => c.statut == Statut.aPostuler,
      _Filtre.enCours => c.statut == Statut.envoyee || c.statut == Statut.relancee,
      _Filtre.entretiens => c.statut == Statut.entretien,
      _Filtre.terminees => c.statut.terminee,
    };

class CandidaturesScreen extends ConsumerStatefulWidget {
  const CandidaturesScreen({super.key});

  @override
  ConsumerState<CandidaturesScreen> createState() => _CandidaturesScreenState();
}

class _CandidaturesScreenState extends ConsumerState<CandidaturesScreen> {
  _Filtre _filtre = _Filtre.toutes;
  _Tri _tri = _Tri.activite;
  String _recherche = '';

  void _exporter(List<Candidature> liste) {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final lignes = [
      'Entreprise;Poste;Type;Statut;Lieu;Score;Ajoutée le;Envoyée le;Relance prévue;Lien;Notes',
      for (final c in liste)
        [
          c.entreprise,
          c.poste,
          c.type.label,
          c.statut.libelle(c.type),
          c.lieu,
          c.score?.toString() ?? '',
          c.createdAt != null ? dateCourte(c.createdAt!) : '',
          c.envoyeeLe != null ? dateCourte(c.envoyeeLe!) : '',
          c.relanceLe != null ? dateCourte(c.relanceLe!) : '',
          c.lien,
          c.notes.replaceAll('\n', ' '),
        ].map(q).join(';'),
    ];
    final octets = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(lignes.join('\r\n'))]);
    telechargerFichier(octets, 'Jalon_candidatures_${DateTime.now().toIso8601String().substring(0, 10)}.csv', 'text/csv;charset=utf-8');
    toastSucces('Export téléchargé. Il s\'ouvre dans Excel.');
  }

  @override
  Widget build(BuildContext context) {
    final asyncListe = ref.watch(candidaturesProvider);
    return asyncListe.when(
      loading: () => const JPage(children: [JSkeletonPanel(), SizedBox(height: 16), JSkeletonPanel(lignes: 5)]),
      error: (_, _) => const JPage(children: [JEmptyState(titre: 'Impossible de charger tes candidatures', message: 'Vérifie ta connexion puis recharge la page.')]),
      data: (toutes) {
        final r = _recherche.trim().toLowerCase();
        final liste = toutes.where((c) => _correspond(c, _filtre) && (r.isEmpty || '${c.entreprise} ${c.poste} ${c.lieu}'.toLowerCase().contains(r))).toList();
        switch (_tri) {
          case _Tri.activite:
            liste.sort((a, b) => b.derniereActivite.compareTo(a.derniereActivite));
          case _Tri.creation:
            liste.sort((a, b) => (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));
          case _Tri.score:
            liste.sort((a, b) => (b.score ?? -1).compareTo(a.score ?? -1));
          case _Tri.entreprise:
            liste.sort((a, b) => a.entreprise.toLowerCase().compareTo(b.entreprise.toLowerCase()));
        }
        final compteurs = {for (final f in _Filtre.values) f: toutes.where((c) => _correspond(c, f)).length};
        final relances = toutes.where((c) => c.relanceEnRetard).length;

        return JPage(
          maxWidth: 1120,
          children: [
            JCartouche(
              titre: 'Candidatures',
              reference: 'SUIVI · ${toutes.length.toString().padLeft(3, '0')}',
              etat: relances > 0 ? Text('${pluriel(relances, 'relance')} à faire', style: JText.monoSmall.copyWith(color: JColors.rouge)) : null,
              actions: [
                if (toutes.isNotEmpty) JButton.ghost(label: 'Exporter', icon: JIcons.export, onPressed: () => _exporter(liste)),
                JButton.secondary(label: 'Ajouter manuellement', icon: JIcons.nouvelle, onPressed: () => ajouterManuellement(context, ref)),
                JButton(label: 'Analyser une offre', icon: JIcons.flecheDroite, onPressed: () => context.go('/candidatures/nouvelle')),
              ],
            ),
            if (toutes.isEmpty)
              JEmptyState(
                titre: 'Aucune candidature pour l\'instant',
                message: 'Colle le lien ou le texte d\'une offre : Jalon l\'analyse, prépare ton CV et ta lettre, et l\'ajoute à ton suivi. Tu peux aussi suivre une candidature déjà envoyée.',
                action: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                  JButton(label: 'Analyser une offre', onPressed: () => context.go('/candidatures/nouvelle')),
                  JButton.secondary(label: 'Ajouter manuellement', onPressed: () => ajouterManuellement(context, ref)),
                ]),
              )
            else ...[
              JTabs<_Filtre>(
                items: const [
                  (_Filtre.toutes, 'Toutes'),
                  (_Filtre.aPostuler, 'À postuler'),
                  (_Filtre.enCours, 'En attente'),
                  (_Filtre.entretiens, 'Entretiens'),
                  (_Filtre.terminees, 'Terminées'),
                ],
                value: _filtre,
                compteurs: compteurs,
                onChanged: (f) => setState(() => _filtre = f),
              ),
              const SizedBox(height: 16),
              _BarreOutils(
                onRecherche: (v) => setState(() => _recherche = v),
                tri: _tri,
                onTri: (t) => setState(() => _tri = t),
              ),
              const SizedBox(height: 12),
              if (liste.isEmpty)
                const JEmptyState(titre: 'Rien ici', message: 'Aucune candidature ne correspond à ce filtre ou à cette recherche.')
              else if (context.estTelephone)
                Column(children: [for (final c in liste) _CarteCandidature(c: c)])
              else
                _Tableau(liste: liste),
            ],
          ],
        );
      },
    );
  }
}

class _BarreOutils extends StatelessWidget {
  const _BarreOutils({required this.onRecherche, required this.tri, required this.onTri});
  final ValueChanged<String> onRecherche;
  final _Tri tri;
  final ValueChanged<_Tri> onTri;

  @override
  Widget build(BuildContext context) {
    final recherche = JTextField(hint: 'Rechercher une entreprise, un poste, une ville', prefixIcon: JIcons.recherche, onChanged: onRecherche);
    final triW = SizedBox(
      width: 220,
      child: JSelect<_Tri>(
        value: tri,
        onChanged: onTri,
        options: const [
          JOption(_Tri.activite, 'Activité récente'),
          JOption(_Tri.creation, 'Date d\'ajout'),
          JOption(_Tri.score, 'Score'),
          JOption(_Tri.entreprise, 'Entreprise (A à Z)'),
        ],
      ),
    );
    if (context.estTelephone) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [recherche, const SizedBox(height: 8), triW]);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: recherche), const SizedBox(width: 12), triW]);
  }
}

class _Tableau extends StatelessWidget {
  const _Tableau({required this.liste});
  final List<Candidature> liste;

  @override
  Widget build(BuildContext context) {
    final ordinateur = context.estOrdinateur;
    return Container(
      decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: JColors.trait))),
          child: Row(children: [
            const Expanded(flex: 5, child: JMonoLabel('Entreprise et poste')),
            const Expanded(flex: 3, child: JMonoLabel('Statut')),
            if (ordinateur) const Expanded(flex: 2, child: JMonoLabel('Score')),
            const Expanded(flex: 2, child: JMonoLabel('Activité')),
            if (ordinateur) const Expanded(flex: 2, child: JMonoLabel('Relance')),
            const SizedBox(width: 20),
          ]),
        ),
        for (final (i, c) in liste.indexed) _LigneCandidature(c: c, derniere: i == liste.length - 1),
      ]),
    );
  }
}

class _LigneCandidature extends StatefulWidget {
  const _LigneCandidature({required this.c, required this.derniere});
  final Candidature c;
  final bool derniere;

  @override
  State<_LigneCandidature> createState() => _LigneCandidatureState();
}

class _LigneCandidatureState extends State<_LigneCandidature> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final ordinateur = context.estOrdinateur;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => context.go('/candidatures/${c.id}'),
        child: AnimatedContainer(
          duration: JMotion.fast,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _hover ? JColors.papier : Colors.transparent,
            border: widget.derniere ? null : const Border(bottom: BorderSide(color: JColors.trait)),
          ),
          child: Row(children: [
            Expanded(
              flex: 5,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.entreprise, style: JText.bodyStrong, overflow: TextOverflow.ellipsis),
                Text(
                  [c.poste, c.type.label, if (c.lieu.isNotEmpty) c.lieu].join(' · '),
                  style: JText.small,
                  overflow: TextOverflow.ellipsis,
                ),
              ]),
            ),
            Expanded(flex: 3, child: Align(alignment: Alignment.centerLeft, child: PastilleStatut(statut: c.statut, type: c.type))),
            if (ordinateur) Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: Score(score: c.score))),
            Expanded(flex: 2, child: Text(relative(c.derniereActivite), style: JText.monoSmall)),
            if (ordinateur)
              Expanded(
                flex: 2,
                child: c.relanceLe == null || c.statut.terminee
                    ? Text('–', style: JText.monoSmall)
                    : Text(relative(c.relanceLe!), style: JText.monoSmall.copyWith(color: c.relanceEnRetard ? JColors.danger : JColors.gris, fontWeight: c.relanceEnRetard ? FontWeight.w600 : null)),
              ),
            Icon(JIcons.droite, size: 16, color: _hover ? JColors.encre : JColors.traitFort),
          ]),
        ),
      ),
    );
  }
}

class _CarteCandidature extends StatelessWidget {
  const _CarteCandidature({required this.c});
  final Candidature c;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/candidatures/${c.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: c.relanceEnRetard ? JColors.danger : JColors.trait)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(c.entreprise, style: JText.bodyStrong)),
            Score(score: c.score),
          ]),
          const SizedBox(height: 2),
          Text('${c.poste} · ${c.type.label}', style: JText.small),
          const SizedBox(height: 10),
          Row(children: [
            PastilleStatut(statut: c.statut, type: c.type),
            const Spacer(),
            Text(
              c.relanceEnRetard ? 'relance ${relative(c.relanceLe!)}' : relative(c.derniereActivite),
              style: JText.monoSmall.copyWith(color: c.relanceEnRetard ? JColors.danger : JColors.gris),
            ),
          ]),
        ]),
      ),
    );
  }
}

Future<void> ajouterManuellement(BuildContext context, WidgetRef ref) async {
  final key = GlobalKey<_AjoutManuelState>();
  final id = await showJModal<String>(
    context: context,
    titre: 'Ajouter une candidature',
    sousTitre: 'Pour suivre une candidature spontanée ou déjà envoyée, sans analyse.',
    largeur: 600,
    builder: (_) => _AjoutManuel(key: key),
    actions: (ctx) => [
      JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop()),
      JButton(
        label: 'Ajouter au suivi',
        onPressed: () async {
          final id = await key.currentState?.enregistrer(ref);
          if (id != null && ctx.mounted) Navigator.of(ctx).pop(id);
        },
      ),
    ],
  );
  if (id != null && context.mounted) {
    toastSucces('Candidature ajoutée au suivi.');
    context.go('/candidatures/$id');
  }
}

class _AjoutManuel extends StatefulWidget {
  const _AjoutManuel({super.key});

  @override
  State<_AjoutManuel> createState() => _AjoutManuelState();
}

class _AjoutManuelState extends State<_AjoutManuel> {
  final _entreprise = TextEditingController();
  final _poste = TextEditingController();
  final _lieu = TextEditingController();
  final _lien = TextEditingController();
  final _notes = TextEditingController();
  TypeContrat _type = TypeContrat.alternance;
  bool _dejaEnvoyee = true;
  DateTime? _date = DateTime(DateTime.now().year, DateTime.now().month);
  String? _erreur;

  Future<String?> enregistrer(WidgetRef ref) async {
    if (_entreprise.text.trim().isEmpty || _poste.text.trim().isEmpty) {
      setState(() => _erreur = 'Indique l\'entreprise et le poste.');
      return null;
    }
    final maintenant = DateTime.now();
    final date = _date == null
        ? maintenant
        : (_date!.year == maintenant.year && _date!.month == maintenant.month ? maintenant : DateTime(_date!.year, _date!.month, 15));
    return ref.read(repositoryProvider)!.creerCandidature(
          entreprise: _entreprise.text.trim(),
          poste: _poste.text.trim(),
          type: _type,
          lieu: _lieu.text.trim(),
          lien: _lien.text.trim(),
          statut: _dejaEnvoyee ? Statut.envoyee : Statut.aPostuler,
          date: date,
          notes: _notes.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final tel = context.estTelephone;
    Widget paire(Widget a, Widget b) => tel
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 16), b])
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      paire(JTextField(label: 'Entreprise', controller: _entreprise, autofocus: true), JTextField(label: 'Poste', controller: _poste)),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerLeft,
        child: JSegmented<TypeContrat>(
          items: const [(TypeContrat.alternance, 'Alternance'), (TypeContrat.stage, 'Stage')],
          value: _type,
          onChanged: (v) => setState(() => _type = v),
        ),
      ),
      const SizedBox(height: 16),
      paire(JTextField(label: 'Lieu', controller: _lieu, optional: true), JTextField(label: 'Lien de l\'offre', controller: _lien, optional: true, keyboardType: TextInputType.url)),
      const SizedBox(height: 16),
      JCheckbox(value: _dejaEnvoyee, onChanged: (v) => setState(() => _dejaEnvoyee = v), label: 'Candidature déjà envoyée', detail: 'Une relance sera proposée 7 jours après l\'envoi.'),
      if (_dejaEnvoyee) ...[
        const SizedBox(height: 12),
        SizedBox(width: 220, child: JMonthField(label: 'Envoyée en', value: _date, onChanged: (d) => setState(() => _date = d))),
      ],
      const SizedBox(height: 16),
      JTextArea(label: 'Notes', controller: _notes, optional: true, minLines: 2),
      if (_erreur != null) ...[const SizedBox(height: 10), Text(_erreur!, style: JText.small.copyWith(color: JColors.brique))],
    ]);
  }
}
