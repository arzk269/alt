import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/telechargement.dart';
import '../../core/xlsx.dart';
import '../../data/cfa_repository.dart';
import '../../data/models/cfa.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/icons.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../shell/shell.dart';

({Color fg, Color bg}) couleursSituation(SituationApprenti s) => switch (s) {
      SituationApprenti.sansCandidature => (fg: JColors.danger, bg: JColors.dangerPale),
      SituationApprenti.enRecherche => (fg: JColors.graphite, bg: JColors.surfaceAlt),
      SituationApprenti.entretien => (fg: JColors.ambre, bg: JColors.amberPale),
      SituationApprenti.signe => (fg: JColors.vert, bg: JColors.vertPale),
    };

class PastilleSituation extends StatelessWidget {
  const PastilleSituation({super.key, required this.situation, this.onTap});
  final SituationApprenti situation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = couleursSituation(situation);
    final pastille = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: c.fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(situation.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: JText.label.copyWith(fontSize: 12, color: c.fg))),
        if (onTap != null) ...[const SizedBox(width: 4), Icon(JIcons.droite, size: 12, color: c.fg)],
      ]),
    );
    if (onTap == null) return pastille;
    return MouseRegion(cursor: SystemMouseCursors.click, child: GestureDetector(onTap: onTap, child: pastille));
  }
}

class LigneAlerte extends StatelessWidget {
  const LigneAlerte({super.key, required this.alerte});
  final Alerte alerte;

  @override
  Widget build(BuildContext context) {
    final fg = alerte.gravite >= 3 ? JColors.danger : (alerte.gravite == 2 ? JColors.ambre : JColors.graphite);
    return Text(alerte.message, style: JText.small.copyWith(fontSize: 13, color: fg), maxLines: 2, overflow: TextOverflow.ellipsis);
  }
}

/// Nom du membre de l'équipe, ou « Non attribué ».
String nomCharge(String? uid, List<MembreCfa> membres) {
  if (uid == null) return 'Non attribué';
  for (final m in membres) {
    if (m.uid == uid) return m.nomComplet;
  }
  return 'Non attribué';
}

String nomPromo(String id, List<Promo> promos) {
  for (final p in promos) {
    if (p.id == id) return p.nom;
  }
  return 'Sans promo';
}

Promo? promoDe(String id, List<Promo> promos) {
  for (final p in promos) {
    if (p.id == id) return p;
  }
  return null;
}

/// Export de la liste d'apprentis, en classeur Excel ou en CSV (points-virgules, lisible par Excel).
void exporterApprentis(List<ApprentiSuivi> apprentis, {required List<Promo> promos, required List<MembreCfa> membres, required String nomFichier, bool excel = true}) {
  String champ(Object? v) {
    final t = '${v ?? ''}'.replaceAll('"', '""');
    return t.contains(';') || t.contains('"') || t.contains('\n') ? '"$t"' : t;
  }

  final lignes = <List<Object?>>[
    ['Nom', 'Prénom', 'Email', 'Téléphone', 'Promo', 'Chargé de relations entreprises', 'Situation', 'Candidatures', 'Envoyées', 'Entretiens', 'Refus', 'Entreprise signée', 'Poste signé', 'Date de signature', 'Dernière activité', 'Recherche'],
    for (final a in apprentis)
      [
        a.nom,
        a.prenom,
        a.email,
        a.telephone,
        nomPromo(a.promoId, promos),
        nomCharge(a.chargeId, membres),
        a.situation.label,
        a.nbCandidatures,
        a.nbEnvoyees,
        a.nbEntretiens,
        a.nbRefus,
        a.entrepriseSignee,
        a.posteSigne,
        a.signeLe == null ? '' : dateCourte(a.signeLe!),
        a.derniereActivite == null ? '' : dateCourte(a.derniereActivite!),
        a.recherche,
      ],
  ];
  if (excel) {
    final octets = genererXlsx(lignes, feuille: 'Apprentis');
    if (octets != null) {
      telechargerFichier(octets, '$nomFichier.xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
      return;
    }
  }
  final csv = lignes.map((l) => l.map(champ).join(';')).join('\r\n');
  telechargerFichier(Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]), '$nomFichier.csv', 'text/csv;charset=utf-8');
}

/// Fil d'échange entre l'équipe du CFA et un apprenti.
class FilMessages extends ConsumerStatefulWidget {
  const FilMessages({
    super.key,
    required this.cfaId,
    required this.apprentiUid,
    required this.auteur,
    required this.auteurNom,
    this.candidatureId,
    this.candidatureLibelle = '',
    this.hauteurMax = 460,
    this.vide = 'Aucun échange pour l\'instant.',
  });

  final String cfaId;
  final String apprentiUid;
  final AuteurMessage auteur;
  final String auteurNom;
  final String? candidatureId;
  final String candidatureLibelle;
  final double hauteurMax;
  final String vide;

  @override
  ConsumerState<FilMessages> createState() => _FilMessagesState();
}

class _FilMessagesState extends ConsumerState<FilMessages> {
  final _texte = TextEditingController();
  final _defilement = ScrollController();
  bool _envoi = false;
  String? _candidatureId;
  String _candidatureLibelle = '';

  @override
  void initState() {
    super.initState();
    _candidatureId = widget.candidatureId;
    _candidatureLibelle = widget.candidatureLibelle;
    WidgetsBinding.instance.addPostFrameCallback((_) => _marquerLu());
  }

  @override
  void didUpdateWidget(FilMessages old) {
    super.didUpdateWidget(old);
    if (widget.candidatureId != old.candidatureId) {
      _candidatureId = widget.candidatureId;
      _candidatureLibelle = widget.candidatureLibelle;
    }
  }

  @override
  void dispose() {
    _texte.dispose();
    _defilement.dispose();
    super.dispose();
  }

  Future<void> _marquerLu() async {
    final repo = ref.read(cfaRepositoryProvider);
    if (repo == null) return;
    try {
      if (widget.auteur == AuteurMessage.cfa) {
        await repo.marquerLuCfa(widget.cfaId, widget.apprentiUid);
      } else {
        await repo.marquerLuApprenti(widget.cfaId);
      }
    } catch (_) {}
  }

  Future<void> _envoyer() async {
    final t = _texte.text.trim();
    if (t.isEmpty || _envoi) return;
    setState(() => _envoi = true);
    try {
      await ref.read(cfaRepositoryProvider)!.envoyerMessage(
            widget.cfaId,
            widget.apprentiUid,
            texte: t,
            auteur: widget.auteur,
            auteurNom: widget.auteurNom,
            candidatureId: _candidatureId,
            candidatureLibelle: _candidatureLibelle,
          );
      _texte.clear();
      setState(() {
        _candidatureId = null;
        _candidatureLibelle = '';
      });
    } catch (_) {
      toastErreur('Message non envoyé. Vérifie ta connexion.');
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(messagesProvider(widget.apprentiUid));
    ref.listen(messagesProvider(widget.apprentiUid), (_, suivant) {
      if (suivant.hasValue) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_defilement.hasClients) _defilement.jumpTo(_defilement.position.maxScrollExtent);
        });
        _marquerLu();
      }
    });
    final liste = messages.valueOrNull ?? const <Message>[];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.hauteurMax),
        child: liste.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(messages.isLoading ? 'Chargement…' : widget.vide, textAlign: TextAlign.center, style: JText.small.copyWith(fontSize: 13.5)),
              )
            : ListView.builder(
                controller: _defilement,
                shrinkWrap: true,
                itemCount: liste.length,
                itemBuilder: (_, i) {
                  final m = liste[i];
                  final moi = m.auteur == widget.auteur;
                  final precedent = i > 0 ? liste[i - 1] : null;
                  final groupe = precedent != null && precedent.auteurUid == m.auteurUid && m.createdAt != null && precedent.createdAt != null && m.createdAt!.difference(precedent.createdAt!).inMinutes < 10;
                  return _Bulle(message: m, moi: moi, compact: groupe);
                },
              ),
      ),
      const SizedBox(height: 12),
      if (_candidatureId != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            const Icon(JIcons.mallette, size: 14, color: JColors.primaire),
            const SizedBox(width: 6),
            Expanded(child: Text('À propos de : $_candidatureLibelle', style: JText.small.copyWith(fontSize: 12.5, color: JColors.primaireFonce), overflow: TextOverflow.ellipsis)),
            JIconButton(icon: JIcons.fermer, tooltip: 'Retirer', size: 24, onPressed: () => setState(() => _candidatureId = null)),
          ]),
        ),
      Container(
        decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.control, border: Border.all(color: JColors.traitFort)),
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
              controller: _texte,
              minLines: 1,
              maxLines: 6,
              style: JText.body.copyWith(fontSize: context.estTelephone ? 16 : 14),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 10), hintText: 'Écrire un message…'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: JButton(label: 'Envoyer', icon: JIcons.envoyer, size: JButtonSize.small, loading: _envoi, onPressed: _texte.text.trim().isEmpty ? null : _envoyer),
          ),
        ]),
      ),
    ]);
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.message, required this.moi, required this.compact});
  final Message message;
  final bool moi;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final m = message;
    return Padding(
      padding: EdgeInsets.only(top: compact ? 3 : 12),
      child: Column(crossAxisAlignment: moi ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        if (!compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 2, right: 2),
            child: Text(
              '${moi ? 'Toi' : m.auteurNom}${m.createdAt == null ? '' : ' · ${relative(m.createdAt!)}'}',
              style: JText.small.copyWith(fontSize: 12),
            ),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: moi ? JColors.primaire : JColors.surfaceAlt,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(14),
                topRight: const Radius.circular(14),
                bottomLeft: Radius.circular(moi ? 14 : 4),
                bottomRight: Radius.circular(moi ? 4 : 14),
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (m.candidatureLibelle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(m.candidatureLibelle, style: JText.label.copyWith(fontSize: 12, color: moi ? Colors.white.withValues(alpha: 0.8) : JColors.primaireFonce)),
                ),
              SelectableText(m.texte, style: JText.body.copyWith(fontSize: 14, color: moi ? Colors.white : JColors.encre)),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Avatar à initiales, réutilisé dans les listes d'apprentis.
class AvatarApprenti extends StatelessWidget {
  const AvatarApprenti({super.key, required this.initiales, this.taille = 34});
  final String initiales;
  final double taille;

  @override
  Widget build(BuildContext context) => AvatarJalon(initiales: initiales, taille: taille);
}

/// Nom de l'auteur pour les messages et notes envoyés par le membre connecté.
String nomAuteurConnecte(WidgetRef ref) {
  final p = ref.read(profilProvider).valueOrNull;
  if (p == null) return '';
  return p.nomComplet.isEmpty ? p.emailCompte : p.nomComplet;
}
