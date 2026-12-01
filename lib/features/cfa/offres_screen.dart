import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/cfa_repository.dart';
import '../../data/models/cfa.dart';
import '../../data/models/profil.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/popover.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import 'cfa_ui.dart';

const longueurMinOffre = 200;

class OffresCfaScreen extends ConsumerStatefulWidget {
  const OffresCfaScreen({super.key});

  @override
  ConsumerState<OffresCfaScreen> createState() => _OffresCfaScreenState();
}

class _OffresCfaScreenState extends ConsumerState<OffresCfaScreen> {
  bool _ouvert = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final demande = GoRouterState.of(context).uri.queryParameters['nouvelle'] == '1';
    if (!demande) {
      _ouvert = false;
      return;
    }
    if (_ouvert) return;
    _ouvert = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await partagerOffre(context, ref);
      if (mounted) context.go('/cfa/offres');
    });
  }

  @override
  Widget build(BuildContext context) {
    final offresAsync = ref.watch(offresEquipeProvider);
    final offres = offresAsync.valueOrNull ?? const <OffrePartagee>[];
    final apprentis = {for (final a in ref.watch(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[]) a.uid: a};

    return JPage(
      maxWidth: 1000,
      children: [
        JCartouche(
          titre: 'Offres partagées',
          reference: 'Les apprentis choisis la reçoivent dans Jalon et l\'analysent en un clic',
          actions: [JButton(label: 'Partager une offre', icon: JIcons.envoyer, onPressed: () => partagerOffre(context, ref))],
        ),
        if (offresAsync.isLoading && offres.isEmpty)
          const JSkeletonPanel(lignes: 4)
        else if (offres.isEmpty)
          JEmptyState(
            titre: 'Aucune offre partagée',
            message: 'Une entreprise partenaire cherche un apprenti ? Colle son offre et choisis à qui l\'envoyer. Chacun peut l\'analyser par rapport à son profil et préparer sa candidature.',
            action: JButton(label: 'Partager une offre', icon: JIcons.envoyer, onPressed: () => partagerOffre(context, ref)),
          )
        else
          for (final o in offres) ...[
            _CarteOffre(offre: o, apprentis: apprentis),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _CarteOffre extends ConsumerWidget {
  const _CarteOffre({required this.offre, required this.apprentis});
  final OffrePartagee offre;
  final Map<String, ApprentiSuivi> apprentis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offre;
    final noms = o.destinataires.map((u) => apprentis[u]?.nomComplet).whereType<String>().toList();
    final details = [o.type.label, if (o.lieu.isNotEmpty) o.lieu, if (o.createdAt != null) 'partagée ${relative(o.createdAt!)}', if (o.auteurNom.isNotEmpty) 'par ${o.auteurNom}'];

    Future<void> supprimer() async {
      final ok = await confirmer(context, titre: 'Retirer cette offre ?', message: 'Elle disparaîtra de l\'espace des apprentis qui ne l\'ont pas encore analysée.', confirmer: 'Retirer', danger: true);
      if (!ok) return;
      try {
        await ref.read(cfaRepositoryProvider)!.supprimerOffre(ref.read(accesCfaProvider)!.cfaId, o.id);
      } catch (_) {
        toastErreur('Suppression impossible.');
      }
    }

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.poste, style: JText.h3),
              Text(o.entreprise, style: JText.body.copyWith(color: JColors.graphite)),
              const SizedBox(height: 4),
              Text(details.join(' · '), style: JText.small.copyWith(fontSize: 12.5)),
            ]),
          ),
          JMenu(
            items: [
              JMenuItem('Modifier', () => partagerOffre(context, ref, offre: o), icon: JIcons.modifier),
              JMenuItem('Retirer l\'offre', supprimer, icon: JIcons.supprimer, danger: true),
            ],
            anchor: (toggle) => JIconButton(icon: JIcons.plusDActions, tooltip: 'Plus d\'actions', onPressed: toggle),
          ),
        ]),
        if (o.mot.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: JColors.surfaceAlt, borderRadius: JRadius.control),
            child: Text(o.mot, style: JText.body.copyWith(fontSize: 13.5, fontStyle: FontStyle.italic)),
          ),
        ],
        const SizedBox(height: 12),
        Row(children: [
          const Icon(JIcons.equipe, size: 14, color: JColors.gris),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              noms.isEmpty
                  ? 'Aucun destinataire'
                  : '${pluriel(noms.length, 'destinataire')} : ${noms.take(4).join(', ')}${noms.length > 4 ? ' et ${noms.length - 4} autres' : ''}',
              style: JText.small.copyWith(fontSize: 12.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Partage (ou modification) d'une offre auprès d'apprentis choisis.
Future<void> partagerOffre(BuildContext context, WidgetRef ref, {OffrePartagee? offre, List<String> destinataires = const []}) async {
  final acces = ref.read(accesCfaProvider);
  if (acces == null) return;
  await showJModal<void>(
    context: context,
    titre: offre == null ? 'Partager une offre' : 'Modifier l\'offre',
    sousTitre: 'Les apprentis choisis la retrouvent dans « Mon CFA », prête à être analysée.',
    largeur: 720,
    builder: (_) => _FormOffre(cfaId: acces.cfaId, offre: offre, destinatairesInitiaux: destinataires),
  );
}

class _FormOffre extends ConsumerStatefulWidget {
  const _FormOffre({required this.cfaId, this.offre, this.destinatairesInitiaux = const []});
  final String cfaId;
  final OffrePartagee? offre;
  final List<String> destinatairesInitiaux;

  @override
  ConsumerState<_FormOffre> createState() => _FormOffreState();
}

class _FormOffreState extends ConsumerState<_FormOffre> {
  late final _entreprise = TextEditingController(text: widget.offre?.entreprise ?? '');
  late final _poste = TextEditingController(text: widget.offre?.poste ?? '');
  late final _lieu = TextEditingController(text: widget.offre?.lieu ?? '');
  late final _lien = TextEditingController(text: widget.offre?.lien ?? '');
  late final _texte = TextEditingController(text: widget.offre?.texte ?? '');
  late final _mot = TextEditingController(text: widget.offre?.mot ?? '');
  late TypeContrat _type = widget.offre?.type ?? TypeContrat.alternance;
  late final Set<String> _choisis = {...?widget.offre?.destinataires, ...widget.destinatairesInitiaux};
  String _promo = '';
  bool _sansContrat = true;
  bool _envoi = false;
  bool _tente = false;

  @override
  void dispose() {
    for (final c in [_entreprise, _poste, _lieu, _lien, _texte, _mot]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _erreurTexte {
    final n = _texte.text.trim().length;
    if (n >= longueurMinOffre) return null;
    return n == 0 ? 'Colle le texte de l\'offre.' : 'Encore ${longueurMinOffre - n} caractères : l\'analyse a besoin de l\'offre complète.';
  }

  Future<void> _valider() async {
    setState(() => _tente = true);
    if (_entreprise.text.trim().isEmpty || _poste.text.trim().isEmpty || _erreurTexte != null) return;
    if (_choisis.isEmpty) {
      toastErreur('Choisis au moins un apprenti.');
      return;
    }
    final lien = _lien.text.trim();
    if (lien.isNotEmpty && !RegExp(r'^https?://\S+$').hasMatch(lien)) {
      toastErreur('Le lien doit commencer par http:// ou https://.');
      return;
    }
    setState(() => _envoi = true);
    try {
      await ref.read(cfaRepositoryProvider)!.partagerOffre(
            widget.cfaId,
            id: widget.offre?.id,
            entreprise: _entreprise.text.trim(),
            poste: _poste.text.trim(),
            texte: _texte.text.trim(),
            type: _type,
            lieu: _lieu.text.trim(),
            lien: lien,
            mot: _mot.text.trim(),
            destinataires: _choisis.toList(),
            auteurNom: nomAuteurConnecte(ref),
          );
      if (mounted) Navigator.of(context).pop();
      toastSucces(widget.offre == null ? 'Offre envoyée à ${pluriel(_choisis.length, 'apprenti')}.' : 'Offre mise à jour.');
    } catch (_) {
      toastErreur('Envoi impossible. Réessaie.');
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final telephone = context.estTelephone;
    final promos = (ref.watch(promosProvider).valueOrNull ?? const <Promo>[]).where((p) => !p.archivee).toList();
    final tous = ref.watch(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[];
    final visibles = tous.where((a) {
      if (_promo.isNotEmpty && a.promoId != _promo) return false;
      if (_sansContrat && a.situation == SituationApprenti.signe && !_choisis.contains(a.uid)) return false;
      return true;
    }).toList();
    final tousCoches = visibles.isNotEmpty && visibles.every((a) => _choisis.contains(a.uid));

    Widget duo(Widget a, Widget b) => telephone
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 14), b])
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      duo(
        JTextField(label: 'Entreprise', controller: _entreprise, autofocus: widget.offre == null, error: _tente && _entreprise.text.trim().isEmpty ? 'Indique l\'entreprise.' : null, onChanged: (_) => setState(() {})),
        JTextField(label: 'Poste', controller: _poste, error: _tente && _poste.text.trim().isEmpty ? 'Indique le poste.' : null, onChanged: (_) => setState(() {})),
      ),
      const SizedBox(height: 14),
      duo(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const JFieldLabel('Type de contrat'),
          JSegmented<TypeContrat>(items: [for (final t in TypeContrat.values) (t, t.label)], value: _type, onChanged: (t) => setState(() => _type = t)),
        ]),
        JTextField(label: 'Lieu', controller: _lieu, optional: true, hint: 'Toulouse (31)'),
      ),
      const SizedBox(height: 14),
      JTextArea(
        label: 'Texte de l\'offre',
        controller: _texte,
        minLines: 6,
        maxLines: 14,
        hint: 'Colle l\'annonce complète : missions, profil recherché, rythme d\'alternance…',
        helper: '${_texte.text.trim().length} caractères',
        error: _tente ? _erreurTexte : null,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      JTextField(label: 'Lien de l\'annonce', controller: _lien, optional: true, keyboardType: TextInputType.url, hint: 'https://…'),
      const SizedBox(height: 14),
      JTextArea(label: 'Un mot pour les apprentis', controller: _mot, optional: true, minLines: 2, maxLines: 4, hint: 'Entreprise partenaire, candidature avant vendredi.'),
      const SizedBox(height: 20),
      Row(children: [
        Expanded(child: Text('Destinataires', style: JText.h3)),
        Text(pluriel(_choisis.length, 'sélectionné'), style: JText.small.copyWith(color: _choisis.isEmpty ? JColors.gris : JColors.primaireFonce)),
      ]),
      const SizedBox(height: 10),
      duo(
        JSelect<String>(
          options: [const JOption('', 'Toutes les promos'), for (final p in promos) JOption(p.id, p.nom)],
          value: _promo,
          onChanged: (v) => setState(() => _promo = v),
        ),
        JSwitch(value: _sansContrat, label: 'Masquer les apprentis déjà sous contrat', onChanged: (v) => setState(() => _sansContrat = v)),
      ),
      const SizedBox(height: 10),
      Container(
        constraints: const BoxConstraints(maxHeight: 280),
        decoration: BoxDecoration(border: Border.all(color: JColors.trait), borderRadius: JRadius.control),
        child: visibles.isEmpty
            ? Padding(padding: const EdgeInsets.all(16), child: Text('Aucun apprenti dans cette sélection.', style: JText.small))
            : ListView(shrinkWrap: true, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
                JCheckbox(
                  value: tousCoches,
                  label: 'Tout sélectionner (${visibles.length})',
                  onChanged: (v) => setState(() {
                    if (v) {
                      _choisis.addAll(visibles.map((a) => a.uid));
                    } else {
                      _choisis.removeAll(visibles.map((a) => a.uid));
                    }
                  }),
                ),
                const Divider(height: 8),
                for (final a in visibles)
                  JCheckbox(
                    value: _choisis.contains(a.uid),
                    label: a.nomComplet,
                    detail: '${nomPromo(a.promoId, promos)} · ${a.situation.label}',
                    onChanged: (v) => setState(() {
                      if (v) {
                        _choisis.add(a.uid);
                      } else {
                        _choisis.remove(a.uid);
                      }
                    }),
                  ),
              ]),
      ),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        Flexible(
          child: JButton(
            label: widget.offre != null ? 'Enregistrer' : (_choisis.isEmpty ? 'Envoyer' : 'Envoyer à ${pluriel(_choisis.length, 'apprenti')}'),
            icon: JIcons.envoyer,
            loading: _envoi,
            onPressed: _valider,
          ),
        ),
      ]),
    ]);
  }
}
