import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/cfa_repository.dart';
import '../../data/functions.dart';
import '../../data/models/cfa.dart';
import '../../data/models/candidature.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/popover.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../documents/cv_builder.dart';
import '../documents/pdf/templates.dart';
import 'candidature_screen.dart';
import 'candidatures_screen.dart';

enum _Etape { offre, analyse, documents }

class NouvelleCandidatureScreen extends ConsumerStatefulWidget {
  const NouvelleCandidatureScreen({super.key, this.analyseInitiale, this.offreId});

  /// Permet d'ouvrir directement l'étape d'analyse (tests et reprise).
  final Analyse? analyseInitiale;

  /// Offre partagée par le CFA, utilisée pour préremplir le texte.
  final String? offreId;

  @override
  ConsumerState<NouvelleCandidatureScreen> createState() => _NouvelleCandidatureScreenState();
}

class _NouvelleCandidatureScreenState extends ConsumerState<NouvelleCandidatureScreen> {
  _Etape _etape = _Etape.offre;
  final _lien = TextEditingController();
  final _texte = TextEditingController();
  String? _rechercheId;
  String? _erreur;
  bool _enCours = false;
  Analyse? _analyse;
  String? _templateId;

  @override
  void initState() {
    super.initState();
    final a = widget.analyseInitiale;
    if (a != null) {
      _analyse = a;
      _etape = _Etape.analyse;
    }
    if (widget.offreId != null) _preremplirAvecOffre(widget.offreId!);
  }

  OffrePartagee? _offreCfa;

  Future<void> _preremplirAvecOffre(String id) async {
    try {
      final offres = await ref.read(offresRecuesProvider.future);
      final o = offres.where((o) => o.id == id).firstOrNull;
      if (o == null || !mounted) return;
      setState(() {
        _offreCfa = o;
        if (_texte.text.trim().isEmpty) _texte.text = o.texte;
        if (_lien.text.trim().isEmpty) _lien.text = o.lien;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _lien.dispose();
    _texte.dispose();
    super.dispose();
  }

  Recherche? get _recherche {
    final p = ref.read(profilProvider).valueOrNull;
    if (p == null) return null;
    final actives = p.recherchesActives;
    if (actives.isEmpty) return null;
    return actives.firstWhere((r) => r.id == _rechercheId, orElse: () => actives.first);
  }

  Future<void> _analyser() async {
    final lien = _lien.text.trim();
    final texte = _texte.text.trim();
    if (texte.length < 200) {
      setState(() => _erreur = 'Le texte est trop court pour être analysé. Copie l\'offre entière, missions et profil recherché compris.');
      return;
    }
    setState(() {
      _erreur = null;
      _enCours = true;
    });
    try {
      final a = await ref.read(functionsProvider).analyserOffre(
            lien: lien,
            texte: texte,
            rechercheId: _recherche?.id,
          );
      if (!mounted) return;
      setState(() {
        _analyse = a;
        _etape = _Etape.analyse;
        _templateId ??= ref.read(profilProvider).valueOrNull?.templateCv;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _erreur = messageErreur(e));
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _generer() async {
    final a = _analyse;
    if (a == null) return;
    setState(() {
      _etape = _Etape.documents;
      _erreur = null;
    });
    try {
      final r = await ref.read(functionsProvider).genererDocuments(analyseId: a.id, templateId: _templateId ?? templatesCv.first.id, rechercheId: _recherche?.id);
      if (!mounted) return;
      toastSucces('CV et lettre prêts. Relis-les avant d\'envoyer.');
      context.go('/candidatures/${r.candidatureId}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _etape = _Etape.analyse;
        _erreur = messageErreur(e);
      });
    }
  }

  Future<void> _enregistrerSansDocuments() async {
    final a = _analyse;
    if (a == null) return;
    final repo = ref.read(repositoryProvider)!;
    final id = await repo.creerCandidature(
      entreprise: a.entreprise.isEmpty ? 'Entreprise' : a.entreprise,
      poste: a.poste.isEmpty ? 'Poste' : a.poste,
      type: _recherche?.type ?? TypeContrat.alternance,
      lieu: a.infos.lieu,
      lien: a.lien,
      rechercheId: _recherche?.id,
    );
    await repo.majCandidature(id, {'analyse': a.toJson(), 'source': SourceCandidature.analyse.name, 'texteOffre': a.texteOffre});
    if (mounted) context.go('/candidatures/$id');
    toast('Candidature enregistrée sans documents.');
  }

  void _recommencer() => setState(() {
        _analyse = null;
        _etape = _Etape.offre;
        _erreur = null;
        _lien.clear();
        _texte.clear();
      });

  @override
  Widget build(BuildContext context) {
    return JPage(
      maxWidth: 880,
      children: [
        JCartouche(
          retour: JLink(label: '← Candidatures', onTap: () => context.go('/candidatures'), style: JText.small.copyWith(fontSize: 13)),
          titre: 'Nouvelle candidature',
          reference: 'Analyse de l\'offre, puis CV et lettre adaptés',
        ),
        _Etapes(etape: _etape),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: JMotion.base,
          child: switch (_etape) {
            _Etape.offre => _enCours ? const _Progression(key: ValueKey('a'), messages: _messagesAnalyse) : _formulaireOffre(),
            _Etape.analyse => _resultat(),
            _Etape.documents => const _Progression(key: ValueKey('g'), messages: _messagesGeneration),
          },
        ),
      ],
    );
  }

  Widget _formulaireOffre() {
    final profil = ref.watch(profilProvider).valueOrNull;
    final usage = ref.watch(usageProvider).valueOrNull;
    final actives = profil?.recherchesActives ?? const <Recherche>[];
    final restantes = usage == null ? null : (usage.limite - usage.analyses).clamp(0, usage.limite);

    return JPanel(
      key: const ValueKey('offre'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'L\'offre', sousTitre: 'Copie tout le texte de l\'annonce : intitulé, missions, profil recherché, lieu et dates.'),
        if (_offreCfa != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: JColors.primairePale, borderRadius: JRadius.control),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(JIcons.ecole, size: 16, color: JColors.primaireFonce),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${_offreCfa!.poste} chez ${_offreCfa!.entreprise}, partagée par ${_offreCfa!.auteurNom.isEmpty ? 'ton CFA' : _offreCfa!.auteurNom}.${_offreCfa!.mot.isEmpty ? '' : ' « ${_offreCfa!.mot} »'}',
                  style: JText.body.copyWith(fontSize: 13.5, color: JColors.primaireFonce),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
        ],
        JTextArea(
          label: 'Texte de l\'offre',
          controller: _texte,
          hint: 'Colle ici le texte complet de l\'annonce…',
          minLines: 9,
          maxLines: 20,
          onChanged: (_) => setState(() => _erreur = null),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            _texte.text.trim().length < 200 ? '${_texte.text.trim().length} / 200 caractères minimum' : '${_texte.text.trim().length} caractères',
            style: JText.monoSmall.copyWith(color: _texte.text.trim().length < 200 ? JColors.gris : JColors.vert),
          ),
        ),
        const SizedBox(height: 12),
        JTextField(
          label: 'Lien de l\'annonce',
          controller: _lien,
          optional: true,
          hint: 'https://…',
          helper: 'Pour retrouver l\'annonce plus tard. Jalon n\'ouvre pas ce lien, il analyse uniquement le texte collé.',
          keyboardType: TextInputType.url,
          prefixIcon: JIcons.lien,
        ),
        if (_erreur != null) ...[const SizedBox(height: 12), _Alerte(texte: _erreur!)],
        if (actives.length > 1) ...[
          const SizedBox(height: 16),
          JSelect<String>(
            label: 'Pour quelle recherche ?',
            value: _recherche?.id,
            options: [for (final r in actives) JOption(r.id, r.type.label, detail: disponibiliteDe(r))],
            onChanged: (id) => setState(() => _rechercheId = id),
          ),
        ] else if (actives.isEmpty) ...[
          const SizedBox(height: 16),
          _Alerte(
            texte: 'Aucune recherche active dans ton profil : la note ne tiendra pas compte de tes dates et de ta zone.',
            neutre: true,
            action: JLink(label: 'Compléter le profil', onTap: () => context.go('/profil')),
          ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            JButton(label: 'Analyser l\'offre', icon: JIcons.flecheDroite, size: JButtonSize.large, onPressed: restantes == 0 ? null : _analyser),
            if (restantes != null)
              Text(restantes == 0 ? 'Limite mensuelle atteinte' : '$restantes analyse${restantes > 1 ? 's' : ''} restante${restantes > 1 ? 's' : ''} ce mois-ci', style: JText.monoSmall),
          ],
        ),
        const Divider(height: 32),
        Row(children: [
          Expanded(child: Text('Déjà postulé ailleurs, ou pas besoin d\'analyse\u00a0?', style: JText.small)),
          JButton.ghost(label: 'Ajouter manuellement', onPressed: () => ajouterManuellement(context, ref)),
        ]),
      ]),
    );
  }

  Widget _resultat() {
    final a = _analyse!;
    final tel = context.estTelephone;
    return Column(key: const ValueKey('analyse'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(a.poste.isEmpty ? 'Poste non précisé' : a.poste, style: JText.h2),
          const SizedBox(height: 2),
          Text([a.entreprise, a.infos.lieu].where((s) => s.isNotEmpty).join(' · '), style: JText.small.copyWith(fontSize: 14)),
          const SizedBox(height: 18),
          CoteScore(score: a.score),
          if (a.aDesIncompatibilites) ...[
            const SizedBox(height: 14),
            const _Alerte(texte: 'Au moins un critère bloquant semble incompatible avec ta recherche. Vérifie avant de postuler.'),
          ],
          if (a.bloquants.isNotEmpty) ...[const SizedBox(height: 18), Bloquants(bloquants: a.bloquants)],
          const SizedBox(height: 18),
          CompetencesAnalyse(trouvees: a.competencesTrouvees, manquantes: a.competencesManquantes),
          if (a.pointsForts.isNotEmpty) ...[
            const SizedBox(height: 18),
            const JMonoLabel('Ce que le CV va mettre en avant'),
            const SizedBox(height: 8),
            for (final p in a.pointsForts)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 7, right: 10), child: SizedBox(width: 8, height: 2, child: ColoredBox(color: JColors.rouge))),
                  Expanded(child: Text(p, style: JText.body.copyWith(fontSize: 14))),
                ]),
              ),
          ],
          if (a.notes.isNotEmpty) _DetailNote(notes: a.notes),
        ]),
      ),
      const SizedBox(height: 20),
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const JPanelHeader(titre: 'Modèle de CV', sousTitre: 'Les cinq modèles passent les logiciels de tri (ATS). Tu pourras changer après.'),
          LayoutBuilder(builder: (context, c) {
            final colonnes = c.maxWidth > 700 ? 3 : (c.maxWidth > 420 ? 2 : 1);
            final largeur = (c.maxWidth - (colonnes - 1) * 10) / colonnes;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final t in templatesCv)
                SizedBox(width: largeur, child: ChoixTemplate(template: t, choisi: (_templateId ?? templatesCv.first.id) == t.id, onTap: () => setState(() => _templateId = t.id))),
            ]);
          }),
          if (_erreur != null) ...[const SizedBox(height: 14), _Alerte(texte: _erreur!)],
          const SizedBox(height: 20),
          if (tel)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              JButton(label: 'Générer le CV et la lettre', icon: JIcons.fichier, size: JButtonSize.large, onPressed: _generer),
              const SizedBox(height: 10),
              JButton.secondary(label: 'Enregistrer sans documents', onPressed: _enregistrerSansDocuments),
              const SizedBox(height: 6),
              JButton.ghost(label: 'Analyser une autre offre', onPressed: _recommencer),
            ])
          else
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              JButton(label: 'Générer le CV et la lettre', icon: JIcons.fichier, size: JButtonSize.large, onPressed: _generer),
              JButton.secondary(label: 'Enregistrer sans documents', onPressed: _enregistrerSansDocuments),
              JButton.ghost(label: 'Analyser une autre offre', onPressed: _recommencer),
            ]),
        ]),
      ),
    ]);
  }
}

class _DetailNote extends StatefulWidget {
  const _DetailNote({required this.notes});
  final List<NoteCritere> notes;

  @override
  State<_DetailNote> createState() => _DetailNoteState();
}

class _DetailNoteState extends State<_DetailNote> {
  bool _ouvert = false;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 14),
      Align(
        alignment: Alignment.centerLeft,
        child: JButton.ghost(
          label: _ouvert ? 'Masquer le détail de la note' : 'Voir le détail de la note',
          trailingIcon: _ouvert ? JIcons.flecheHaut : JIcons.basculeBas,
          size: JButtonSize.small,
          onPressed: () => setState(() => _ouvert = !_ouvert),
        ),
      ),
      if (_ouvert) ...[const SizedBox(height: 10), NotesCriteres(notes: widget.notes)],
    ]);
  }
}

class ChoixTemplate extends StatefulWidget {
  const ChoixTemplate({super.key, required this.template, required this.choisi, required this.onTap});
  final TemplateCv template;
  final bool choisi;
  final VoidCallback onTap;

  @override
  State<ChoixTemplate> createState() => _ChoixTemplateState();
}

class _ChoixTemplateState extends State<ChoixTemplate> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.template;
    return Semantics(
      button: true,
      selected: widget.choisi,
      label: 'Modèle ${t.nom}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: JMotion.fast,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.choisi ? JColors.surface : (_hover ? JColors.surface : JColors.papier),
              borderRadius: JRadius.control,
              border: Border.all(color: widget.choisi ? JColors.encre : (_hover ? JColors.traitFort : JColors.trait), width: widget.choisi ? 1.5 : 1),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              MiniatureTemplate(template: t),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(t.nom, style: JText.bodyStrong)),
                    if (widget.choisi) const Icon(JIcons.valider, size: 15, color: JColors.rouge),
                  ]),
                  const SizedBox(height: 2),
                  Text(t.pourQui, style: JText.small.copyWith(fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Schéma de page en traits fins : donne l'allure du modèle sans prétendre être un aperçu.
class MiniatureTemplate extends StatelessWidget {
  const MiniatureTemplate({super.key, required this.template});
  final TemplateCv template;

  @override
  Widget build(BuildContext context) => SizedBox(width: 38, height: 52, child: CustomPaint(painter: _MiniaturePainter(template)));
}

class _MiniaturePainter extends CustomPainter {
  _MiniaturePainter(this.t);
  final TemplateCv t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    canvas.drawRect(Offset.zero & size, Paint()
      ..style = PaintingStyle.stroke
      ..color = JColors.traitFort
      ..strokeWidth = 0.8);
    final accent = Color(t.accent.toInt());
    final ligne = Paint()
      ..color = JColors.traitFort
      ..strokeWidth = 1.2;
    final centre = t.enteteCentre;
    final g = 5.0;
    final d = size.width - 5;
    void barre(double y, double l, Paint p) {
      final x0 = centre ? (size.width - l) / 2 : g;
      canvas.drawLine(Offset(x0, y), Offset(x0 + l, y), p);
    }

    barre(7, 18, Paint()
      ..color = JColors.encre
      ..strokeWidth = 2.4);
    barre(11.5, 22, ligne);
    var y = 17.0;
    for (var i = 0; i < 4; i++) {
      final titre = Paint()
        ..color = accent
        ..strokeWidth = 1.4;
      switch (t.styleTitre) {
        case StyleTitre.cartouche:
          canvas.drawLine(Offset(g, y - 2), Offset(d, y - 2), Paint()
            ..color = JColors.encre
            ..strokeWidth = 0.6);
          canvas.drawLine(Offset(g, y), Offset(g + 10, y), titre);
        case StyleTitre.classique:
          canvas.drawLine(Offset(g, y), Offset(g + 12, y), titre);
          canvas.drawLine(Offset(g, y + 1.6), Offset(d, y + 1.6), Paint()
            ..color = accent
            ..strokeWidth = 0.5);
        case StyleTitre.recherche:
          canvas.drawLine(Offset(g, y), Offset(g + 14, y), titre);
        case StyleTitre.compact:
          canvas.drawLine(Offset(g, y), Offset(g + 11, y), titre);
        case StyleTitre.terrain:
          canvas.drawRect(Rect.fromLTWH(g, y - 1.2, d - g, 2.6), Paint()..color = accent.withValues(alpha: 0.18));
          canvas.drawLine(Offset(g + 1, y), Offset(g + 11, y), titre);
      }
      y += 3.6;
      canvas.drawLine(Offset(g, y), Offset(d - 2, y), ligne);
      y += 3;
      canvas.drawLine(Offset(g, y), Offset(d - 8, y), ligne);
      y += 5;
    }
  }

  @override
  bool shouldRepaint(_MiniaturePainter old) => old.t.id != t.id;
}

class _Etapes extends StatelessWidget {
  const _Etapes({required this.etape});
  final _Etape etape;

  @override
  Widget build(BuildContext context) {
    const libelles = ['Offre', 'Analyse', 'Documents'];
    return Row(children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) Expanded(child: Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 10), color: i <= etape.index ? JColors.encre : JColors.trait)),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: i < etape.index ? JColors.encre : (i == etape.index ? JColors.rouge : Colors.transparent),
              border: Border.all(color: i <= etape.index ? Colors.transparent : JColors.traitFort),
              borderRadius: JRadius.small,
            ),
            child: i < etape.index
                ? const Icon(JIcons.valider, size: 13, color: Colors.white)
                : Text('0${i + 1}', style: JText.monoLabel.copyWith(fontSize: 10, color: i == etape.index ? Colors.white : JColors.gris)),
          ),
          const SizedBox(width: 8),
          Text(libelles[i], style: JText.label.copyWith(color: i <= etape.index ? JColors.encre : JColors.gris)),
        ]),
      ],
    ]);
  }
}

const _messagesAnalyse = [
  'Lecture de l\'offre',
  'Repérage des compétences demandées',
  'Comparaison avec ton profil',
  'Vérification des critères bloquants',
  'Calcul de la note',
];

const _messagesGeneration = [
  'Choix des expériences les plus pertinentes',
  'Réécriture des points clés',
  'Rédaction de la lettre',
  'Relecture',
  'Mise en page',
];

class _Progression extends StatefulWidget {
  const _Progression({super.key, required this.messages});
  final List<String> messages;

  @override
  State<_Progression> createState() => _ProgressionState();
}

class _ProgressionState extends State<_Progression> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (_i < widget.messages.length - 1) setState(() => _i++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JPanel(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JJalonBar(valeur: (_i + 1) / (widget.messages.length + 1), segments: 12),
          const SizedBox(height: 22),
          for (var k = 0; k < widget.messages.length; k++)
            AnimatedOpacity(
              duration: JMotion.base,
              opacity: k <= _i ? 1 : 0.35,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  SizedBox(
                    width: 22,
                    child: k < _i
                        ? const Icon(JIcons.valider, size: 15, color: JColors.vert)
                        : (k == _i ? const JSpinner(size: 13) : Text('0${k + 1}', style: JText.monoSmall)),
                  ),
                  const SizedBox(width: 8),
                  Text(widget.messages[k], style: JText.body.copyWith(fontSize: 14, color: k <= _i ? JColors.encre : JColors.gris)),
                ]),
              ),
            ),
          const SizedBox(height: 6),
          Text('Compte entre 15 et 40 secondes. Tu peux rester sur cette page.', style: JText.small),
        ]),
      ),
    );
  }
}

class _Alerte extends StatelessWidget {
  const _Alerte({required this.texte, this.neutre = false, this.action});
  final String texte;
  final bool neutre;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final fg = neutre ? JColors.ambre : JColors.danger;
    final bg = neutre ? JColors.amberPale : JColors.dangerPale;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: bg, borderRadius: JRadius.control, border: Border(left: BorderSide(color: fg, width: 3))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(JIcons.info, size: 15, color: fg),
        const SizedBox(width: 10),
        Expanded(child: Text(texte, style: JText.body.copyWith(fontSize: 13.5, color: JColors.encre))),
        if (action != null) ...[const SizedBox(width: 10), action!],
      ]),
    );
  }
}
