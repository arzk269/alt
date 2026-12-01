import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/cfa_repository.dart';
import '../../data/functions.dart';
import '../../data/models/cfa.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/popover.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import 'cfa_ui.dart';

class EquipeScreen extends ConsumerWidget {
  const EquipeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acces = ref.watch(accesCfaProvider);
    final membresAsync = ref.watch(membresProvider);
    final membres = membresAsync.valueOrNull ?? const <MembreCfa>[];
    final apprentis = ref.watch(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[];
    final moi = ref.watch(cfaRepositoryProvider)?.uid;
    final admin = acces?.admin ?? false;
    final sansCharge = apprentis.where((a) => a.chargeId == null).length;

    return JPage(
      maxWidth: 900,
      children: [
        JCartouche(
          titre: 'Équipe',
          reference: '${pluriel(membres.length, 'membre')}${sansCharge > 0 ? ' · ${pluriel(sansCharge, 'apprenti')} sans chargé de relations entreprises' : ''}',
          actions: [if (admin) JButton(label: 'Inviter un membre', icon: JIcons.ajouterPersonne, onPressed: () => inviterMembre(context, ref))],
        ),
        if (membresAsync.isLoading && membres.isEmpty)
          const JSkeletonPanel(lignes: 3)
        else
          JPanel(
            padding: EdgeInsets.zero,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < membres.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _LigneMembre(
                  membre: membres[i],
                  moi: membres[i].uid == moi,
                  admin: admin,
                  nbApprentis: apprentis.where((a) => a.chargeId == membres[i].uid).length,
                  dernierAdmin: membres[i].role == RoleCfa.admin && membres.where((m) => m.role == RoleCfa.admin).length == 1,
                ),
              ],
            ]),
          ),
        const SizedBox(height: 16),
        JPanel(
          color: JColors.surfaceAlt,
          borderColor: JColors.surfaceAlt,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Rôles', style: JText.h3),
            const SizedBox(height: 6),
            Text(
              'L\'administrateur du CFA gère l\'espace, les promos et l\'équipe. Le chargé de relations entreprises suit les apprentis, échange avec eux, publie des annonces et partage des offres. '
              'Tous deux voient l\'ensemble des apprentis et peuvent filtrer sur ceux qui leur sont attribués.',
              style: JText.small.copyWith(fontSize: 13.5),
            ),
          ]),
        ),
      ],
    );
  }
}

class _LigneMembre extends ConsumerWidget {
  const _LigneMembre({required this.membre, required this.moi, required this.admin, required this.nbApprentis, required this.dernierAdmin});
  final MembreCfa membre;
  final bool moi;
  final bool admin;
  final int nbApprentis;
  final bool dernierAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = membre;
    final cfaId = ref.watch(accesCfaProvider)?.cfaId ?? '';

    Future<void> changerRole(RoleCfa r) async {
      if (r == m.role) return;
      if (dernierAdmin) {
        toast('Il faut au moins un administrateur du CFA.');
        return;
      }
      try {
        await ref.read(cfaRepositoryProvider)!.changerRole(cfaId, m.uid, r);
        toastSucces('${m.nomComplet} est maintenant ${r.label.toLowerCase()}.');
      } catch (_) {
        toastErreur('Modification impossible.');
      }
    }

    Future<void> retirer() async {
      final ok = await confirmer(
        context,
        titre: 'Retirer ${m.nomComplet} de l\'équipe ?',
        message: 'Son accès à l\'espace est supprimé immédiatement. Ses apprentis restent suivis et peuvent être attribués à quelqu\'un d\'autre.',
        confirmer: 'Retirer',
        danger: true,
      );
      if (!ok) return;
      try {
        await ref.read(functionsProvider).retirerMembre(cfaId: cfaId, uid: m.uid);
        toastSucces('${m.nomComplet} ne fait plus partie de l\'équipe.');
      } catch (e) {
        toastErreur(messageErreur(e));
      }
    }

    final infos = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(moi ? '${m.nomComplet} (toi)' : m.nomComplet, style: JText.label, overflow: TextOverflow.ellipsis),
      Text([m.email, pluriel(nbApprentis, 'apprenti attribué', 'apprentis attribués')].where((s) => s.isNotEmpty).join(' · '), style: JText.small.copyWith(fontSize: 12.5), overflow: TextOverflow.ellipsis),
    ]);

    final role = admin && !moi
        ? SizedBox(
            width: 250,
            child: JSelect<RoleCfa>(options: [for (final r in RoleCfa.values) JOption(r, r.label)], value: m.role, onChanged: changerRole),
          )
        : JBadge(label: m.role.label, fg: m.role == RoleCfa.admin ? JColors.primaireFonce : JColors.graphite, bg: m.role == RoleCfa.admin ? JColors.primairePale : JColors.surfaceAlt);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: context.estTelephone
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                AvatarApprenti(initiales: m.initiales),
                const SizedBox(width: 10),
                Expanded(child: infos),
                if (admin && !moi) JIconButton(icon: JIcons.supprimer, tooltip: 'Retirer de l\'équipe', danger: true, onPressed: retirer),
              ]),
              const SizedBox(height: 8),
              role,
            ])
          : Row(children: [
              AvatarApprenti(initiales: m.initiales),
              const SizedBox(width: 12),
              Expanded(child: infos),
              const SizedBox(width: 12),
              role,
              if (admin) ...[
                const SizedBox(width: 6),
                SizedBox(width: 32, child: moi ? null : JIconButton(icon: JIcons.supprimer, tooltip: 'Retirer de l\'équipe', danger: true, onPressed: retirer)),
              ],
            ]),
    );
  }
}

/// Création d'un lien d'invitation pour un nouveau membre de l'équipe (valable 14 jours).
Future<void> inviterMembre(BuildContext context, WidgetRef ref) async {
  final acces = ref.read(accesCfaProvider);
  if (acces == null) return;
  await showJModal<void>(
    context: context,
    titre: 'Inviter un membre',
    sousTitre: 'Un lien personnel, valable 14 jours et utilisable une seule fois.',
    largeur: 520,
    builder: (_) => _FormMembre(cfaId: acces.cfaId),
  );
}

class _FormMembre extends ConsumerStatefulWidget {
  const _FormMembre({required this.cfaId});
  final String cfaId;

  @override
  ConsumerState<_FormMembre> createState() => _FormMembreState();
}

class _FormMembreState extends ConsumerState<_FormMembre> {
  RoleCfa _role = RoleCfa.charge;
  String? _code;
  bool _envoi = false;

  Future<void> _creer() async {
    setState(() => _envoi = true);
    try {
      final code = await ref.read(functionsProvider).creerCodeInvitation(cfaId: widget.cfaId, type: 'equipe', role: _role.name);
      if (mounted) setState(() => _code = code);
    } catch (e) {
      toastErreur(messageErreur(e));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    if (code != null) {
      final lien = lienInvitation(code);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Envoie ce lien à ton collègue. Il crée son compte (ou se connecte) puis rejoint l\'équipe en tant que ${_role.label.toLowerCase()}.', style: JText.body),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: JColors.primairePale, borderRadius: JRadius.control),
          child: SelectableText(lien, style: JText.body.copyWith(fontSize: 13, color: JColors.primaireFonce)),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          JButton(
            label: 'Copier le lien',
            icon: JIcons.lienCopie,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: lien));
              toastSucces('Lien copié.');
            },
          ),
          JButton.secondary(
            label: 'Code $code',
            icon: JIcons.copier,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              toastSucces('Code copié.');
            },
          ),
        ]),
        const SizedBox(height: 20),
        Align(alignment: Alignment.centerRight, child: JButton.secondary(label: 'Fermer', onPressed: () => Navigator.of(context).pop())),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Rôle', style: JText.label),
      const SizedBox(height: 8),
      JSegmented<RoleCfa>(items: [for (final r in RoleCfa.values) (r, r.label)], value: _role, onChanged: (r) => setState(() => _role = r)),
      const SizedBox(height: 10),
      Text(
        _role == RoleCfa.admin ? 'Accès complet, y compris la gestion de l\'équipe et des promos.' : 'Suivi des apprentis, échanges, annonces et offres.',
        style: JText.small,
      ),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        JButton(label: 'Créer le lien', icon: JIcons.lien, loading: _envoi, onPressed: _creer),
      ]),
    ]);
  }
}
