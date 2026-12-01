import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/cfa_repository.dart';
import '../../data/models/cfa.dart';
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

enum _Onglet { echanges, annonces }

class AnnoncesScreen extends ConsumerStatefulWidget {
  const AnnoncesScreen({super.key});

  @override
  ConsumerState<AnnoncesScreen> createState() => _AnnoncesScreenState();
}

class _AnnoncesScreenState extends ConsumerState<AnnoncesScreen> {
  _Onglet _onglet = _Onglet.echanges;
  String? _selection;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final q = GoRouterState.of(context).uri.queryParameters;
    if (q['onglet'] == 'annonces') _onglet = _Onglet.annonces;
  }

  @override
  Widget build(BuildContext context) {
    final fils = ref.watch(filsProvider).valueOrNull ?? const <Fil>[];
    final annonces = ref.watch(annoncesEquipeProvider).valueOrNull ?? const <Annonce>[];
    final nonLus = fils.fold<int>(0, (n, f) => n + f.nonLuCfa);

    return JPage(
      maxWidth: 1200,
      children: [
        JCartouche(
          titre: 'Messages et annonces',
          reference: 'Échanges individuels avec les apprentis et annonces aux promos',
          actions: [
            if (_onglet == _Onglet.annonces)
              JButton(label: 'Nouvelle annonce', icon: JIcons.annonce, onPressed: () => ouvrirNouvelleAnnonce(context, ref))
            else
              JButton(label: 'Nouveau message', icon: JIcons.message, onPressed: _nouveauMessage),
          ],
        ),
        JTabs<_Onglet>(
          items: const [(_Onglet.echanges, 'Échanges'), (_Onglet.annonces, 'Annonces')],
          value: _onglet,
          compteurs: {_Onglet.echanges: nonLus, _Onglet.annonces: annonces.length},
          onChanged: (o) => setState(() => _onglet = o),
        ),
        const SizedBox(height: 16),
        if (_onglet == _Onglet.echanges) _Echanges(fils: fils, selection: _selection, onSelection: _selectionner) else _Annonces(annonces: annonces),
      ],
    );
  }

  void _selectionner(String uid) {
    if (context.estOrdinateur) {
      setState(() => _selection = uid);
    } else {
      context.go('/cfa/apprentis/$uid?onglet=echanges');
    }
  }

  Future<void> _nouveauMessage() async {
    final apprentis = ref.read(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[];
    if (apprentis.isEmpty) {
      toast('Aucun apprenti n\'a encore rejoint l\'espace.');
      return;
    }
    String? choisi;
    final ok = await showJModal<bool>(
      context: context,
      titre: 'Nouveau message',
      sousTitre: 'Choisis l\'apprenti à qui écrire.',
      largeur: 460,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => JSelect<String>(
          label: 'Apprenti',
          hint: 'Choisir un apprenti',
          options: [for (final a in apprentis) JOption(a.uid, a.nomComplet, detail: a.email)],
          value: choisi,
          onChanged: (v) => setLocal(() => choisi = v),
        ),
      ),
      actions: (ctx) => [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop(false)),
        JButton(label: 'Continuer', onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    if (ok == true && choisi != null && mounted) _selectionner(choisi!);
  }
}

class _Echanges extends ConsumerWidget {
  const _Echanges({required this.fils, required this.selection, required this.onSelection});
  final List<Fil> fils;
  final String? selection;
  final ValueChanged<String> onSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apprentis = {for (final a in ref.watch(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[]) a.uid: a};
    final visibles = fils.where((f) => apprentis.containsKey(f.apprentiUid)).toList();
    final selectionne = selection != null ? apprentis[selection] : null;

    final liste = visibles.isEmpty
        ? const JEmptyState(
            titre: 'Aucun échange pour l\'instant',
            message: 'Écris à un apprenti depuis sa fiche ou avec « Nouveau message ». Il reçoit une notification et peut te répondre depuis Jalon.',
          )
        : JPanel(
            padding: EdgeInsets.zero,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < visibles.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _LigneFil(fil: visibles[i], apprenti: apprentis[visibles[i].apprentiUid]!, actif: visibles[i].apprentiUid == selection, onTap: () => onSelection(visibles[i].apprentiUid)),
              ],
            ]),
          );

    if (!context.estOrdinateur) return liste;

    final conversation = selectionne == null
        ? JPanel(
            child: SizedBox(
              height: 240,
              child: Center(child: Text('Choisis une conversation à gauche.', style: JText.small.copyWith(fontSize: 14))),
            ),
          )
        : JPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                AvatarApprenti(initiales: selectionne.initiales),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(selectionne.nomComplet, style: JText.h3, overflow: TextOverflow.ellipsis),
                    Text(selectionne.situation.label, style: JText.small.copyWith(fontSize: 12.5)),
                  ]),
                ),
                JButton.ghost(label: 'Fiche', size: JButtonSize.small, trailingIcon: JIcons.droite, onPressed: () => context.go('/cfa/apprentis/${selectionne.uid}')),
              ]),
              const SizedBox(height: 12),
              const Divider(height: 1),
              FilMessages(
                key: ValueKey(selectionne.uid),
                cfaId: ref.watch(accesCfaProvider)!.cfaId,
                apprentiUid: selectionne.uid,
                auteur: AuteurMessage.cfa,
                auteurNom: nomAuteurConnecte(ref),
                hauteurMax: 520,
              ),
            ]),
          );

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 360, child: liste),
      const SizedBox(width: 16),
      Expanded(child: conversation),
    ]);
  }
}

class _LigneFil extends StatelessWidget {
  const _LigneFil({required this.fil, required this.apprenti, required this.actif, required this.onTap});
  final Fil fil;
  final ApprentiSuivi apprenti;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nonLu = fil.nonLuCfa > 0;
    return InkWell(
      onTap: onTap,
      child: Container(
        color: actif ? JColors.primairePale : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AvatarApprenti(initiales: apprenti.initiales),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(apprenti.nomComplet, style: JText.label.copyWith(fontWeight: nonLu ? FontWeight.w700 : FontWeight.w500), overflow: TextOverflow.ellipsis)),
                if (fil.derniereActivite != null) Text(relative(fil.derniereActivite!), style: JText.small.copyWith(fontSize: 11.5)),
              ]),
              const SizedBox(height: 2),
              Row(children: [
                Expanded(
                  child: Text(
                    '${fil.dernierAuteur == AuteurMessage.cfa ? 'Vous : ' : ''}${fil.dernierMessage}',
                    style: JText.small.copyWith(fontSize: 12.5, color: nonLu ? JColors.encre : JColors.gris),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (nonLu) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(color: JColors.primaire, borderRadius: BorderRadius.circular(10)),
                    child: Text('${fil.nonLuCfa}', style: JText.label.copyWith(fontSize: 11, color: Colors.white)),
                  ),
                ],
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Annonces extends ConsumerWidget {
  const _Annonces({required this.annonces});
  final List<Annonce> annonces;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (annonces.isEmpty) {
      return JEmptyState(
        titre: 'Aucune annonce publiée',
        message: 'Une annonce s\'adresse à une ou plusieurs promos : forum entreprises, rappel de calendrier, conseil. Tu vois qui l\'a lue.',
        action: JButton(label: 'Écrire une annonce', icon: JIcons.annonce, onPressed: () => ouvrirNouvelleAnnonce(context, ref)),
      );
    }
    final promos = ref.watch(promosProvider).valueOrNull ?? const <Promo>[];
    final apprentis = ref.watch(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final a in annonces) ...[
        _CarteAnnonce(annonce: a, promos: promos, destinataires: apprentis.where((x) => a.pourTous || a.cibles.contains(x.promoId)).length),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

class _CarteAnnonce extends ConsumerStatefulWidget {
  const _CarteAnnonce({required this.annonce, required this.promos, required this.destinataires});
  final Annonce annonce;
  final List<Promo> promos;
  final int destinataires;

  @override
  ConsumerState<_CarteAnnonce> createState() => _CarteAnnonceState();
}

class _CarteAnnonceState extends ConsumerState<_CarteAnnonce> {
  bool _deplie = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.annonce;
    final cibles = a.pourTous ? 'Toutes les promos' : a.cibles.map((id) => nomPromo(id, widget.promos)).join(', ');
    final long = a.texte.length > 280 || '\n'.allMatches(a.texte).length > 3;
    final lues = a.nbLectures.clamp(0, widget.destinataires == 0 ? a.nbLectures : widget.destinataires);
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.titre, style: JText.h3),
              const SizedBox(height: 2),
              Text([cibles, if (a.auteurNom.isNotEmpty) a.auteurNom, if (a.createdAt != null) relative(a.createdAt!)].join(' · '), style: JText.small.copyWith(fontSize: 12.5)),
            ]),
          ),
          JMenu(
            items: [JMenuItem('Supprimer', _supprimer, icon: JIcons.supprimer, danger: true)],
            anchor: (toggle) => JIconButton(icon: JIcons.plusDActions, tooltip: 'Plus d\'actions', onPressed: toggle),
          ),
        ]),
        const SizedBox(height: 10),
        Text(a.texte, style: JText.body, maxLines: _deplie ? null : 4, overflow: _deplie ? null : TextOverflow.ellipsis),
        if (long) ...[const SizedBox(height: 4), JLink(label: _deplie ? 'Réduire' : 'Lire la suite', onTap: () => setState(() => _deplie = !_deplie))],
        const SizedBox(height: 12),
        Row(children: [
          const Icon(JIcons.oeil, size: 14, color: JColors.gris),
          const SizedBox(width: 6),
          Text(
            widget.destinataires == 0 ? 'Aucun apprenti concerné pour l\'instant' : 'Lue par $lues sur ${widget.destinataires}',
            style: JText.small.copyWith(fontSize: 12.5),
          ),
          if (widget.destinataires > 0) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 90,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: lues / widget.destinataires, minHeight: 4, backgroundColor: JColors.surfaceAlt, valueColor: const AlwaysStoppedAnimation(JColors.primaire)),
              ),
            ),
          ],
        ]),
      ]),
    );
  }

  Future<void> _supprimer() async {
    final ok = await confirmer(context, titre: 'Supprimer cette annonce ?', message: 'Elle disparaîtra de l\'espace des apprentis.', confirmer: 'Supprimer', danger: true);
    if (!ok) return;
    try {
      await ref.read(cfaRepositoryProvider)!.supprimerAnnonce(ref.read(accesCfaProvider)!.cfaId, widget.annonce.id);
      toastSucces('Annonce supprimée.');
    } catch (_) {
      toastErreur('Suppression impossible. Réessaie.');
    }
  }
}

/// Rédaction d'une annonce, ouverte depuis le tableau de bord ou la page Messages.
Future<void> ouvrirNouvelleAnnonce(BuildContext context, WidgetRef ref, {String? promoId}) async {
  final acces = ref.read(accesCfaProvider);
  if (acces == null) return;
  final promos = (ref.read(promosProvider).valueOrNull ?? const <Promo>[]).where((p) => !p.archivee).toList();
  await showJModal<void>(
    context: context,
    titre: 'Nouvelle annonce',
    sousTitre: 'Visible dans l\'espace « Mon CFA » des apprentis concernés.',
    largeur: 600,
    builder: (_) => _Redaction(cfaId: acces.cfaId, promos: promos, promoInitiale: promoId),
  );
}

class _Redaction extends ConsumerStatefulWidget {
  const _Redaction({required this.cfaId, required this.promos, this.promoInitiale});
  final String cfaId;
  final List<Promo> promos;
  final String? promoInitiale;

  @override
  ConsumerState<_Redaction> createState() => _RedactionState();
}

class _RedactionState extends ConsumerState<_Redaction> {
  final _titre = TextEditingController();
  final _texte = TextEditingController();
  late final Set<String> _cibles = {if (widget.promoInitiale != null) widget.promoInitiale!};
  bool _envoi = false;
  bool _tente = false;

  @override
  void dispose() {
    _titre.dispose();
    _texte.dispose();
    super.dispose();
  }

  Future<void> _publier() async {
    setState(() => _tente = true);
    if (_titre.text.trim().isEmpty || _texte.text.trim().isEmpty) return;
    setState(() => _envoi = true);
    try {
      await ref.read(cfaRepositoryProvider)!.publierAnnonce(
            widget.cfaId,
            titre: _titre.text.trim(),
            texte: _texte.text.trim(),
            cibles: _cibles.toList(),
            auteurNom: nomAuteurConnecte(ref),
          );
      if (mounted) Navigator.of(context).pop();
      toastSucces('Annonce publiée.');
    } catch (_) {
      toastErreur('Publication impossible. Réessaie.');
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toutes = _cibles.isEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(
        label: 'Titre',
        controller: _titre,
        autofocus: true,
        maxLength: 150,
        hint: 'Forum entreprises le 12 mars',
        error: _tente && _titre.text.trim().isEmpty ? 'Ajoute un titre.' : null,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      JTextArea(
        label: 'Message',
        controller: _texte,
        minLines: 5,
        maxLines: 12,
        error: _tente && _texte.text.trim().isEmpty ? 'Écris le message.' : null,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      const JFieldLabel('Destinataires'),
      JCheckbox(value: toutes, label: 'Toutes les promos', onChanged: (_) => setState(_cibles.clear)),
      for (final p in widget.promos)
        JCheckbox(
          value: _cibles.contains(p.id),
          label: p.nom,
          detail: p.formation.isEmpty ? null : p.formation,
          onChanged: (v) => setState(() {
            if (v) {
              _cibles.add(p.id);
            } else {
              _cibles.remove(p.id);
            }
          }),
        ),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        JButton(label: 'Publier', icon: JIcons.envoyer, loading: _envoi, onPressed: _publier),
      ]),
    ]);
  }
}
