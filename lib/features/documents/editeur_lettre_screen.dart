import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../core/format.dart';
import '../../data/functions.dart';
import '../../data/models/candidature.dart';
import '../../data/models/cv.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import 'documents_actions.dart';
import 'pdf/lm_pdf.dart';

enum _Vue { modifier, apercu }

/// Tournures qui sonnent creux ou « générées » : on les signale sans bloquer.
const _formulesCreuses = {
  'je me permets': 'Formule d\'ouverture usée',
  'n\'hésitez pas': 'Formule creuse en fin de lettre',
  'dynamique et motivé': 'Qualités non prouvées',
  'dynamique et motivée': 'Qualités non prouvées',
  'passionné': 'À prouver par un exemple plutôt qu\'à affirmer',
  'passionnée': 'À prouver par un exemple plutôt qu\'à affirmer',
  'vif intérêt': 'Formule toute faite',
  'en adéquation': 'Formule toute faite',
  'force de proposition': 'Formule toute faite',
};

List<String> verifierLettre(String texte, String entreprise) {
  final t = texte.toLowerCase();
  final mots = texte.split(RegExp(r'\s+')).where((m) => m.isNotEmpty).length;
  return [
    if (mots > 0 && mots < 180) 'Lettre courte ($mots mots) : vise 250 à 330 mots.',
    if (mots > 420) 'Lettre longue ($mots mots) : les recruteurs lisent rarement au-delà de 350 mots.',
    if (texte.contains('—') || texte.contains('–')) 'Tirets longs : remplace-les par une virgule ou un point.',
    if (entreprise.trim().isNotEmpty && !t.contains(entreprise.trim().toLowerCase())) 'Le nom de l\'entreprise n\'apparaît pas dans le texte.',
    for (final e in _formulesCreuses.entries)
      if (t.contains(e.key)) '« ${majuscule(e.key)} » : ${e.value.toLowerCase()}.',
  ];
}

class EditeurLettreScreen extends ConsumerStatefulWidget {
  const EditeurLettreScreen({super.key, required this.candidatureId});
  final String candidatureId;

  @override
  ConsumerState<EditeurLettreScreen> createState() => _EditeurLettreScreenState();
}

class _EditeurLettreScreenState extends ConsumerState<EditeurLettreScreen> {
  final _objet = TextEditingController();
  final _destinataire = TextEditingController();
  final _texte = TextEditingController();
  bool _initialise = false;
  bool _enregistre = true;
  DateTime? _le;
  Timer? _sauvegarde;
  Timer? _rendu;
  JalonRepository? _repo;
  _Vue _vue = _Vue.modifier;
  List<Uint8List> _pages = const [];
  bool _regeneration = false;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(repositoryProvider);
  }

  @override
  void dispose() {
    _sauvegarde?.cancel();
    _rendu?.cancel();
    if (!_enregistre) _sauver();
    _objet.dispose();
    _destinataire.dispose();
    _texte.dispose();
    super.dispose();
  }

  LettreMotivation get _lettre => LettreMotivation(objet: _objet.text.trim(), destinataire: _destinataire.text.trim(), texte: _texte.text.trim());

  void _charger(LettreMotivation l) {
    _objet.text = l.objet;
    _destinataire.text = l.destinataire;
    _texte.text = l.texte;
    WidgetsBinding.instance.addPostFrameCallback((_) => _planifierRendu(immediat: true));
  }

  void _modifie() {
    setState(() => _enregistre = false);
    _sauvegarde?.cancel();
    _sauvegarde = Timer(const Duration(milliseconds: 900), _sauver);
    _planifierRendu();
  }

  Future<void> _sauver() async {
    final repo = _repo;
    if (repo == null) return;
    try {
      await repo.sauverLettre(widget.candidatureId, _lettre);
      _enregistre = true;
      if (mounted) setState(() => _le = DateTime.now());
    } catch (_) {
      toastErreur('Enregistrement impossible. Vérifie ta connexion.');
    }
  }

  void _planifierRendu({bool immediat = false}) {
    _rendu?.cancel();
    _rendu = Timer(Duration(milliseconds: immediat ? 0 : 700), _rendre);
  }

  Future<void> _rendre() async {
    final profil = ref.read(profilProvider).valueOrNull;
    final c = ref.read(candidatureProvider(widget.candidatureId)).valueOrNull;
    if (profil == null || c == null) return;
    try {
      final octets = await genererLmPdf(profil: profil, lettre: _lettre, entreprise: c.entreprise);
      final images = <Uint8List>[];
      await for (final page in Printing.raster(octets, dpi: 144)) {
        images.add(await page.toPng());
      }
      if (mounted) setState(() => _pages = images);
    } catch (_) {
      // Aperçu facultatif.
    }
  }

  Future<void> _regenerer(Candidature c) async {
    var ton = 'standard';
    var longueur = 'standard';
    final texteOffre = TextEditingController();
    final sansOffre = c.texteOffre.trim().isEmpty && (c.analyse?.texteOffre ?? '').trim().isEmpty;
    final ok = await showJModal<bool>(
      context: context,
      titre: 'Réécrire la lettre',
      sousTitre: 'Le texte actuel sera remplacé. Tes modifications seront perdues.',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const JFieldLabel('Ton'),
          JSegmented<String>(items: const [('standard', 'Standard'), ('direct', 'Direct'), ('chaleureux', 'Chaleureux')], value: ton, onChanged: (v) => set(() => ton = v)),
          const SizedBox(height: 16),
          const JFieldLabel('Longueur'),
          JSegmented<String>(items: const [('courte', 'Courte'), ('standard', 'Standard'), ('longue', 'Longue')], value: longueur, onChanged: (v) => set(() => longueur = v)),
          if (sansOffre) ...[
            const SizedBox(height: 16),
            JTextArea(
              label: 'Texte de l\'offre',
              controller: texteOffre,
              helper: 'Cette candidature n\'a pas le texte de l\'offre. Colle-le pour que la lettre y réponde.',
              minLines: 6,
              maxLines: 12,
            ),
          ],
        ]),
      ),
      actions: (ctx) => [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop(false)),
        JButton(label: 'Réécrire', onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    if (ok != true) return;
    if (sansOffre) {
      final t = texteOffre.text.trim();
      if (t.length < 200) {
        toastErreur('Colle le texte complet de l\'offre (200 caractères au moins).');
        return;
      }
      await ref.read(repositoryProvider)!.majCandidature(c.id, {'texteOffre': t});
    }
    setState(() => _regeneration = true);
    try {
      _sauvegarde?.cancel();
      final r = await ref.read(functionsProvider).regenererLettre(candidatureId: c.id, ton: ton, longueur: longueur);
      if (!mounted) return;
      _charger(LettreMotivation.fromJson(r));
      setState(() {
        _enregistre = true;
        _le = DateTime.now();
      });
      toastSucces('Nouvelle version prête. Relis-la et personnalise-la.');
    } catch (e) {
      toastErreur(messageErreur(e));
    } finally {
      if (mounted) setState(() => _regeneration = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.candidatureId;
    final c = ref.watch(candidatureProvider(id)).valueOrNull;
    final lm = ref.watch(lettreProvider(id));
    final profil = ref.watch(profilProvider).valueOrNull;

    if (!_initialise) {
      if (lm.isLoading || c == null || profil == null) {
        return const JPage(children: [JSkeletonPanel(lignes: 3), SizedBox(height: 16), JSkeletonPanel(lignes: 8)]);
      }
      _initialise = true;
      final l = lm.valueOrNull;
      _charger(l ?? LettreMotivation(objet: 'Candidature : ${c.poste}', destinataire: 'Madame, Monsieur,'));
    }
    final cand = c!;
    final mots = _texte.text.split(RegExp(r'\s+')).where((m) => m.isNotEmpty).length;
    final alertes = verifierLettre(_texte.text, cand.entreprise);
    final ordinateur = context.estOrdinateur;

    final edition = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JTextField(label: 'Objet', controller: _objet, onChanged: (_) => _modifie()),
          const SizedBox(height: 14),
          JTextField(label: 'Formule d\'appel', controller: _destinataire, hint: 'Madame, Monsieur,', onChanged: (_) => _modifie()),
          const SizedBox(height: 14),
          JFieldLabel('Texte', trailing: Text('$mots mots', style: JText.monoSmall.copyWith(color: mots > 420 || (mots > 0 && mots < 180) ? JColors.ambre : JColors.gris))),
          Stack(children: [
            JTextArea(controller: _texte, minLines: 16, maxLines: 40, hint: 'Un paragraphe par idée, séparés par une ligne vide.', onChanged: (_) => _modifie()),
            if (_regeneration)
              Positioned.fill(
                child: Container(
                  color: JColors.surface.withValues(alpha: 0.85),
                  alignment: Alignment.center,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [const JSpinner(), const SizedBox(width: 10), Text('Rédaction en cours…', style: JText.body)]),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          Text('La formule de politesse et ta signature sont ajoutées automatiquement dans le PDF.', style: JText.small),
        ]),
      ),
      if (alertes.isNotEmpty) ...[
        const SizedBox(height: 16),
        JPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JPanelHeader(titre: 'À relire', badge: JBadge(label: '${alertes.length}', fg: JColors.ambre, bg: JColors.amberPale, mono: true)),
            for (final a in alertes)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 6, right: 10), child: SizedBox(width: 6, height: 6, child: ColoredBox(color: JColors.ambre))),
                  Expanded(child: Text(a, style: JText.body.copyWith(fontSize: 13.5))),
                ]),
              ),
          ]),
        ),
      ],
    ]);

    final apercu = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const JMonoLabel('Aperçu A4'),
      const SizedBox(height: 10),
      if (_pages.isEmpty)
        AspectRatio(aspectRatio: 210 / 297, child: Container(color: JColors.surface, child: const Center(child: JSpinner())))
      else
        for (final (i, png) in _pages.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: JColors.trait),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
            ),
            child: Image.memory(png, gaplessPlayback: true, filterQuality: FilterQuality.medium, semanticLabel: 'Aperçu de la lettre, page ${i + 1}'),
          ),
        ],
    ]);

    return JPage(
      maxWidth: 1360,
      children: [
        JCartouche(
          retour: JLink(label: '← ${cand.entreprise}', onTap: () => context.go('/candidatures/$id'), style: JText.small.copyWith(fontSize: 13)),
          titre: 'Lettre pour ${cand.entreprise}',
          reference: cand.poste,
          etat: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: _enregistre ? JColors.vert : JColors.ambre)),
            const SizedBox(width: 6),
            Text(_enregistre ? (_le == null ? 'Enregistrée' : 'Enregistrée à ${heure(_le!)}') : 'Modifications en cours', style: JText.monoSmall),
          ]),
          actions: [
            JButton.ghost(label: 'Réécrire', icon: JIcons.annuler, onPressed: _regeneration ? null : () => _regenerer(cand)),
            JButton.secondary(
              label: 'Copier',
              icon: JIcons.copier,
              onPressed: () async {
                final l = _lettre;
                await Clipboard.setData(ClipboardData(text: [l.destinataire, l.texte].where((s) => s.isNotEmpty).join('\n\n')));
                toastSucces('Texte copié. Colle-le dans le formulaire ou ton email.');
              },
            ),
            JButton(label: 'Télécharger le PDF', icon: JIcons.telecharger, onPressed: () => telechargerLettre(ref, candidatureId: id, entreprise: cand.entreprise, lettre: _lettre)),
          ],
        ),
        if (ordinateur)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: edition),
            const SizedBox(width: 24),
            Expanded(flex: 5, child: apercu),
          ])
        else ...[
          JSegmented<_Vue>(items: const [(_Vue.modifier, 'Modifier'), (_Vue.apercu, 'Aperçu')], value: _vue, onChanged: (v) => setState(() => _vue = v)),
          const SizedBox(height: 16),
          if (_vue == _Vue.modifier) edition else apercu,
        ],
      ],
    );
  }
}
