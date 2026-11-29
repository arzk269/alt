import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/models/candidature.dart';
import '../../data/models/cv.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/list_editor.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../candidatures/nouvelle_candidature_screen.dart' show ChoixTemplate;
import 'cv_builder.dart';
import 'apercu_pdf.dart';
import 'documents_actions.dart';
import 'pdf/cv_pdf.dart';
import 'pdf/templates.dart';

enum _Onglet { contenu, competences, miseEnPage }

enum _Vue { modifier, apercu }

/// Liste explicite des éléments du profil, dans l'ordre où le CV les affiche.
List<ElementCv> elementsParDefaut(DonneesProfil d) {
  int parDate(DateTime? a, DateTime? b) => (b ?? DateTime(1900)).compareTo(a ?? DateTime(1900));
  List<String> premieres(Iterable<String> l, int n) => l.where((s) => s.trim().isNotEmpty).take(n).toList();
  final experiences = [...d.experiences]..sort((a, b) => parDate(a.dateDebut, b.dateDebut));
  final projets = [...d.projets]..sort((a, b) => parDate(a.dateDebut, b.dateDebut));
  final engagements = [...d.engagements]..sort((a, b) => parDate(a.dateDebut, b.dateDebut));
  return [
    for (final e in experiences) ElementCv(refId: e.id, type: TypeElement.experience, puces: premieres([...e.realisations, ...e.missions], 3)),
    for (final (i, p) in projets.indexed) ElementCv(refId: p.id, type: TypeElement.projet, visible: i < 3, puces: premieres([...p.resultats, p.description], 2)),
    for (final e in engagements) ElementCv(refId: e.id, type: TypeElement.engagement),
  ];
}

class EditeurCvScreen extends ConsumerStatefulWidget {
  const EditeurCvScreen({super.key, required this.candidatureId});
  final String? candidatureId;

  @override
  ConsumerState<EditeurCvScreen> createState() => _EditeurCvScreenState();
}

class _EditeurCvScreenState extends ConsumerState<EditeurCvScreen> {
  CvContenu? _c;
  _Onglet _onglet = _Onglet.contenu;
  _Vue _vue = _Vue.modifier;
  late final _titre = TextEditingController();
  late final _dispo = TextEditingController();
  late final _accroche = TextEditingController();
  Timer? _sauvegarde;
  Timer? _rendu;
  bool _enregistre = true;
  DateTime? _derniereSauvegarde;

  List<Uint8List> _pages = const [];
  CvPdf? _dernierPdf;
  bool _rendEnCours = false;
  Uint8List? _photo;
  bool _photoChargee = false;

  bool get _general => widget.candidatureId == null;
  JalonRepository? _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(repositoryProvider);
  }

  void _changerOnglet(_Onglet o) => setState(() => _onglet = o);

  @override
  void dispose() {
    _sauvegarde?.cancel();
    _rendu?.cancel();
    if (!_enregistre && _c != null) _sauver();
    _titre.dispose();
    _dispo.dispose();
    _accroche.dispose();
    super.dispose();
  }

  void _initialiser(DonneesProfil d, CvContenu? existant) {
    var c = existant ?? CvContenu(templateId: d.profil.templateCv);
    if (c.estGenerique) c = c.copyWith(elements: elementsParDefaut(d));
    final connus = {...d.experiences.map((e) => e.id), ...d.projets.map((p) => p.id), ...d.engagements.map((e) => e.id)};
    c = c.copyWith(elements: c.elements.where((e) => connus.contains(e.refId)).toList());
    _c = c;
    _titre.text = c.titre.isNotEmpty ? c.titre : d.profil.titre;
    _dispo.text = c.disponibilite;
    _accroche.text = c.accroche.isNotEmpty ? c.accroche : d.profil.accroche;
    WidgetsBinding.instance.addPostFrameCallback((_) => _planifierRendu(immediat: true));
  }

  void _modifier(CvContenu nouveau, {bool rendu = true}) {
    setState(() {
      _c = nouveau;
      _enregistre = false;
    });
    _sauvegarde?.cancel();
    _sauvegarde = Timer(const Duration(milliseconds: 900), _sauver);
    if (rendu) _planifierRendu();
  }

  Future<void> _sauver() async {
    final c = _c;
    final repo = _repo;
    if (c == null || repo == null) return;
    try {
      if (_general) {
        await repo.sauverCvGeneral(c);
      } else {
        await repo.sauverCv(widget.candidatureId!, c);
      }
      if (identical(c, _c)) _enregistre = true;
      if (mounted) {
        setState(() {
          _derniereSauvegarde = DateTime.now();
        });
      }
    } catch (_) {
      toastErreur('Enregistrement impossible. Vérifie ta connexion.');
    }
  }

  void _planifierRendu({bool immediat = false}) {
    _rendu?.cancel();
    _rendu = Timer(Duration(milliseconds: immediat ? 0 : 550), _rendre);
  }

  Future<void> _rendre() async {
    final c = _c;
    final d = ref.read(donneesProfilProvider).valueOrNull;
    if (c == null || d == null) return;
    setState(() => _rendEnCours = true);
    try {
      if (c.afficherPhoto && !_photoChargee) {
        _photo = await chargerPhoto(ref);
        _photoChargee = true;
      }
      final pdf = await genererCvPdfDetail(construireCv(d, contenu: c), photo: c.afficherPhoto ? _photo : null);
      final images = await rasteriserPdf(pdf.octets);
      if (!mounted || !identical(c, _c)) return;
      setState(() {
        _pages = images;
        _dernierPdf = pdf;
      });
    } catch (_) {
      // L'aperçu est un confort : le téléchargement reste possible même s'il échoue.
    } finally {
      if (mounted) setState(() => _rendEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final donnees = ref.watch(donneesProfilProvider);
    final id = widget.candidatureId;
    final candidature = id == null ? null : ref.watch(candidatureProvider(id)).valueOrNull;
    final existant = id == null ? ref.watch(profilProvider).whenData((p) => p?.cvGeneral) : ref.watch(cvContenuProvider(id));

    if (_c == null) {
      final d = donnees.valueOrNull;
      if (d == null || existant.isLoading) {
        return const JPage(children: [JSkeletonPanel(lignes: 3), SizedBox(height: 16), JSkeletonPanel(lignes: 6)]);
      }
      _initialiser(d, existant.valueOrNull);
    }
    final d = donnees.valueOrNull!;
    final ordinateur = context.estOrdinateur;

    final edition = _Edition(etat: this, donnees: d);
    final apercu = _Apercu(pages: _pages, pdf: _dernierPdf, enCours: _rendEnCours);

    return JPage(
      maxWidth: 1360,
      children: [
        JCartouche(
          retour: JLink(
            label: id == null ? '← Profil' : '← ${candidature?.entreprise ?? 'Candidature'}',
            onTap: () => context.go(id == null ? '/profil' : '/candidatures/$id'),
            style: JText.small.copyWith(fontSize: 13),
          ),
          titre: id == null ? 'Mon CV' : 'CV pour ${candidature?.entreprise ?? '…'}',
          reference: id == null ? 'Version générale, sans offre précise' : candidature?.poste,
          etat: _Etat(enregistre: _enregistre, le: _derniereSauvegarde),
          actions: [
            JButton(
              label: 'Télécharger le PDF',
              icon: JIcons.telecharger,
              onPressed: () => telechargerCv(ref, candidatureId: id, contenu: _c, entreprise: candidature?.entreprise ?? ''),
            ),
          ],
        ),
        if (candidature?.statut != null && candidature!.statut != Statut.aPostuler)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text('Cette candidature est déjà envoyée : la version envoyée reste figée, tes modifications ne la changent pas.', style: JText.small.copyWith(color: JColors.ambre)),
          ),
        if (ordinateur)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: edition),
            const SizedBox(width: 24),
            Expanded(flex: 6, child: apercu),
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

class _Etat extends StatelessWidget {
  const _Etat({required this.enregistre, this.le});
  final bool enregistre;
  final DateTime? le;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: enregistre ? JColors.vert : JColors.ambre)),
      const SizedBox(width: 6),
      Text(enregistre ? (le == null ? 'Enregistré' : 'Enregistré à ${heure(le!)}') : 'Modifications en cours', style: JText.monoSmall),
    ]);
  }
}

class _Edition extends StatelessWidget {
  const _Edition({required this.etat, required this.donnees});
  final _EditeurCvScreenState etat;
  final DonneesProfil donnees;

  @override
  Widget build(BuildContext context) {
    final c = etat._c!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTabs<_Onglet>(
        items: const [(_Onglet.contenu, 'Contenu'), (_Onglet.competences, 'Compétences'), (_Onglet.miseEnPage, 'Mise en page')],
        value: etat._onglet,
        onChanged: etat._changerOnglet,
      ),
      const SizedBox(height: 16),
      switch (etat._onglet) {
        _Onglet.contenu => _OngletContenu(etat: etat, donnees: donnees, c: c),
        _Onglet.competences => _OngletCompetences(etat: etat, profil: donnees.profil, c: c),
        _Onglet.miseEnPage => _OngletMiseEnPage(etat: etat, profil: donnees.profil, c: c),
      },
    ]);
  }
}

class _OngletContenu extends StatelessWidget {
  const _OngletContenu({required this.etat, required this.donnees, required this.c});
  final _EditeurCvScreenState etat;
  final DonneesProfil donnees;
  final CvContenu c;

  ({String titre, String detail})? _infos(ElementCv el) {
    switch (el.type) {
      case TypeElement.experience:
        final e = donnees.experiences.where((x) => x.id == el.refId).firstOrNull;
        return e == null ? null : (titre: e.poste, detail: [e.entreprise, periodeCourte(e.dateDebut, e.dateFin, enCours: e.enCours)].where((s) => s.isNotEmpty).join(' · '));
      case TypeElement.projet:
        final p = donnees.projets.where((x) => x.id == el.refId).firstOrNull;
        return p == null ? null : (titre: p.titre, detail: [p.cadreLibelle, periodeCourte(p.dateDebut, p.dateFin)].where((s) => s.isNotEmpty).join(' · '));
      case TypeElement.engagement:
        final e = donnees.engagements.where((x) => x.id == el.refId).firstOrNull;
        return e == null ? null : (titre: e.role.isNotEmpty ? e.role : e.structure, detail: [if (e.role.isNotEmpty) e.structure, periodeCourte(e.dateDebut, e.dateFin, enCours: e.enCours)].where((s) => s.isNotEmpty).join(' · '));
    }
  }

  void _deplacer(ElementCv el, int sens) {
    final liste = [...c.elements];
    final memes = [for (var i = 0; i < liste.length; i++) if (liste[i].type == el.type) i];
    final pos = memes.indexOf(liste.indexOf(el));
    final cible = pos + sens;
    if (cible < 0 || cible >= memes.length) return;
    final a = memes[pos], b = memes[cible];
    final tmp = liste[a];
    liste[a] = liste[b];
    liste[b] = tmp;
    etat._modifier(c.copyWith(elements: liste));
  }

  void _remplacer(ElementCv ancien, ElementCv nouveau) {
    etat._modifier(c.copyWith(elements: [for (final e in c.elements) identical(e, ancien) ? nouveau : e]));
  }

  @override
  Widget build(BuildContext context) {
    final presents = c.elements.map((e) => e.refId).toSet();
    final absents = [
      ...donnees.experiences.where((e) => !presents.contains(e.id)).map((e) => (ElementCv(refId: e.id, type: TypeElement.experience, puces: [...e.realisations, ...e.missions].take(3).toList()), e.poste)),
      ...donnees.projets.where((p) => !presents.contains(p.id)).map((p) => (ElementCv(refId: p.id, type: TypeElement.projet, puces: p.resultats.take(2).toList()), p.titre)),
      ...donnees.engagements.where((e) => !presents.contains(e.id)).map((e) => (ElementCv(refId: e.id, type: TypeElement.engagement), e.role.isNotEmpty ? e.role : e.structure)),
    ];

    Widget groupe(TypeElement type, String titre) {
      final els = c.elements.where((e) => e.type == type).toList();
      if (els.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JMonoLabel(titre),
          const SizedBox(height: 8),
          for (final (i, el) in els.indexed)
            if (_infos(el) case final infos?)
              _CarteElement(
                key: ValueKey(el.refId),
                el: el,
                titre: infos.titre,
                detail: infos.detail,
                premier: i == 0,
                dernier: i == els.length - 1,
                onMonter: () => _deplacer(el, -1),
                onDescendre: () => _deplacer(el, 1),
                onChanged: (n) => _remplacer(el, n),
              ),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JTextField(
            label: 'Titre du CV',
            controller: etat._titre,
            helper: 'Sous ton nom. Reprends l\'intitulé du poste visé, 80 caractères au plus.',
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            onChanged: (v) => etat._modifier(c.copyWith(titre: v.trim())),
          ),
          const SizedBox(height: 14),
          JTextField(
            label: 'Disponibilité',
            controller: etat._dispo,
            optional: true,
            hint: disponibiliteDe(donnees.profil.recherchesActives.firstOrNull),
            helper: 'Laisse vide pour reprendre ta recherche active.',
            onChanged: (v) => etat._modifier(c.copyWith(disponibilite: v.trim())),
          ),
          const SizedBox(height: 14),
          JTextArea(
            label: 'Profil (accroche)',
            controller: etat._accroche,
            optional: true,
            helper: 'Deux à trois lignes : ce que tu sais faire et ce que tu cherches.',
            minLines: 3,
            maxLines: 6,
            onChanged: (v) => etat._modifier(c.copyWith(accroche: v.trim())),
          ),
        ]),
      ),
      groupe(TypeElement.experience, 'Expériences'),
      groupe(TypeElement.projet, 'Projets'),
      groupe(TypeElement.engagement, 'Engagements'),
      if (absents.isNotEmpty) ...[
        const SizedBox(height: 20),
        const JMonoLabel('Dans ton profil, pas dans ce CV'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (el, nom) in absents)
            JTag(label: '+ $nom', onTap: () => etat._modifier(c.copyWith(elements: [...c.elements, el]))),
        ]),
      ],
      const SizedBox(height: 20),
      Text('Formations, langues et certifications viennent directement de ton profil.', style: JText.small),
      const SizedBox(height: 4),
      Align(alignment: Alignment.centerLeft, child: JLink(label: 'Modifier mon profil', onTap: () => context.go('/profil'))),
    ]);
  }
}

class _CarteElement extends StatefulWidget {
  const _CarteElement({
    super.key,
    required this.el,
    required this.titre,
    required this.detail,
    required this.premier,
    required this.dernier,
    required this.onMonter,
    required this.onDescendre,
    required this.onChanged,
  });
  final ElementCv el;
  final String titre;
  final String detail;
  final bool premier;
  final bool dernier;
  final VoidCallback onMonter;
  final VoidCallback onDescendre;
  final ValueChanged<ElementCv> onChanged;

  @override
  State<_CarteElement> createState() => _CarteElementState();
}

class _CarteElementState extends State<_CarteElement> {
  bool _ouvert = false;

  @override
  Widget build(BuildContext context) {
    final el = widget.el;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: el.visible ? JColors.surface : JColors.papier,
        borderRadius: JRadius.control,
        border: Border.all(color: _ouvert ? JColors.traitFort : JColors.trait),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: el.visible ? () => setState(() => _ouvert = !_ouvert) : null,
                child: Opacity(
                  opacity: el.visible ? 1 : 0.5,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.titre, style: JText.bodyStrong.copyWith(fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(
                      el.visible ? '${widget.detail}${widget.detail.isEmpty ? '' : ' · '}${pluriel(el.puces.length, 'point')}' : 'Masqué dans ce CV',
                      style: JText.small.copyWith(fontSize: 12.5),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ]),
                ),
              ),
            ),
            JIconButton(icon: JIcons.flecheHaut, tooltip: 'Monter', size: 28, onPressed: widget.premier ? null : widget.onMonter),
            JIconButton(icon: JIcons.flecheBas, tooltip: 'Descendre', size: 28, onPressed: widget.dernier ? null : widget.onDescendre),
            JIconButton(
              icon: el.visible ? JIcons.oeil : JIcons.oeilBarre,
              tooltip: el.visible ? 'Masquer dans ce CV' : 'Afficher dans ce CV',
              size: 28,
              onPressed: () {
                if (el.visible) setState(() => _ouvert = false);
                widget.onChanged(el.copyWith(visible: !el.visible));
              },
            ),
            if (el.visible)
              JIconButton(icon: _ouvert ? JIcons.flecheHaut : JIcons.modifier, tooltip: _ouvert ? 'Replier' : 'Modifier les points', size: 28, onPressed: () => setState(() => _ouvert = !_ouvert)),
          ]),
        ),
        if (_ouvert && el.visible)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: JListEditor(
              items: el.puces,
              helper: 'Un point par ligne, commence par un verbe au passé composé et chiffre le résultat si tu peux. Sans point, le CV reprend ceux du profil.',
              placeholder: 'Ajouter un point',
              ajouterLabel: 'Ajouter',
              onChanged: (p) => widget.onChanged(el.copyWith(puces: p)),
            ),
          ),
      ]),
    );
  }
}

class _OngletCompetences extends StatelessWidget {
  const _OngletCompetences({required this.etat, required this.profil, required this.c});
  final _EditeurCvScreenState etat;
  final Profil profil;
  final CvContenu c;

  @override
  Widget build(BuildContext context) {
    final toutes = profil.competences;
    if (toutes.isEmpty) {
      return JPanel(
        child: JEmptyState(
          titre: 'Aucune compétence dans ton profil',
          message: 'Ajoute tes logiciels et savoir-faire dans ton profil : ils apparaîtront ici.',
          action: JButton.secondary(label: 'Aller au profil', onPressed: () => context.go('/profil')),
        ),
      );
    }
    final choisies = c.competencesIds.isEmpty ? toutes.map((x) => x.id).toSet() : c.competencesIds.toSet();

    void basculer(Competence k, bool v) {
      final ids = [for (final x in toutes) if (x.id == k.id ? v : choisies.contains(x.id)) x.id];
      etat._modifier(c.copyWith(competencesIds: ids.length == toutes.length ? const [] : ids));
    }

    Widget groupe(String titre, Iterable<Competence> items) {
      if (items.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JMonoLabel(titre),
          const SizedBox(height: 6),
          for (final k in items)
            JCheckbox(
              value: choisies.contains(k.id),
              label: k.nom,
              detail: [if (k.domaine.isNotEmpty) majuscule(k.domaine), if (k.niveau != null) k.niveau!.label].join(' · ').ifEmptyNull,
              onChanged: (v) => basculer(k, v),
            ),
        ]),
      );
    }

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Compétences affichées', sousTitre: '${choisies.length} sur ${toutes.length}. Garde celles que l\'offre demande : 6 à 12 suffisent.'),
        groupe('Logiciels et outils', toutes.where((k) => k.categorie == CategorieCompetence.logiciel)),
        groupe('Méthodes et savoir-faire', toutes.where((k) => k.categorie == CategorieCompetence.savoirFaire)),
        Row(children: [
          JButton.ghost(label: 'Tout cocher', size: JButtonSize.small, onPressed: () => etat._modifier(c.copyWith(competencesIds: const []))),
        ]),
      ]),
    );
  }
}

class _OngletMiseEnPage extends StatelessWidget {
  const _OngletMiseEnPage({required this.etat, required this.profil, required this.c});
  final _EditeurCvScreenState etat;
  final Profil profil;
  final CvContenu c;

  @override
  Widget build(BuildContext context) {
    final masquees = c.sectionsMasquees.toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const JPanelHeader(titre: 'Modèle', sousTitre: 'Une colonne, texte réel, sans tableau : les cinq passent les logiciels de tri (ATS).'),
          for (final t in templatesCv)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoixTemplate(template: t, choisi: c.templateId == t.id, onTap: () => etat._modifier(c.copyWith(templateId: t.id))),
            ),
        ]),
      ),
      const SizedBox(height: 20),
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const JPanelHeader(titre: 'Photo'),
          JSwitch(
            value: c.afficherPhoto && profil.photoUrl != null,
            label: 'Afficher ma photo',
            detail: profil.photoUrl == null
                ? 'Ajoute d\'abord une photo dans ton profil.'
                : 'Courante en France mais jamais obligatoire. Pour un grand groupe ou une candidature à l\'étranger, un CV sans photo est souvent préférable.',
            onChanged: (v) {
              if (profil.photoUrl == null) {
                context.go('/profil');
                return;
              }
              etat._modifier(c.copyWith(afficherPhoto: v));
            },
          ),
        ]),
      ),
      const SizedBox(height: 20),
      JPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const JPanelHeader(titre: 'Sections', sousTitre: 'Décoche une section pour la retirer de ce CV sans la supprimer du profil.'),
          for (final s in TypeSection.values)
            JCheckbox(
              value: !masquees.contains(s),
              label: s.titre,
              onChanged: (v) {
                final n = {...masquees};
                v ? n.remove(s) : n.add(s);
                etat._modifier(c.copyWith(sectionsMasquees: TypeSection.values.where(n.contains).toList()));
              },
            ),
        ]),
      ),
    ]);
  }
}

class _Apercu extends StatelessWidget {
  const _Apercu({required this.pages, required this.pdf, required this.enCours});
  final List<Uint8List> pages;
  final CvPdf? pdf;
  final bool enCours;

  @override
  Widget build(BuildContext context) {
    final p = pdf;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const JMonoLabel('Aperçu A4'),
        const SizedBox(width: 10),
        if (enCours) const JSpinner(size: 12),
        const Spacer(),
        if (p != null)
          p.pages > 1
              ? JBadge(label: '${p.pages} pages : allège le contenu', fg: JColors.brique, bg: JColors.briquePale)
              : JBadge(label: p.resserrement > 0 ? '1 page, mise en page resserrée' : '1 page', fg: JColors.vert, bg: JColors.vertPale),
      ]),
      const SizedBox(height: 10),
      if (pages.isEmpty)
        AspectRatio(
          aspectRatio: 210 / 297,
          child: Container(
            decoration: BoxDecoration(color: JColors.surface, border: Border.all(color: JColors.trait)),
            child: const Center(child: JSpinner()),
          ),
        )
      else
        for (final (i, png) in pages.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: JColors.trait),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
            ),
            child: AnimatedOpacity(
              duration: JMotion.fast,
              opacity: enCours ? 0.75 : 1,
              child: AspectRatio(aspectRatio: 210 / 297, child: Image.memory(png, gaplessPlayback: true, fit: BoxFit.contain, filterQuality: FilterQuality.medium, semanticLabel: 'Aperçu du CV, page ${i + 1}')),
            ),
          ),
        ],
      if (p != null && p.pages > 1) ...[
        const SizedBox(height: 10),
        Text('Un CV de stage ou d\'alternance tient sur une page. Masque un projet ancien ou retire des points dans l\'onglet Contenu.', style: JText.small.copyWith(color: JColors.brique)),
      ],
    ]);
  }
}

extension on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}
