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
import 'panneau_candidatures.dart';

enum _Onglet { candidatures, echanges, notes }

class ApprentiCfaScreen extends ConsumerStatefulWidget {
  const ApprentiCfaScreen({super.key, required this.uid});
  final String uid;

  @override
  ConsumerState<ApprentiCfaScreen> createState() => _ApprentiCfaScreenState();
}

class _ApprentiCfaScreenState extends ConsumerState<ApprentiCfaScreen> {
  _Onglet _onglet = _Onglet.candidatures;
  bool _ongletLu = false;
  CandidatureSuivie? _aPropos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ongletLu) return;
    _ongletLu = true;
    final o = GoRouterState.of(context).uri.queryParameters['onglet'];
    if (o == 'echanges') _onglet = _Onglet.echanges;
    if (o == 'notes') _onglet = _Onglet.notes;
  }

  void _ecrireAPropos(CandidatureSuivie c) => setState(() {
        _aPropos = c;
        _onglet = _Onglet.echanges;
      });

  @override
  Widget build(BuildContext context) {
    final acces = ref.watch(accesCfaProvider);
    final suiviAsync = ref.watch(suiviProvider(widget.uid));
    final a = suiviAsync.valueOrNull;
    final promos = ref.watch(promosProvider).valueOrNull ?? const <Promo>[];
    final membres = ref.watch(membresProvider).valueOrNull ?? const <MembreCfa>[];
    final espace = ref.watch(espaceCfaProvider).valueOrNull;
    final candidatures = ref.watch(candidaturesSuiviesProvider(widget.uid)).valueOrNull ?? const <CandidatureSuivie>[];
    final notes = ref.watch(notesProvider(widget.uid)).valueOrNull ?? const <NoteInterne>[];
    final retour = JLink(label: '← Tableau de bord', onTap: () => context.go('/cfa'), style: JText.small.copyWith(fontSize: 13));

    if (suiviAsync.isLoading && a == null) {
      return const JPage(children: [JSkeletonPanel(lignes: 2), SizedBox(height: 16), JSkeletonPanel(lignes: 6)]);
    }
    if (a == null || acces == null) {
      return JPage(children: [
        JCartouche(titre: 'Apprenti introuvable', retour: retour),
        const JEmptyState(titre: 'Cette fiche n\'est plus disponible', message: 'L\'apprenti a peut-être retiré son accord de suivi. Son historique n\'est plus partagé avec le CFA.'),
      ]);
    }

    final alertes = alertesDe(a, promo: promoDe(a.promoId, promos), seuilJours: espace?.seuilInactiviteJours ?? 21);
    final onglets = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTabs<_Onglet>(
        items: const [(_Onglet.candidatures, 'Candidatures'), (_Onglet.echanges, 'Échanges'), (_Onglet.notes, 'Notes internes')],
        value: _onglet,
        compteurs: {_Onglet.candidatures: candidatures.length, _Onglet.echanges: a.nonLuCfa, _Onglet.notes: notes.length},
        onChanged: (o) => setState(() => _onglet = o),
      ),
      const SizedBox(height: 16),
      switch (_onglet) {
        _Onglet.candidatures => candidatures.isEmpty
            ? const JEmptyState(titre: 'Aucune candidature', message: 'Les candidatures apparaîtront ici dès que l\'apprenti en ajoutera dans Jalon.')
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final c in candidatures) ...[
                  CarteCandidatureSuivie(uid: a.uid, c: c, deplie: true, onRemarque: _ecrireAPropos),
                  const SizedBox(height: 10),
                ],
              ]),
        _Onglet.echanges => JPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Échanges avec ${a.prenom.isEmpty ? a.nomComplet : a.prenom}', style: JText.h3),
              Text('Visibles par l\'apprenti, qui est prévenu par email.', style: JText.small),
              const SizedBox(height: 8),
              const Divider(height: 1),
              FilMessages(
                cfaId: acces.cfaId,
                apprentiUid: a.uid,
                auteur: AuteurMessage.cfa,
                auteurNom: nomAuteurConnecte(ref),
                candidatureId: _aPropos?.id,
                candidatureLibelle: _aPropos == null ? '' : '${_aPropos!.entreprise} · ${_aPropos!.poste}',
              ),
            ]),
          ),
        _Onglet.notes => _Notes(cfaId: acces.cfaId, uid: a.uid, notes: notes),
      },
    ]);

    final cote = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _PanneauSuivi(a: a, alertes: alertes),
      const SizedBox(height: 16),
      _PanneauInfos(a: a, cfaId: acces.cfaId, promos: promos, membres: membres),
    ]);

    return JPage(
      maxWidth: 1180,
      children: [
        JCartouche(
          titre: a.nomComplet,
          retour: retour,
          reference: [nomPromo(a.promoId, promos), if (a.titre.isNotEmpty) a.titre].join(' · '),
          etat: PastilleSituationCliquable(apprenti: a),
          actions: [
            JButton.secondary(label: 'Écrire', icon: JIcons.message, onPressed: () => setState(() => _onglet = _Onglet.echanges)),
          ],
        ),
        if (context.estOrdinateur)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 8, child: onglets),
            const SizedBox(width: 20),
            Expanded(flex: 4, child: cote),
          ])
        else ...[
          cote,
          const SizedBox(height: 20),
          onglets,
        ],
      ],
    );
  }
}

class _PanneauSuivi extends StatelessWidget {
  const _PanneauSuivi({required this.a, required this.alertes});
  final ApprentiSuivi a;
  final List<Alerte> alertes;

  @override
  Widget build(BuildContext context) {
    Widget chiffre(String libelle, int v) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$v', style: JText.h2.copyWith(fontFeatures: JText.monoValue.fontFeatures)),
            Text(libelle, style: JText.small.copyWith(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
          ),
        );
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Suivi'),
        if (a.situation == SituationApprenti.signe) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: JColors.vertPale, borderRadius: JRadius.control),
            child: Row(children: [
              const Icon(JIcons.valider, size: 18, color: JColors.vert),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.entrepriseSignee.isEmpty ? 'Contrat signé' : a.entrepriseSignee, style: JText.label.copyWith(color: JColors.vert)),
                  if (a.posteSigne.isNotEmpty || a.signeLe != null)
                    Text([a.posteSigne, if (a.signeLe != null) 'le ${dateCourte(a.signeLe!)}'].where((s) => s.isNotEmpty).join(' · '), style: JText.small.copyWith(fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
        ],
        Row(children: [
          chiffre('Candidatures', a.nbCandidatures),
          chiffre('Envoyées', a.nbEnvoyees),
          chiffre('Entretiens', a.nbEntretiens),
          chiffre('Refus', a.nbRefus),
        ]),
        const SizedBox(height: 12),
        Text(
          a.derniereActivite == null ? 'Aucune activité pour l\'instant' : 'Dernière activité ${relative(a.derniereActivite!)}',
          style: JText.small.copyWith(fontSize: 12.5),
        ),
        if (alertes.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          for (final al in alertes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 2), child: Icon(JIcons.info, size: 14, color: al.gravite >= 3 ? JColors.danger : JColors.ambre)),
                const SizedBox(width: 8),
                Expanded(child: LigneAlerte(alerte: al)),
              ]),
            ),
        ],
      ]),
    );
  }
}

class _PanneauInfos extends ConsumerWidget {
  const _PanneauInfos({required this.a, required this.cfaId, required this.promos, required this.membres});
  final ApprentiSuivi a;
  final String cfaId;
  final List<Promo> promos;
  final List<MembreCfa> membres;

  Future<void> _maj(WidgetRef ref, Map<String, Object?> champs, String message) async {
    try {
      await ref.read(cfaRepositoryProvider)!.majSuivi(cfaId, a.uid, champs);
      toastSucces(message);
    } catch (_) {
      toastErreur('Modification impossible. Réessaie.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Informations'),
        if (a.email.isNotEmpty) _Info(icon: JIcons.email, texte: a.email, copiable: true),
        if (a.telephone.isNotEmpty) _Info(icon: JIcons.telephone, texte: a.telephone, copiable: true),
        if (a.ville.isNotEmpty) _Info(icon: JIcons.drapeau, texte: a.ville),
        if (a.recherche.isNotEmpty) _Info(icon: JIcons.cible, texte: a.recherche),
        if (a.rejointLe != null) _Info(icon: JIcons.calendrier, texte: 'Suivi partagé depuis le ${dateCourte(a.rejointLe!)}'),
        const SizedBox(height: 12),
        JSelect<String>(
          label: 'Chargé de relations entreprises',
          hint: 'Non attribué',
          options: [const JOption('', 'Non attribué'), for (final m in membres) JOption(m.uid, m.nomComplet, detail: m.role.label)],
          value: a.chargeId ?? '',
          onChanged: (v) => _maj(ref, {'chargeId': v.isEmpty ? null : v}, v.isEmpty ? 'Attribution retirée.' : 'Apprenti attribué à ${nomCharge(v, membres)}.'),
        ),
        const SizedBox(height: 12),
        JSelect<String>(
          label: 'Promo',
          options: [for (final p in promos.where((p) => !p.archivee || p.id == a.promoId)) JOption(p.id, p.nom, detail: p.formation.isEmpty ? null : p.formation)],
          value: a.promoId.isEmpty ? null : a.promoId,
          onChanged: (v) => _maj(ref, {'promoId': v}, 'Promo modifiée.'),
        ),
      ]),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.texte, this.copiable = false});
  final IconData icon;
  final String texte;
  final bool copiable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 15, color: JColors.gris)),
        const SizedBox(width: 10),
        Expanded(child: copiable ? SelectableText(texte, style: JText.body.copyWith(fontSize: 13.5)) : Text(texte, style: JText.body.copyWith(fontSize: 13.5))),
      ]),
    );
  }
}

class _Notes extends ConsumerStatefulWidget {
  const _Notes({required this.cfaId, required this.uid, required this.notes});
  final String cfaId;
  final String uid;
  final List<NoteInterne> notes;

  @override
  ConsumerState<_Notes> createState() => _NotesState();
}

class _NotesState extends ConsumerState<_Notes> {
  final _texte = TextEditingController();
  bool _envoi = false;

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _ajouter() async {
    final t = _texte.text.trim();
    if (t.isEmpty) return;
    setState(() => _envoi = true);
    try {
      await ref.read(cfaRepositoryProvider)!.ajouterNote(widget.cfaId, widget.uid, texte: t, auteurNom: nomAuteurConnecte(ref));
      _texte.clear();
    } catch (_) {
      toastErreur('Note non enregistrée. Réessaie.');
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  Future<void> _supprimer(NoteInterne n) async {
    final ok = await confirmer(context, titre: 'Supprimer cette note ?', message: 'Elle sera effacée pour toute l\'équipe.', confirmer: 'Supprimer', danger: true);
    if (!ok) return;
    try {
      await ref.read(cfaRepositoryProvider)!.supprimerNote(widget.cfaId, widget.uid, n.id);
    } catch (_) {
      toastErreur('Suppression impossible.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final moi = ref.watch(cfaRepositoryProvider)?.uid;
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(JIcons.bouclier, size: 15, color: JColors.gris),
          const SizedBox(width: 8),
          Expanded(child: Text('Visibles uniquement par l\'équipe du CFA, jamais par l\'apprenti.', style: JText.small)),
        ]),
        const SizedBox(height: 12),
        JTextArea(controller: _texte, hint: 'Point d\'étape, appel passé, piste d\'entreprise…', minLines: 2, maxLines: 6, onChanged: (_) => setState(() {})),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: JButton(label: 'Ajouter la note', icon: JIcons.note, size: JButtonSize.small, loading: _envoi, onPressed: _texte.text.trim().isEmpty ? null : _ajouter),
        ),
        if (widget.notes.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(height: 1),
          for (final n in widget.notes)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text([n.auteurNom, if (n.createdAt != null) relative(n.createdAt!)].where((s) => s.isNotEmpty).join(' · '), style: JText.small.copyWith(fontSize: 12)),
                    const SizedBox(height: 3),
                    SelectableText(n.texte, style: JText.body),
                  ]),
                ),
                if (n.auteurUid == moi) JIconButton(icon: JIcons.supprimer, tooltip: 'Supprimer', size: 28, onPressed: () => _supprimer(n)),
              ]),
            ),
        ],
      ]),
    );
  }
}
