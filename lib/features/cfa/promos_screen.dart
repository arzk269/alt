import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/telechargement.dart';
import '../../data/cfa_repository.dart';
import '../../data/functions.dart';
import '../../data/models/cfa.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/month_field.dart';
import '../../ui/popover.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import 'cfa_ui.dart';

final _regexEmail = RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}');

/// Adresses trouvées dans un texte collé.
List<String> emailsDansTexte(String texte) => {for (final m in _regexEmail.allMatches(texte)) m.group(0)!.toLowerCase()}.toList();

/// Adresses trouvées dans un fichier importé : CSV, texte ou classeur Excel (.xlsx).
List<String> emailsDansFichier(Uint8List octets) {
  final zip = octets.length > 4 && octets[0] == 0x50 && octets[1] == 0x4B;
  if (zip) {
    try {
      final archive = ZipDecoder().decodeBytes(octets);
      final textes = StringBuffer();
      for (final f in archive.files) {
        if (f.isFile && f.name.startsWith('xl/') && f.name.endsWith('.xml')) {
          textes.writeln(utf8.decode(f.content, allowMalformed: true));
        }
      }
      return emailsDansTexte(textes.toString());
    } catch (_) {
      return const [];
    }
  }
  return emailsDansTexte(utf8.decode(octets, allowMalformed: true));
}

class PromosScreen extends ConsumerWidget {
  const PromosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promosAsync = ref.watch(promosProvider);
    final promos = promosAsync.valueOrNull ?? const <Promo>[];
    final apprentis = ref.watch(apprentisSuivisProvider).valueOrNull ?? const <ApprentiSuivi>[];
    final invites = ref.watch(invitesProvider).valueOrNull ?? const <Invite>[];
    final actives = promos.where((p) => !p.archivee).toList();
    final archivees = promos.where((p) => p.archivee).toList();
    final admin = ref.watch(accesCfaProvider)?.admin ?? false;

    return JPage(
      maxWidth: 1000,
      children: [
        JCartouche(
          titre: 'Promos et invitations',
          reference: 'Chaque apprenti rejoint sa promo par lien, par code ou par email, puis donne son accord',
          actions: [if (admin) JButton(label: 'Nouvelle promo', icon: JIcons.nouvelle, onPressed: () => editerPromo(context, ref))],
        ),
        if (promosAsync.isLoading && promos.isEmpty)
          const JSkeletonPanel(lignes: 4)
        else if (promos.isEmpty)
          JEmptyState(
            titre: 'Aucune promo pour l\'instant',
            message: admin
                ? 'Crée une promo par formation et par année (par exemple « BTS CPI 2025-2027 »). Tu obtiens un lien d\'invitation à partager.'
                : 'L\'administrateur du CFA crée les promos. Elles apparaîtront ici avec leur lien d\'invitation.',
            action: admin ? JButton(label: 'Créer une promo', icon: JIcons.nouvelle, onPressed: () => editerPromo(context, ref)) : null,
          )
        else ...[
          for (final p in actives) ...[
            _CartePromo(
              promo: p,
              apprentis: apprentis.where((a) => a.promoId == p.id).toList(),
              invites: invites.where((i) => i.promoId == p.id && !i.rejoint).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (archivees.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Promos archivées', style: JText.h3.copyWith(color: JColors.gris)),
            const SizedBox(height: 10),
            for (final p in archivees) ...[
              _CartePromo(promo: p, apprentis: apprentis.where((a) => a.promoId == p.id).toList(), invites: const []),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ],
    );
  }
}

class _CartePromo extends ConsumerStatefulWidget {
  const _CartePromo({required this.promo, required this.apprentis, required this.invites});
  final Promo promo;
  final List<ApprentiSuivi> apprentis;
  final List<Invite> invites;

  @override
  ConsumerState<_CartePromo> createState() => _CartePromoState();
}

class _CartePromoState extends ConsumerState<_CartePromo> {
  bool _generation = false;
  bool _invitesVisibles = false;

  String get _cfaId => ref.read(accesCfaProvider)!.cfaId;

  Future<void> _genererCode({bool remplacer = false}) async {
    if (remplacer) {
      final ok = await confirmer(
        context,
        titre: 'Créer un nouveau lien ?',
        message: 'L\'ancien lien et l\'ancien code ne fonctionneront plus. Les apprentis déjà inscrits ne sont pas concernés.',
        confirmer: 'Créer un nouveau lien',
      );
      if (!ok) return;
    }
    setState(() => _generation = true);
    try {
      await ref.read(functionsProvider).creerCodeInvitation(cfaId: _cfaId, type: 'apprenti', promoId: widget.promo.id);
    } catch (e) {
      toastErreur(messageErreur(e));
    } finally {
      if (mounted) setState(() => _generation = false);
    }
  }

  Future<void> _archiver(bool archivee) async {
    try {
      await ref.read(cfaRepositoryProvider)!.majPromo(_cfaId, widget.promo.id, {'archivee': archivee});
      toastSucces(archivee ? 'Promo archivée.' : 'Promo réactivée.');
    } catch (_) {
      toastErreur('Modification impossible.');
    }
  }

  Future<void> _supprimer() async {
    if (widget.apprentis.isNotEmpty) {
      toast('Cette promo compte des apprentis. Archive-la plutôt.');
      return;
    }
    final ok = await confirmer(context, titre: 'Supprimer « ${widget.promo.nom} » ?', message: 'Le lien d\'invitation sera désactivé.', confirmer: 'Supprimer', danger: true);
    if (!ok) return;
    try {
      await ref.read(cfaRepositoryProvider)!.supprimerPromo(_cfaId, widget.promo.id);
    } catch (_) {
      toastErreur('Suppression impossible.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.promo;
    final signes = widget.apprentis.where((a) => a.situation == SituationApprenti.signe).length;
    final details = [
      if (p.formation.isNotEmpty) p.formation,
      if (p.rentree != null) 'Rentrée ${moisAnnee(p.rentree!, capitale: false)}',
    ];

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.nom, style: JText.h2),
              if (details.isNotEmpty) Text(details.join(' · '), style: JText.small),
            ]),
          ),
          if (ref.watch(accesCfaProvider)?.admin ?? false)
            JMenu(
            items: [
              JMenuItem('Modifier', () => editerPromo(context, ref, promo: p), icon: JIcons.modifier),
              JMenuItem(p.archivee ? 'Réactiver' : 'Archiver', () => _archiver(!p.archivee), icon: JIcons.boite),
              JMenuItem('Supprimer', _supprimer, icon: JIcons.supprimer, danger: true),
            ],
            anchor: (toggle) => JIconButton(icon: JIcons.plusDActions, tooltip: 'Plus d\'actions', onPressed: toggle),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          JBadge(label: pluriel(widget.apprentis.length, 'apprenti inscrit', 'apprentis inscrits'), icon: JIcons.equipe),
          if (widget.apprentis.isNotEmpty) JBadge(label: '$signes sur ${widget.apprentis.length} avec contrat', fg: JColors.vert, bg: JColors.vertPale),
          if (widget.invites.isNotEmpty) JBadge(label: pluriel(widget.invites.length, 'invitation en attente', 'invitations en attente'), fg: JColors.ambre, bg: JColors.amberPale),
        ]),
        if (!p.archivee) ...[
          const SizedBox(height: 16),
          if (p.code.isEmpty)
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              JButton(label: 'Créer le lien d\'invitation', icon: JIcons.lien, loading: _generation, onPressed: () => _genererCode()),
              Text('Un lien et un code à partager avec la promo.', style: JText.small),
            ])
          else
            _BlocInvitation(code: p.code, generation: _generation, onRegenerer: () => _genererCode(remplacer: true)),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            JButton.secondary(label: 'Inviter par email', icon: JIcons.importer, onPressed: () => inviterParEmail(context, ref, p)),
            if (widget.invites.isNotEmpty)
              JButton.ghost(
                label: _invitesVisibles ? 'Masquer les invitations' : 'Voir les invitations en attente',
                trailingIcon: _invitesVisibles ? JIcons.flecheHaut : JIcons.basculeBas,
                onPressed: () => setState(() => _invitesVisibles = !_invitesVisibles),
              ),
          ]),
          if (_invitesVisibles && widget.invites.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(border: Border.all(color: JColors.trait), borderRadius: JRadius.control),
              child: Column(children: [
                for (var i = 0; i < widget.invites.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                    child: Row(children: [
                      Expanded(child: Text(widget.invites[i].email, style: JText.body.copyWith(fontSize: 13.5), overflow: TextOverflow.ellipsis)),
                      if (widget.invites[i].createdAt != null) Text(relative(widget.invites[i].createdAt!), style: JText.small.copyWith(fontSize: 12)),
                      JIconButton(
                        icon: JIcons.fermer,
                        tooltip: 'Retirer l\'invitation',
                        size: 28,
                        onPressed: () => ref.read(cfaRepositoryProvider)!.supprimerInvite(_cfaId, widget.invites[i].email),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          ],
        ],
      ]),
    );
  }
}

class _BlocInvitation extends StatelessWidget {
  const _BlocInvitation({required this.code, required this.generation, required this.onRegenerer});
  final String code;
  final bool generation;
  final VoidCallback onRegenerer;

  @override
  Widget build(BuildContext context) {
    final lien = lienInvitation(code);
    Future<void> copier(String t, String quoi) async {
      await Clipboard.setData(ClipboardData(text: t));
      toastSucces('$quoi copié.');
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: JColors.primairePale, borderRadius: JRadius.control),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(JIcons.lien, size: 15, color: JColors.primaireFonce),
          const SizedBox(width: 8),
          Expanded(child: SelectableText(lien, style: JText.body.copyWith(fontSize: 13, color: JColors.primaireFonce), maxLines: 1)),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          JButton(label: 'Copier le lien', icon: JIcons.lienCopie, size: JButtonSize.small, onPressed: () => copier(lien, 'Lien')),
          JButton.secondary(label: 'Code $code', icon: JIcons.copier, size: JButtonSize.small, onPressed: () => copier(code, 'Code')),
          JButton.ghost(label: 'Nouveau lien', size: JButtonSize.small, loading: generation, onPressed: onRegenerer),
        ]),
      ]),
    );
  }
}

/// Création ou modification d'une promo.
Future<void> editerPromo(BuildContext context, WidgetRef ref, {Promo? promo}) async {
  final acces = ref.read(accesCfaProvider);
  if (acces == null) return;
  await showJModal<void>(
    context: context,
    titre: promo == null ? 'Nouvelle promo' : 'Modifier la promo',
    largeur: 520,
    builder: (_) => _FormPromo(cfaId: acces.cfaId, promo: promo),
  );
}

class _FormPromo extends ConsumerStatefulWidget {
  const _FormPromo({required this.cfaId, this.promo});
  final String cfaId;
  final Promo? promo;

  @override
  ConsumerState<_FormPromo> createState() => _FormPromoState();
}

class _FormPromoState extends ConsumerState<_FormPromo> {
  late final _nom = TextEditingController(text: widget.promo?.nom ?? '');
  late final _formation = TextEditingController(text: widget.promo?.formation ?? '');
  late DateTime? _rentree = widget.promo?.rentree;
  bool _envoi = false;
  bool _tente = false;

  @override
  void dispose() {
    _nom.dispose();
    _formation.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() => _tente = true);
    if (_nom.text.trim().length < 2) return;
    setState(() => _envoi = true);
    final repo = ref.read(cfaRepositoryProvider)!;
    try {
      if (widget.promo == null) {
        final id = await repo.creerPromo(widget.cfaId, nom: _nom.text.trim(), formation: _formation.text.trim(), rentree: _rentree);
        try {
          await ref.read(functionsProvider).creerCodeInvitation(cfaId: widget.cfaId, type: 'apprenti', promoId: id);
        } catch (_) {}
        toastSucces('Promo créée. Partage le lien d\'invitation.');
      } else {
        await repo.majPromo(widget.cfaId, widget.promo!.id, {'nom': _nom.text.trim(), 'formation': _formation.text.trim(), 'rentree': _rentree});
        toastSucces('Promo modifiée.');
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      toastErreur('Enregistrement impossible. Réessaie.');
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(
        label: 'Nom de la promo',
        controller: _nom,
        autofocus: true,
        hint: 'BTS CPI 2025-2027',
        error: _tente && _nom.text.trim().length < 2 ? 'Indique un nom.' : null,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 14),
      JTextField(label: 'Formation', controller: _formation, optional: true, hint: 'BTS Conception des produits industriels'),
      const SizedBox(height: 14),
      JMonthField(
        label: 'Rentrée',
        optional: true,
        helper: 'Sert à repérer les apprentis encore sans contrat à l\'approche de la rentrée.',
        value: _rentree,
        onChanged: (d) => setState(() => _rentree = d),
      ),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        JButton(label: widget.promo == null ? 'Créer la promo' : 'Enregistrer', loading: _envoi, onPressed: _valider),
      ]),
    ]);
  }
}

/// Invitation d'une liste d'adresses (collées ou importées depuis un fichier CSV ou Excel).
Future<void> inviterParEmail(BuildContext context, WidgetRef ref, Promo promo) async {
  final acces = ref.read(accesCfaProvider);
  if (acces == null) return;
  await showJModal<void>(
    context: context,
    titre: 'Inviter par email',
    sousTitre: promo.nom,
    largeur: 580,
    builder: (_) => _FormInvitation(cfaId: acces.cfaId, promo: promo),
  );
}

class _FormInvitation extends ConsumerStatefulWidget {
  const _FormInvitation({required this.cfaId, required this.promo});
  final String cfaId;
  final Promo promo;

  @override
  ConsumerState<_FormInvitation> createState() => _FormInvitationState();
}

class _FormInvitationState extends ConsumerState<_FormInvitation> {
  final _texte = TextEditingController();
  final List<String> _importes = [];
  String _chargeId = '';
  bool _envoi = false;

  List<String> get _emails => {...emailsDansTexte(_texte.text), ..._importes}.toList();

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _importer() async {
    final f = await choisirFichier(accept: '.csv,.txt,.xlsx,text/csv,text/plain,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    if (f == null) return;
    final trouves = emailsDansFichier(f.octets);
    if (trouves.isEmpty) {
      toastErreur('Aucune adresse email trouvée dans ${f.nom}.');
      return;
    }
    setState(() => _importes
      ..clear()
      ..addAll(trouves));
    toastSucces('${pluriel(trouves.length, 'adresse trouvée', 'adresses trouvées')} dans ${f.nom}.');
  }

  Future<void> _inviter() async {
    final emails = _emails;
    if (emails.isEmpty) return;
    setState(() => _envoi = true);
    try {
      if (widget.promo.code.isEmpty) {
        await ref.read(functionsProvider).creerCodeInvitation(cfaId: widget.cfaId, type: 'apprenti', promoId: widget.promo.id);
      }
      final n = await ref.read(cfaRepositoryProvider)!.inviterEmails(widget.cfaId, promoId: widget.promo.id, emails: emails, chargeId: _chargeId.isEmpty ? null : _chargeId);
      if (mounted) Navigator.of(context).pop();
      toastSucces('${pluriel(n, 'invitation envoyée', 'invitations envoyées')}.');
    } catch (e) {
      toastErreur(messageErreur(e));
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membres = ref.watch(membresProvider).valueOrNull ?? const <MembreCfa>[];
    final emails = _emails;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextArea(
        label: 'Adresses email',
        controller: _texte,
        hint: 'Colle une liste d\'adresses, séparées par des virgules, des espaces ou des retours à la ligne.',
        minLines: 4,
        maxLines: 10,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        JButton.secondary(label: 'Importer un fichier', icon: JIcons.importer, size: JButtonSize.small, onPressed: _importer),
        Text('CSV ou Excel : les adresses sont repérées automatiquement.', style: JText.small.copyWith(fontSize: 12.5)),
      ]),
      if (_importes.isNotEmpty) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(pluriel(_importes.length, 'adresse importée', 'adresses importées'), style: JText.label.copyWith(color: JColors.vert))),
          JLink(label: 'Retirer', onTap: () => setState(_importes.clear)),
        ]),
      ],
      const SizedBox(height: 16),
      JSelect<String>(
        label: 'Chargé de relations entreprises',
        optional: true,
        options: [const JOption('', 'Attribuer plus tard'), for (final m in membres) JOption(m.uid, m.nomComplet, detail: m.role.label)],
        value: _chargeId,
        onChanged: (v) => setState(() => _chargeId = v),
      ),
      const SizedBox(height: 12),
      Text(
        'Chaque personne reçoit un email avec le lien de la promo. Son suivi n\'apparaît dans le tableau de bord qu\'après son accord.',
        style: JText.small,
      ),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(context).pop()),
        const SizedBox(width: 10),
        Flexible(
          child: JButton(
            label: emails.isEmpty ? 'Inviter' : 'Inviter ${pluriel(emails.length, 'personne')}',
            icon: JIcons.envoyer,
            loading: _envoi,
            onPressed: emails.isEmpty ? null : _inviter,
          ),
        ),
      ]),
    ]);
  }
}
