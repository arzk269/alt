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
import '../../ui/popover.dart';
import '../../ui/tokens.dart';
import 'annonces_screen.dart';
import 'cfa_ui.dart';
import 'panneau_candidatures.dart';

class FiltresTableau {
  const FiltresTableau({this.promoId, this.mesApprentis, this.situation, this.recherche = '', this.aTraiter = false});

  /// Null : toutes les promos.
  final String? promoId;

  /// Null : choix par défaut selon le rôle (un chargé de relations entreprises voit d'abord les siens).
  final bool? mesApprentis;
  final SituationApprenti? situation;
  final String recherche;
  final bool aTraiter;

  FiltresTableau copyWith({Object? promoId = _rien, bool? mesApprentis, Object? situation = _rien, String? recherche, bool? aTraiter}) => FiltresTableau(
        promoId: identical(promoId, _rien) ? this.promoId : promoId as String?,
        mesApprentis: mesApprentis ?? this.mesApprentis,
        situation: identical(situation, _rien) ? this.situation : situation as SituationApprenti?,
        recherche: recherche ?? this.recherche,
        aTraiter: aTraiter ?? this.aTraiter,
      );
}

const _rien = Object();

final filtresTableauProvider = StateProvider<FiltresTableau>((_) => const FiltresTableau());

String _sansAccents(String s) {
  const de = 'àâäáãéèêëíìîïóòôöõúùûüçñ';
  const vers = 'aaaaaeeeeiiiiooooouuuucn';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = de.indexOf(c);
    b.write(i < 0 ? c : vers[i]);
  }
  return b.toString();
}

class TableauCfaScreen extends ConsumerWidget {
  const TableauCfaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acces = ref.watch(accesCfaProvider);
    final espace = ref.watch(espaceCfaProvider).valueOrNull;
    final apprentisAsync = ref.watch(apprentisSuivisProvider);
    final promos = ref.watch(promosProvider).valueOrNull ?? const <Promo>[];
    final membres = ref.watch(membresProvider).valueOrNull ?? const <MembreCfa>[];
    final filtres = ref.watch(filtresTableauProvider);
    final maintenant = DateTime.now();
    final seuil = espace?.seuilInactiviteJours ?? 21;

    final tous = apprentisAsync.valueOrNull ?? const <ApprentiSuivi>[];
    final moi = ref.watch(cfaRepositoryProvider)?.uid;
    final mesApprentis = filtres.mesApprentis ?? (acces?.role == RoleCfa.charge && tous.any((a) => a.chargeId == moi));

    final perimetre = tous.where((a) {
      if (filtres.promoId != null && a.promoId != filtres.promoId) return false;
      if (mesApprentis && a.chargeId != moi) return false;
      return true;
    }).toList();

    List<Alerte> alertes(ApprentiSuivi a) => alertesDe(a, promo: promoDe(a.promoId, promos), seuilJours: seuil, maintenant: maintenant);
    final aTraiter = [
      for (final a in perimetre)
        if (alertes(a).isNotEmpty) (a, alertes(a)),
    ]..sort((x, y) {
        final g = y.$2.first.gravite.compareTo(x.$2.first.gravite);
        return g != 0 ? g : y.$1.joursSansActivite(maintenant).compareTo(x.$1.joursSansActivite(maintenant));
      });

    final q = _sansAccents(filtres.recherche.trim());
    final liste = perimetre.where((a) {
      if (filtres.situation != null && a.situation != filtres.situation) return false;
      if (filtres.aTraiter && alertes(a).isEmpty) return false;
      if (q.isNotEmpty && !_sansAccents('${a.prenom} ${a.nom} ${a.email} ${a.entrepriseSignee}').contains(q)) return false;
      return true;
    }).toList();

    void filtrer(FiltresTableau f) => ref.read(filtresTableauProvider.notifier).state = f;
    final nomExport = nomFichier('Suivi ${espace?.nom ?? 'CFA'} ${filtres.promoId == null ? '' : nomPromo(filtres.promoId!, promos)} ${dateCourte(maintenant).replaceAll('/', '-')}');

    return JPage(
      maxWidth: 1200,
      children: [
        JCartouche(
          titre: 'Tableau de bord',
          reference: espace == null ? null : '${espace.nom} · ${pluriel(tous.length, 'apprenti')}',
          actions: [
            if (context.estTelephone) ...[
              JIconButton(icon: JIcons.equipe, tooltip: 'Équipe', onPressed: () => context.go('/cfa/equipe')),
              JIconButton(icon: JIcons.reglages, tooltip: 'Réglages', onPressed: () => context.go('/cfa/reglages')),
            ],
            JMenu(
              items: [
                JMenuItem('Classeur Excel (.xlsx)', () => exporterApprentis(liste, promos: promos, membres: membres, nomFichier: nomExport), icon: JIcons.telecharger),
                JMenuItem('Fichier CSV', () => exporterApprentis(liste, promos: promos, membres: membres, nomFichier: nomExport, excel: false), icon: JIcons.fichier),
              ],
              anchor: (toggle) => JButton.secondary(label: 'Exporter', icon: JIcons.export, onPressed: liste.isEmpty ? null : toggle),
            ),
            JButton(label: 'Annonce', icon: JIcons.annonce, onPressed: () => ouvrirNouvelleAnnonce(context, ref, promoId: filtres.promoId)),
          ],
        ),
        if (apprentisAsync.isLoading && tous.isEmpty)
          const Column(children: [JSkeletonPanel(lignes: 2), SizedBox(height: 16), JSkeletonPanel(lignes: 6)])
        else if (apprentisAsync.hasError && tous.isEmpty)
          const JEmptyState(titre: 'Impossible de charger le suivi', message: 'Vérifie ta connexion puis recharge la page.')
        else if (tous.isEmpty)
          JEmptyState(
            titre: promos.isEmpty ? 'Crée ta première promo' : 'Invite tes apprentis',
            message: promos.isEmpty
                ? 'Une promo regroupe les apprentis d\'une formation. Tu pourras ensuite partager un lien ou importer une liste d\'adresses.'
                : 'Partage le lien de la promo ou importe une liste d\'adresses. Chaque apprenti donne son accord avant que son suivi n\'apparaisse ici.',
            action: JButton(label: promos.isEmpty ? 'Créer une promo' : 'Inviter des apprentis', icon: JIcons.ajouterPersonne, onPressed: () => context.go('/cfa/promos')),
          )
        else ...[
          _Filtres(promos: promos, filtres: filtres, mesApprentis: mesApprentis, onChanged: filtrer),
          const SizedBox(height: 16),
          _Chiffres(apprentis: perimetre, selection: filtres.situation, onTap: (s) => filtrer(filtres.copyWith(situation: filtres.situation == s ? null : s))),
          const SizedBox(height: 20),
          if (aTraiter.isNotEmpty && !filtres.aTraiter) ...[
            _ATraiter(elements: aTraiter, onToutVoir: () => filtrer(filtres.copyWith(aTraiter: true, situation: null))),
            const SizedBox(height: 20),
          ],
          _Liste(
            apprentis: liste,
            total: perimetre.length,
            promos: promos,
            membres: membres,
            filtres: filtres,
            alertes: alertes,
            onFiltres: filtrer,
            maintenant: maintenant,
          ),
        ],
      ],
    );
  }
}

class _Filtres extends StatelessWidget {
  const _Filtres({required this.promos, required this.filtres, required this.mesApprentis, required this.onChanged});
  final List<Promo> promos;
  final FiltresTableau filtres;
  final bool mesApprentis;
  final ValueChanged<FiltresTableau> onChanged;

  @override
  Widget build(BuildContext context) {
    final actives = promos.where((p) => !p.archivee).toList();
    final select = JSelect<String>(
      options: [const JOption('', 'Toutes les promos'), for (final p in actives) JOption(p.id, p.nom, detail: p.formation.isEmpty ? null : p.formation)],
      value: filtres.promoId ?? '',
      onChanged: (v) => onChanged(filtres.copyWith(promoId: v.isEmpty ? null : v)),
    );
    final segments = JSegmented<bool>(
      items: const [(false, 'Tous les apprentis'), (true, 'Mes apprentis')],
      value: mesApprentis,
      onChanged: (v) => onChanged(filtres.copyWith(mesApprentis: v)),
    );
    if (context.estTelephone) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [select, const SizedBox(height: 10), segments]);
    }
    return Row(children: [
      SizedBox(width: 280, child: select),
      const SizedBox(width: 12),
      Flexible(child: Align(alignment: Alignment.centerLeft, child: segments)),
    ]);
  }
}

class _Chiffres extends StatelessWidget {
  const _Chiffres({required this.apprentis, required this.selection, required this.onTap});
  final List<ApprentiSuivi> apprentis;
  final SituationApprenti? selection;
  final ValueChanged<SituationApprenti> onTap;

  @override
  Widget build(BuildContext context) {
    final total = apprentis.length;
    return LayoutBuilder(builder: (context, c) {
      final colonnes = c.maxWidth < 560 ? 2 : 4;
      final largeur = (c.maxWidth - (colonnes - 1) * 10) / colonnes;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final s in SituationApprenti.values)
          SizedBox(
            width: largeur,
            child: _Tuile(
              situation: s,
              valeur: apprentis.where((a) => a.situation == s).length,
              total: total,
              selectionnee: selection == s,
              attenuee: selection != null && selection != s,
              onTap: () => onTap(s),
            ),
          ),
      ]);
    });
  }
}

class _Tuile extends StatefulWidget {
  const _Tuile({required this.situation, required this.valeur, required this.total, required this.selectionnee, required this.attenuee, required this.onTap});
  final SituationApprenti situation;
  final int valeur;
  final int total;
  final bool selectionnee;
  final bool attenuee;
  final VoidCallback onTap;

  @override
  State<_Tuile> createState() => _TuileState();
}

class _TuileState extends State<_Tuile> {
  bool _survol = false;

  @override
  Widget build(BuildContext context) {
    final c = couleursSituation(widget.situation);
    final part = widget.total == 0 ? 0.0 : widget.valeur / widget.total;
    return Semantics(
      button: true,
      selected: widget.selectionnee,
      label: '${widget.situation.label} : ${widget.valeur}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _survol = true),
        onExit: (_) => setState(() => _survol = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: JMotion.fast,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: widget.selectionnee ? c.bg : JColors.surface,
              borderRadius: JRadius.panel,
              border: Border.all(color: widget.selectionnee ? c.fg : (_survol ? JColors.traitFort : JColors.trait), width: widget.selectionnee ? 1.5 : 1),
            ),
            child: Opacity(
              opacity: widget.attenuee ? 0.55 : 1,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: c.fg, shape: BoxShape.circle)),
                  const SizedBox(width: 7),
                  Expanded(child: Text(widget.situation.label, style: JText.label.copyWith(color: JColors.graphite), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Text('${widget.valeur}', style: JText.h1.copyWith(fontFeatures: JText.monoValue.fontFeatures)),
                  const SizedBox(width: 6),
                  if (widget.total > 0) Text('${(part * 100).round()} %', style: JText.small.copyWith(fontSize: 12.5)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(value: part, minHeight: 4, backgroundColor: JColors.surfaceAlt, valueColor: AlwaysStoppedAnimation(c.fg)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _ATraiter extends StatelessWidget {
  const _ATraiter({required this.elements, required this.onToutVoir});
  final List<(ApprentiSuivi, List<Alerte>)> elements;
  final VoidCallback onToutVoir;

  @override
  Widget build(BuildContext context) {
    final visibles = elements.take(5).toList();
    return JPanel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: JPanelHeader(
            titre: 'À traiter',
            sousTitre: 'Apprentis qui ont besoin d\'un coup de pouce',
            badge: JBadge(label: '${elements.length}', fg: JColors.danger, bg: JColors.dangerPale),
            trailing: elements.length > visibles.length ? JLink(label: 'Tout voir', onTap: onToutVoir) : null,
          ),
        ),
        for (var i = 0; i < visibles.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
          _LigneATraiter(apprenti: visibles[i].$1, alertes: visibles[i].$2),
        ],
        const SizedBox(height: 6),
      ]),
    );
  }
}

class _LigneATraiter extends StatelessWidget {
  const _LigneATraiter({required this.apprenti, required this.alertes});
  final ApprentiSuivi apprenti;
  final List<Alerte> alertes;

  @override
  Widget build(BuildContext context) {
    final a = apprenti;
    return InkWell(
      onTap: () => context.go('/cfa/apprentis/${a.uid}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          AvatarApprenti(initiales: a.initiales, taille: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.nomComplet, style: JText.label, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              LigneAlerte(alerte: alertes.first),
              if (alertes.length > 1) Text('et ${pluriel(alertes.length - 1, 'autre point')}', style: JText.small.copyWith(fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 8),
          if (!context.estTelephone) JButton.ghost(label: 'Ouvrir la fiche', size: JButtonSize.small, trailingIcon: JIcons.droite, onPressed: () => context.go('/cfa/apprentis/${a.uid}')) else const Icon(JIcons.droite, size: 16, color: JColors.grisClair),
        ]),
      ),
    );
  }
}

class _Liste extends StatefulWidget {
  const _Liste({
    required this.apprentis,
    required this.total,
    required this.promos,
    required this.membres,
    required this.filtres,
    required this.alertes,
    required this.onFiltres,
    required this.maintenant,
  });

  final List<ApprentiSuivi> apprentis;
  final int total;
  final List<Promo> promos;
  final List<MembreCfa> membres;
  final FiltresTableau filtres;
  final List<Alerte> Function(ApprentiSuivi) alertes;
  final ValueChanged<FiltresTableau> onFiltres;
  final DateTime maintenant;

  @override
  State<_Liste> createState() => _ListeState();
}

class _ListeState extends State<_Liste> {
  late final _recherche = TextEditingController(text: widget.filtres.recherche);

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filtres;
    final filtresActifs = [
      if (f.situation != null) (f.situation!.label, () => widget.onFiltres(f.copyWith(situation: null))),
      if (f.aTraiter) ('À traiter', () => widget.onFiltres(f.copyWith(aTraiter: false))),
    ];

    return JPanel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.spaceBetween, children: [
              Text(
                widget.apprentis.length == widget.total ? pluriel(widget.total, 'apprenti') : '${widget.apprentis.length} sur ${widget.total} apprentis',
                style: JText.h3,
              ),
              SizedBox(
                width: context.estTelephone ? double.infinity : 280,
                child: JTextField(
                  controller: _recherche,
                  hint: 'Rechercher un nom, une entreprise',
                  prefixIcon: JIcons.recherche,
                  onChanged: (v) => widget.onFiltres(f.copyWith(recherche: v)),
                ),
              ),
            ]),
            if (filtresActifs.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final (l, retirer) in filtresActifs) JTag(label: l, onRemove: retirer)]),
            ],
          ]),
        ),
        const Divider(height: 1),
        if (widget.apprentis.isEmpty)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Text('Aucun apprenti ne correspond à ces filtres.', style: JText.small.copyWith(fontSize: 14), textAlign: TextAlign.center),
          )
        else
          LayoutBuilder(builder: (context, c) {
            final tableau = c.maxWidth >= 760;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (tableau) const _EnTete(),
              for (var i = 0; i < widget.apprentis.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                tableau
                    ? _LigneTableau(a: widget.apprentis[i], promos: widget.promos, membres: widget.membres, alertes: widget.alertes(widget.apprentis[i]), maintenant: widget.maintenant)
                    : _CarteApprenti(a: widget.apprentis[i], promos: widget.promos, alertes: widget.alertes(widget.apprentis[i]), maintenant: widget.maintenant),
              ],
            ]);
          }),
      ]),
    );
  }
}

const _flexNom = 30;
const _flexSituation = 18;
const _flexActivite = 22;
const _flexDerniere = 14;
const _flexCharge = 16;

class _EnTete extends StatelessWidget {
  const _EnTete();

  @override
  Widget build(BuildContext context) {
    Widget col(String t, int flex) => Expanded(flex: flex, child: Text(t, style: JText.monoLabel.copyWith(color: JColors.gris)));
    return Container(
      color: JColors.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        col('Apprenti', _flexNom),
        col('Situation', _flexSituation),
        col('Candidatures', _flexActivite),
        col('Dernière activité', _flexDerniere),
        col('Chargé de relations entreprises', _flexCharge),
      ]),
    );
  }
}

class _LigneTableau extends StatefulWidget {
  const _LigneTableau({required this.a, required this.promos, required this.membres, required this.alertes, required this.maintenant});
  final ApprentiSuivi a;
  final List<Promo> promos;
  final List<MembreCfa> membres;
  final List<Alerte> alertes;
  final DateTime maintenant;

  @override
  State<_LigneTableau> createState() => _LigneTableauState();
}

class _LigneTableauState extends State<_LigneTableau> {
  bool _survol = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final derniere = a.derniereActivite;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _survol = true),
      onExit: (_) => setState(() => _survol = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go('/cfa/apprentis/${a.uid}'),
        child: Container(
          color: _survol ? JColors.papier : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(children: [
            Expanded(
              flex: _flexNom,
              child: Row(children: [
                AvatarApprenti(initiales: a.initiales, taille: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(a.nomComplet, style: JText.label.copyWith(color: _survol ? JColors.primaireFonce : JColors.encre), overflow: TextOverflow.ellipsis)),
                      if (a.nonLuCfa > 0) ...[const SizedBox(width: 6), _PastilleNonLu(n: a.nonLuCfa)],
                    ]),
                    Text(nomPromo(a.promoId, widget.promos), style: JText.small.copyWith(fontSize: 12), overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ]),
            ),
            Expanded(flex: _flexSituation, child: Align(alignment: Alignment.centerLeft, child: PastilleSituationCliquable(apprenti: a))),
            Expanded(
              flex: _flexActivite,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(resumeSuivi(a), style: JText.small.copyWith(fontSize: 13, color: JColors.graphite), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (widget.alertes.isNotEmpty) LigneAlerte(alerte: widget.alertes.first),
                ]),
              ),
            ),
            Expanded(
              flex: _flexDerniere,
              child: Text(derniere == null ? 'Jamais' : relative(derniere, maintenant: widget.maintenant), style: JText.small.copyWith(fontSize: 13)),
            ),
            Expanded(
              flex: _flexCharge,
              child: Text(
                nomCharge(a.chargeId, widget.membres),
                style: JText.small.copyWith(fontSize: 13, color: a.chargeId == null ? JColors.grisClair : JColors.graphite),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CarteApprenti extends StatelessWidget {
  const _CarteApprenti({required this.a, required this.promos, required this.alertes, required this.maintenant});
  final ApprentiSuivi a;
  final List<Promo> promos;
  final List<Alerte> alertes;
  final DateTime maintenant;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/cfa/apprentis/${a.uid}'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            AvatarApprenti(initiales: a.initiales, taille: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(a.nomComplet, style: JText.label, overflow: TextOverflow.ellipsis)),
                  if (a.nonLuCfa > 0) ...[const SizedBox(width: 6), _PastilleNonLu(n: a.nonLuCfa)],
                ]),
                Text(nomPromo(a.promoId, promos), style: JText.small.copyWith(fontSize: 12), overflow: TextOverflow.ellipsis),
              ]),
            ),
            const Icon(JIcons.droite, size: 16, color: JColors.grisClair),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            PastilleSituationCliquable(apprenti: a),
            Text(resumeSuivi(a), style: JText.small.copyWith(fontSize: 12.5)),
          ]),
          if (alertes.isNotEmpty) ...[const SizedBox(height: 6), LigneAlerte(alerte: alertes.first)],
        ]),
      ),
    );
  }
}

class _PastilleNonLu extends StatelessWidget {
  const _PastilleNonLu({required this.n});
  final int n;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: pluriel(n, 'message non lu', 'messages non lus'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(color: JColors.primaire, borderRadius: BorderRadius.circular(10)),
          child: Text('$n', style: JText.label.copyWith(fontSize: 11, color: Colors.white)),
        ),
      );
}
