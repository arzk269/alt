import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/format.dart';
import '../../data/json.dart';
import '../../data/models/parcours.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../documents/cv_builder.dart';
import 'completude.dart';
import 'profil_forms.dart';
import 'profil_import.dart';
import '../../demo/demo.dart';
import '../../ui/photo.dart';

class ProfilScreen extends ConsumerStatefulWidget {
  const ProfilScreen({super.key});

  @override
  ConsumerState<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends ConsumerState<ProfilScreen> {
  final _cles = {for (final s in SectionProfil.values) s: GlobalKey()};
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _allerA(SectionProfil s) {
    final ctx = _cles[s]?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: JMotion.slow, curve: JMotion.curve, alignment: 0.02);
  }

  @override
  Widget build(BuildContext context) {
    final donnees = ref.watch(donneesProfilProvider);
    final taille = context.taille;

    return donnees.when(
      loading: () => const JPage(children: [JSkeletonPanel(lignes: 2), SizedBox(height: 16), JSkeletonPanel(), SizedBox(height: 16), JSkeletonPanel()]),
      error: (e, _) => JPage(children: [
        JEmptyState(
          titre: 'Impossible de charger ton profil',
          message: e is FirebaseException && e.code == 'permission-denied'
              ? 'La base de données refuse l\'accès à ton profil. Les règles de sécurité Firestore ne sont pas à jour.'
              : 'Vérifie ta connexion puis recharge la page.',
        ),
      ]),
      data: (d) {
        final completude = calculerCompletude(d);
        final sections = _Sections(d: d, completude: completude, cles: _cles);
        final entete = JCartouche(
          titre: 'Profil',
          reference: d.profil.nomComplet.isEmpty ? 'Ta base pour chaque CV' : '${d.profil.nomComplet} · base de chaque CV',
          etat: d.profil.updatedAt != null ? Text('Modifié ${relative(d.profil.updatedAt!)} à ${heure(d.profil.updatedAt!)}', style: JText.monoSmall) : null,
          actions: [
            JButton.secondary(label: 'Importer un CV', icon: JIcons.telecharger, onPressed: () => importerCv(context, ref)),
            JButton.secondary(label: 'Voir mon CV', icon: JIcons.fichier, onPressed: () => context.go('/cv')),
            if (context.estTelephone) JButton.ghost(label: 'Réglages', icon: JIcons.reglages, onPressed: () => context.go('/reglages')),
          ],
        );
        final completudeW = _PanneauCompletude(completude: completude, onConseil: _allerA);

        if (taille == JTaille.ordinateur) {
          return SelectionArea(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(40, 36, 40, 64),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    entete,
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 230, child: _Sommaire(completude: completude, onTap: _allerA)),
                      const SizedBox(width: 32),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [completudeW, const SizedBox(height: 20), sections])),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        }
        return JPage(children: [entete, completudeW, const SizedBox(height: 20), sections]);
      },
    );
  }
}

class _Sommaire extends StatelessWidget {
  const _Sommaire({required this.completude, required this.onTap});
  final Completude completude;
  final ValueChanged<SectionProfil> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const JMonoLabel('Sections'),
      const SizedBox(height: 10),
      for (final s in SectionProfil.values) _LigneSommaire(section: s, etat: completude.etats[s] ?? EtatSection.vide, onTap: () => onTap(s)),
    ]);
  }
}

class _LigneSommaire extends StatefulWidget {
  const _LigneSommaire({required this.section, required this.etat, required this.onTap});
  final SectionProfil section;
  final EtatSection etat;
  final VoidCallback onTap;

  @override
  State<_LigneSommaire> createState() => _LigneSommaireState();
}

class _LigneSommaireState extends State<_LigneSommaire> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final couleur = switch (widget.etat) {
      EtatSection.complet => JColors.vert,
      EtatSection.partiel => JColors.ambre,
      EtatSection.vide => JColors.rouge,
      EtatSection.facultatif => JColors.traitFort,
    };
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
          decoration: BoxDecoration(color: _hover ? JColors.surfaceAlt : Colors.transparent, borderRadius: JRadius.control),
          child: Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.section.titre, style: JText.body.copyWith(fontSize: 13.5, color: _hover ? JColors.encre : JColors.graphite))),
          ]),
        ),
      ),
    );
  }
}

class _PanneauCompletude extends StatelessWidget {
  const _PanneauCompletude({required this.completude, required this.onConseil});
  final Completude completude;
  final ValueChanged<SectionProfil> onConseil;

  @override
  Widget build(BuildContext context) {
    final conseils = completude.conseils.take(3).toList();
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${completude.score}', style: JText.display.copyWith(fontFamily: JText.mono, fontSize: 30)),
          Padding(padding: const EdgeInsets.only(bottom: 5, left: 2), child: Text('/100', style: JText.monoSmall)),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                completude.score >= 85 ? 'Profil solide : tes CV seront précis et complets.' : 'Complétude du profil : plus il est précis, meilleurs sont tes CV.',
                style: JText.small.copyWith(fontSize: 13.5),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        JJalonBar(valeur: completude.score / 100, segments: 20),
        if (conseils.isNotEmpty) ...[
          const SizedBox(height: 16),
          const JMonoLabel('À faire en priorité'),
          const SizedBox(height: 8),
          for (final c in conseils)
            _Conseil(conseil: c, onTap: () => onConseil(c.section)),
        ],
      ]),
    );
  }
}

class _Conseil extends StatefulWidget {
  const _Conseil({required this.conseil, required this.onTap});
  final Conseil conseil;
  final VoidCallback onTap;

  @override
  State<_Conseil> createState() => _ConseilState();
}

class _ConseilState extends State<_Conseil> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: BoxDecoration(color: _hover ? JColors.papier : Colors.transparent, borderRadius: JRadius.control),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(width: 10, height: 2, color: widget.conseil.prioritaire ? JColors.rouge : JColors.traitFort),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.conseil.message, style: JText.body.copyWith(fontSize: 13.5))),
            const Icon(JIcons.droite, size: 14, color: JColors.gris),
          ]),
        ),
      ),
    );
  }
}

class _Sections extends ConsumerWidget {
  const _Sections({required this.d, required this.completude, required this.cles});
  final DonneesProfil d;
  final Completude completude;
  final Map<SectionProfil, GlobalKey> cles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repositoryProvider)!;
    final p = d.profil;

    Widget section(SectionProfil s, {required Widget child, Widget? action, String? sousTitre}) => Padding(
          key: cles[s],
          padding: const EdgeInsets.only(bottom: 20),
          child: JPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              JPanelHeader(titre: s.titre, sousTitre: sousTitre, trailing: action, badge: _BadgeEtat(completude.etats[s] ?? EtatSection.vide)),
              child,
            ]),
          ),
        );

    Future<void> supprimerDocAvecAnnulation(String collection, String id, Json data, String libelle) async {
      await repo.supprimerDoc(collection, id);
      toast('$libelle supprimé${libelle.endsWith('e') ? 'e' : ''}.', actionLabel: 'Annuler', onAction: () => repo.restaurerDoc(collection, id, data));
    }

    Future<void> majListe(String champ, List<Json> nouvelle, List<Json> ancienne, {String? message}) async {
      await repo.sauverListe(champ, nouvelle);
      if (message != null) toast(message, actionLabel: 'Annuler', onAction: () => repo.sauverListe(champ, ancienne));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      section(SectionProfil.identite, child: _Identite(profil: p)),

      section(
        SectionProfil.recherche,
        sousTitre: 'Utilisé pour l\'analyse des offres et la ligne de disponibilité du CV.',
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final r = await editer<Recherche>(context, titre: 'Nouvelle recherche', formulaire: (k) => RechercheForm(key: k));
            if (r != null) await repo.sauverListe('recherches', [...p.recherches.map((e) => e.toJson()), r.toJson()]);
          },
        ),
        child: p.recherches.isEmpty
            ? const _Vide('Indique si tu cherches une alternance ou un stage, avec la durée et la date de début.')
            : Column(children: [
                for (final r in p.recherches)
                  _Carte(
                    titre: '${r.type.label}${r.intitule.isNotEmpty ? ' · ${r.intitule}' : ''}',
                    sousTitre: disponibiliteDe(r),
                    meta: r.active ? null : 'INACTIVE',
                    avertissement: r.dateDebut == null || r.dureeMois == null ? 'Durée ou date de début manquante' : null,
                    onEdit: () async {
                      final n = await editer<Recherche>(context, titre: 'Modifier la recherche', formulaire: (k) => RechercheForm(key: k, initial: r));
                      if (n != null) await repo.sauverListe('recherches', p.recherches.map((e) => (e.id == r.id ? n : e).toJson()).toList());
                    },
                    onDelete: () => majListe(
                      'recherches',
                      p.recherches.where((e) => e.id != r.id).map((e) => e.toJson()).toList(),
                      p.recherches.map((e) => e.toJson()).toList(),
                      message: 'Recherche supprimée.',
                    ),
                  ),
              ]),
      ),

      section(
        SectionProfil.formations,
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final f = await editer<Formation>(context, titre: 'Nouvelle formation', formulaire: (k) => FormationForm(key: k));
            if (f != null) await repo.sauverDoc('formations', '', f.toJson());
          },
        ),
        child: d.formations.isEmpty
            ? const _Vide('Commence par ta formation en cours.')
            : Column(children: [
                for (final f in d.formations)
                  _Carte(
                    titre: f.intitule,
                    sousTitre: [f.etablissement, f.ville].where((s) => s.isNotEmpty).join(', '),
                    meta: periodeCourte(f.dateDebut, f.dateFin, enCours: false),                    tags: f.modules,
                    avertissement: f.modules.isEmpty ? 'Ajoute 3 à 5 modules clés' : null,
                    onEdit: () async {
                      final n = await editer<Formation>(context, titre: 'Modifier la formation', formulaire: (k) => FormationForm(key: k, initial: f));
                      if (n != null) await repo.sauverDoc('formations', f.id, n.toJson());
                    },
                    onDelete: () => supprimerDocAvecAnnulation('formations', f.id, f.toJson(), 'Formation'),
                  ),
              ]),
      ),

      section(
        SectionProfil.experiences,
        sousTitre: 'Stages, alternances, jobs étudiants : chaque mission et chaque résultat peut devenir une ligne de CV.',
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final e = await editer<Experience>(context, titre: 'Nouvelle expérience', largeur: 720, formulaire: (k) => ExperienceForm(key: k));
            if (e != null) await repo.sauverDoc('experiences', '', e.toJson());
          },
        ),
        child: d.experiences.isEmpty
            ? const _Vide('Aucune expérience pour l\'instant. Un stage ouvrier ou un job étudiant compte aussi.')
            : Column(children: [
                for (final e in d.experiences)
                  _Carte(
                    titre: e.poste,
                    sousTitre: [e.entreprise, e.ville, e.type.label].where((s) => s.isNotEmpty).join(' · '),
                    meta: periodeCourte(e.dateDebut, e.dateFin, enCours: e.enCours),                    lignes: [...e.missions.take(2), ...e.realisations.take(1)],
                    tags: e.outils,
                    avertissement: e.realisations.isEmpty ? 'Aucun résultat : ajoute ce que ton travail a produit' : (e.missions.length < 2 ? 'Détaille au moins deux missions' : null),
                    onEdit: () async {
                      final n = await editer<Experience>(context, titre: 'Modifier l\'expérience', largeur: 720, formulaire: (k) => ExperienceForm(key: k, initial: e));
                      if (n != null) await repo.sauverDoc('experiences', e.id, n.toJson());
                    },
                    onDelete: () => supprimerDocAvecAnnulation('experiences', e.id, e.toJson(), 'Expérience'),
                  ),
              ]),
      ),

      section(
        SectionProfil.projets,
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final pr = await editer<Projet>(context, titre: 'Nouveau projet', largeur: 680, formulaire: (k) => ProjetForm(key: k));
            if (pr != null) await repo.sauverDoc('projets', '', pr.toJson());
          },
        ),
        child: d.projets.isEmpty
            ? const _Vide('Projets de cours, projets personnels, compétitions : ils comptent beaucoup pour un étudiant.')
            : Column(children: [
                for (final pr in d.projets)
                  _Carte(
                    titre: pr.titre,
                    sousTitre: pr.cadreLibelle,
                    meta: periodeCourte(pr.dateDebut, pr.dateFin),                    lignes: pr.resultats.take(2).toList(),
                    tags: pr.outils,
                    avertissement: pr.resultats.isEmpty ? 'Ajoute le résultat du projet' : null,
                    onEdit: () async {
                      final n = await editer<Projet>(context, titre: 'Modifier le projet', largeur: 680, formulaire: (k) => ProjetForm(key: k, initial: pr));
                      if (n != null) await repo.sauverDoc('projets', pr.id, n.toJson());
                    },
                    onDelete: () => supprimerDocAvecAnnulation('projets', pr.id, pr.toJson(), 'Projet'),
                  ),
              ]),
      ),

      section(
        SectionProfil.competences,
        sousTitre: 'Les logiciels sont cherchés mot pour mot par les logiciels de tri des recruteurs.',
        child: _Competences(profil: p, majListe: majListe),
      ),

      section(
        SectionProfil.langues,
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final l = await editer<Langue>(context, titre: 'Nouvelle langue', largeur: 520, formulaire: (k) => LangueForm(key: k));
            if (l != null) await repo.sauverListe('langues', [...p.langues.map((e) => e.toJson()), l.toJson()]);
          },
        ),
        child: p.langues.isEmpty
            ? const _Vide('Ajoute au moins le français et l\'anglais.')
            : Wrap(spacing: 8, runSpacing: 8, children: [
                for (final l in p.langues)
                  JTag(
                    label: l.nom,
                    detail: l.niveau.court + (l.test.isNotEmpty ? ' · ${l.test}' : ''),
                    onTap: () async {
                      final n = await editer<Langue>(context, titre: 'Modifier la langue', largeur: 520, formulaire: (k) => LangueForm(key: k, initial: l));
                      if (n != null) await repo.sauverListe('langues', p.langues.map((e) => (e.id == l.id ? n : e).toJson()).toList());
                    },
                    onRemove: () => majListe(
                      'langues',
                      p.langues.where((e) => e.id != l.id).map((e) => e.toJson()).toList(),
                      p.langues.map((e) => e.toJson()).toList(),
                      message: '${l.nom} retiré.',
                    ),
                  ),
              ]),
      ),

      section(SectionProfil.certifications, child: _Certifications(profil: p, majListe: majListe)),

      section(
        SectionProfil.engagements,
        sousTitre: 'Facultatif, mais très regardé chez les étudiants.',
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final g = await editer<Engagement>(context, titre: 'Nouvel engagement', formulaire: (k) => EngagementForm(key: k));
            if (g != null) await repo.sauverDoc('engagements', '', g.toJson());
          },
        ),
        child: d.engagements.isEmpty
            ? const _Vide('BDE, Formula Student, Junior-Entreprise, bénévolat…')
            : Column(children: [
                for (final g in d.engagements)
                  _Carte(
                    titre: g.role.isNotEmpty ? g.role : g.structure,
                    sousTitre: g.role.isNotEmpty ? g.structure : '',
                    meta: periodeCourte(g.dateDebut, g.dateFin, enCours: g.enCours),                    lignes: g.description.isNotEmpty ? [g.description] : const [],
                    onEdit: () async {
                      final n = await editer<Engagement>(context, titre: 'Modifier l\'engagement', formulaire: (k) => EngagementForm(key: k, initial: g));
                      if (n != null) await repo.sauverDoc('engagements', g.id, n.toJson());
                    },
                    onDelete: () => supprimerDocAvecAnnulation('engagements', g.id, g.toJson(), 'Engagement'),
                  ),
              ]),
      ),

      section(
        SectionProfil.distinctions,
        sousTitre: 'Prix, concours, publications, posters, présentations.',
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final x = await editer<Distinction>(context, titre: 'Nouvelle distinction', formulaire: (k) => DistinctionForm(key: k));
            if (x != null) await repo.sauverListe('distinctions', [...p.distinctions.map((e) => e.toJson()), x.toJson()]);
          },
        ),
        child: p.distinctions.isEmpty
            ? const _Vide('Facultatif.')
            : Column(children: [
                for (final x in p.distinctions)
                  _Carte(
                    titre: x.titre,
                    sousTitre: [x.type.label, x.contexte].where((s) => s.isNotEmpty).join(' · '),
                    meta: x.date != null ? moisAnneeCourt(x.date!).toUpperCase() : null,
                    onEdit: () async {
                      final n = await editer<Distinction>(context, titre: 'Modifier', formulaire: (k) => DistinctionForm(key: k, initial: x));
                      if (n != null) await repo.sauverListe('distinctions', p.distinctions.map((e) => (e.id == x.id ? n : e).toJson()).toList());
                    },
                    onDelete: () => majListe(
                      'distinctions',
                      p.distinctions.where((e) => e.id != x.id).map((e) => e.toJson()).toList(),
                      p.distinctions.map((e) => e.toJson()).toList(),
                      message: 'Élément supprimé.',
                    ),
                  ),
              ]),
      ),

      section(
        SectionProfil.interets,
        action: JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final i = await editer<Interet>(context, titre: 'Nouveau centre d\'intérêt', largeur: 480, formulaire: (k) => InteretForm(key: k));
            if (i != null) await repo.sauverListe('interets', [...p.interets.map((e) => e.toJson()), i.toJson()]);
          },
        ),
        child: p.interets.isEmpty
            ? const _Vide('Facultatif. Un détail concret (« semi-marathon en 1 h 50 ») fait souvent une bonne question d\'entretien.')
            : Wrap(spacing: 8, runSpacing: 8, children: [
                for (final i in p.interets)
                  JTag(
                    label: i.nom,
                    detail: i.detail.isEmpty ? null : i.detail,
                    onTap: () async {
                      final n = await editer<Interet>(context, titre: 'Modifier', largeur: 480, formulaire: (k) => InteretForm(key: k, initial: i));
                      if (n != null) await repo.sauverListe('interets', p.interets.map((e) => (e.id == i.id ? n : e).toJson()).toList());
                    },
                    onRemove: () => majListe(
                      'interets',
                      p.interets.where((e) => e.id != i.id).map((e) => e.toJson()).toList(),
                      p.interets.map((e) => e.toJson()).toList(),
                      message: '${i.nom} retiré.',
                    ),
                  ),
              ]),
      ),
    ]);
  }
}

class _BadgeEtat extends StatelessWidget {
  const _BadgeEtat(this.etat);
  final EtatSection etat;

  @override
  Widget build(BuildContext context) => switch (etat) {
        EtatSection.complet => const JBadge(label: 'Complet', fg: JColors.vert, bg: JColors.vertPale),
        EtatSection.partiel => const JBadge(label: 'À compléter', fg: JColors.ambre, bg: JColors.amberPale),
        EtatSection.vide => const JBadge(label: 'Vide', fg: JColors.rouge, bg: JColors.rougePale),
        EtatSection.facultatif => const JBadge(label: 'Facultatif'),
      };
}

class _Vide extends StatelessWidget {
  const _Vide(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: JColors.papier, borderRadius: JRadius.control, border: Border.all(color: JColors.trait)),
        child: Text(message, style: JText.small.copyWith(fontSize: 13.5)),
      );
}

class _Carte extends StatefulWidget {
  const _Carte({required this.titre, required this.onEdit, required this.onDelete, this.sousTitre = '', this.meta, this.lignes = const [], this.tags = const [], this.avertissement});
  final String titre;
  final String sousTitre;
  final String? meta;
  final List<String> lignes;
  final List<String> tags;
  final String? avertissement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_Carte> createState() => _CarteState();
}

class _CarteState extends State<_Carte> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tactile = !context.estOrdinateur;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onEdit,
        child: AnimatedContainer(
          duration: JMotion.fast,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            color: JColors.surface,
            borderRadius: JRadius.control,
            border: Border.all(color: _hover ? JColors.traitFort : JColors.trait),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 4, children: [
                  Text(widget.titre, style: JText.bodyStrong),
                  if (widget.meta != null && widget.meta!.isNotEmpty) Text(widget.meta!, style: JText.monoSmall.copyWith(fontSize: 11)),
                ]),
                if (widget.sousTitre.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(widget.sousTitre, style: JText.small)),
                for (final l in widget.lignes)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(width: 8, height: 1, margin: const EdgeInsets.only(top: 10, right: 8), color: JColors.traitFort),
                      Expanded(child: Text(l, style: JText.body.copyWith(fontSize: 13.5, color: JColors.graphite), maxLines: 2, overflow: TextOverflow.ellipsis)),
                    ]),
                  ),
                if (widget.tags.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(spacing: 6, runSpacing: 6, children: widget.tags.take(8).map((t) => JBadge(label: t)).toList()),
                  ),
                if (widget.avertissement != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      const Icon(JIcons.info, size: 13, color: JColors.ambre),
                      const SizedBox(width: 6),
                      Flexible(child: Text(widget.avertissement!, style: JText.small.copyWith(color: JColors.ambre, fontSize: 12.5))),
                    ]),
                  ),
              ]),
            ),
            AnimatedOpacity(
              duration: JMotion.fast,
              opacity: _hover || tactile ? 1 : 0,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                JIconButton(icon: JIcons.modifier, tooltip: 'Modifier', onPressed: widget.onEdit),
                JIconButton(icon: JIcons.supprimer, tooltip: 'Supprimer', danger: true, onPressed: widget.onDelete),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Identite extends ConsumerStatefulWidget {
  const _Identite({required this.profil});
  final Profil profil;

  @override
  ConsumerState<_Identite> createState() => _IdentiteState();
}

class _IdentiteState extends ConsumerState<_Identite> {
  bool _photoEnCours = false;

  Future<void> _maj(String champ, String valeur, String actuel) async {
    if (valeur.trim() == actuel) return;
    await ref.read(repositoryProvider)!.majProfil({champ: valeur.trim()});
  }

  Future<void> _changerPhoto() async {
    final fichier = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, maxHeight: 1000, imageQuality: 86);
    if (fichier == null) return;
    final octets = await fichier.readAsBytes();
    if (octets.length > 4 * 1024 * 1024) {
      toastErreur('Image trop lourde (4 Mo maximum).');
      return;
    }
    setState(() => _photoEnCours = true);
    try {
      final uid = ref.read(uidProvider)!;
      if (modeDemo) {
        await ref.read(repositoryProvider)!.majProfil({'photoUrl': 'data:image/jpeg;base64,${base64Encode(octets)}'});
        toastSucces('Photo mise à jour.');
        return;
      }
      final type = fichier.mimeType ?? (fichier.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
      final refPhoto = FirebaseStorage.instance.ref('profils/$uid/photo');
      await refPhoto.putData(octets, SettableMetadata(contentType: type, cacheControl: 'public,max-age=300'));
      final url = await refPhoto.getDownloadURL();
      await ref.read(repositoryProvider)!.majProfil({'photoUrl': url});
      toastSucces('Photo mise à jour.');
    } catch (_) {
      toastErreur('Impossible d\'envoyer la photo. Réessaie.');
    } finally {
      if (mounted) setState(() => _photoEnCours = false);
    }
  }

  Future<void> _retirerPhoto() async {
    final uid = ref.read(uidProvider)!;
    if (!modeDemo) await FirebaseStorage.instance.ref('profils/$uid/photo').delete().catchError((_) {});
    await ref.read(repositoryProvider)!.majProfil({'photoUrl': null});
    toast('Photo retirée.');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profil;
    final telephone = context.estTelephone;
    Widget ligne(List<Widget> champs) => telephone
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, c) in champs.indexed) ...[if (i > 0) const SizedBox(height: 16), c]])
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (i, c) in champs.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: c)]]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(
          width: 64,
          height: 80,
          decoration: BoxDecoration(color: JColors.surfaceAlt, borderRadius: JRadius.control, border: Border.all(color: JColors.trait)),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          child: _photoEnCours
              ? const JSpinner()
              : (p.photoUrl != null
                  ? imagePhoto(p.photoUrl!, largeur: 64, hauteur: 80, erreur: () => Text(p.initiales, style: JText.monoValue))
                  : Text(p.initiales.isEmpty ? '?' : p.initiales, style: JText.monoValue.copyWith(color: JColors.gris))),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Photo', style: JText.label),
            const SizedBox(height: 2),
            Text('Facultative. Elle n\'apparaît sur un CV que si tu l\'actives pour ce CV.', style: JText.small),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              JButton.secondary(label: p.photoUrl == null ? 'Ajouter une photo' : 'Changer', size: JButtonSize.small, onPressed: _changerPhoto),
              if (p.photoUrl != null) JButton.ghost(label: 'Retirer', size: JButtonSize.small, onPressed: _retirerPhoto),
            ]),
          ]),
        ),
      ]),
      const SizedBox(height: 20),
      ligne([
        JTextField(key: ValueKey('prenom-${p.prenom.isEmpty}'), label: 'Prénom', initialValue: p.prenom, autofillHints: const [AutofillHints.givenName], onBlur: (v) => _maj('prenom', v, p.prenom)),
        JTextField(key: ValueKey('nom-${p.nom.isEmpty}'), label: 'Nom', initialValue: p.nom, autofillHints: const [AutofillHints.familyName], onBlur: (v) => _maj('nom', v, p.nom)),
      ]),
      const SizedBox(height: 16),
      JTextField(
        label: 'Titre de profil',
        initialValue: p.titre,
        hint: 'Élève ingénieur en mécanique et énergétique',
        helper: 'Affiché sous ton nom. Jalon l\'adapte à chaque offre.',
        onBlur: (v) => _maj('titre', v, p.titre),
      ),
      const SizedBox(height: 16),
      ligne([
        JTextField(label: 'Email affiché sur le CV', initialValue: p.emailCv.isNotEmpty ? p.emailCv : p.emailCompte, keyboardType: TextInputType.emailAddress, onBlur: (v) => _maj('emailCv', v, p.emailCv)),
        JTextField(label: 'Téléphone', initialValue: p.telephone, keyboardType: TextInputType.phone, autofillHints: const [AutofillHints.telephoneNumber], hint: '+33 6 12 34 56 78', onBlur: (v) => _maj('telephone', v, p.telephone)),
      ]),
      const SizedBox(height: 16),
      ligne([
        JTextField(label: 'Ville', initialValue: p.ville, hint: 'Paris', onBlur: (v) => _maj('ville', v, p.ville)),
        JTextField(label: 'LinkedIn', initialValue: p.linkedin, optional: true, keyboardType: TextInputType.url, hint: 'linkedin.com/in/…', onBlur: (v) => _maj('linkedin', v, p.linkedin)),
      ]),
      const SizedBox(height: 16),
      JTextField(label: 'Site, GitHub ou portfolio', initialValue: p.siteWeb, optional: true, keyboardType: TextInputType.url, onBlur: (v) => _maj('siteWeb', v, p.siteWeb)),
      const SizedBox(height: 16),
      JTextArea(
        label: 'Accroche',
        optional: true,
        initialValue: p.accroche,
        hint: 'Deux phrases : ce que tu sais faire de plus utile et ce que tu cherches.',
        helper: 'Sert de base au CV général. Pour chaque offre, Jalon en rédige une version ciblée.',
        minLines: 2,
        maxLines: 5,
        onBlur: (v) => _maj('accroche', v, p.accroche),
      ),
    ]);
  }
}

class _Competences extends ConsumerWidget {
  const _Competences({required this.profil, required this.majListe});
  final Profil profil;
  final Future<void> Function(String champ, List<Json> nouvelle, List<Json> ancienne, {String? message}) majListe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repositoryProvider)!;
    final logiciels = profil.competences.where((c) => c.categorie == CategorieCompetence.logiciel).toList();
    final savoirs = profil.competences.where((c) => c.categorie == CategorieCompetence.savoirFaire).toList();
    final tout = profil.competences.map((e) => e.toJson()).toList();

    Future<void> ajouter(CategorieCompetence cat) async {
      final c = await editer<Competence>(context, titre: cat == CategorieCompetence.logiciel ? 'Nouveau logiciel' : 'Nouveau savoir-faire', largeur: 520, formulaire: (k) => CompetenceForm(key: k, categorie: cat));
      if (c != null) await repo.sauverListe('competences', [...tout, c.toJson()]);
    }

    Widget groupe(String titre, List<Competence> liste, CategorieCompetence cat, String vide) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: JMonoLabel(titre)),
            JButton.ghost(label: 'Ajouter', icon: JIcons.nouvelle, size: JButtonSize.small, onPressed: () => ajouter(cat)),
          ]),
          const SizedBox(height: 8),
          if (liste.isEmpty)
            _Vide(vide)
          else
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in liste)
                JTag(
                  label: c.nom,
                  detail: c.niveau?.label ?? (c.categorie == CategorieCompetence.logiciel ? 'niveau ?' : null),
                  onTap: () async {
                    final n = await editer<Competence>(context, titre: 'Modifier', largeur: 520, formulaire: (k) => CompetenceForm(key: k, initial: c));
                    if (n != null) await repo.sauverListe('competences', profil.competences.map((e) => (e.id == c.id ? n : e).toJson()).toList());
                  },
                  onRemove: () => majListe('competences', profil.competences.where((e) => e.id != c.id).map((e) => e.toJson()).toList(), tout, message: '${c.nom} retiré.'),
                ),
            ]),
        ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      groupe('Logiciels et langages', logiciels, CategorieCompetence.logiciel, 'Ansys, CATIA, SolidWorks, Python, MATLAB…'),
      const SizedBox(height: 20),
      groupe('Savoir-faire', savoirs, CategorieCompetence.savoirFaire, 'Dimensionnement, calcul thermique, cotation ISO GPS, AMDEC…'),
    ]);
  }
}

class _Certifications extends ConsumerWidget {
  const _Certifications({required this.profil, required this.majListe});
  final Profil profil;
  final Future<void> Function(String champ, List<Json> nouvelle, List<Json> ancienne, {String? message}) majListe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repositoryProvider)!;
    final p = profil;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: JMonoLabel('Certifications et habilitations')),
        JButton.ghost(
          label: 'Ajouter',
          icon: JIcons.nouvelle,
          size: JButtonSize.small,
          onPressed: () async {
            final c = await editer<Certification>(context, titre: 'Nouvelle certification', largeur: 520, formulaire: (k) => CertificationForm(key: k));
            if (c != null) await repo.sauverListe('certifications', [...p.certifications.map((e) => e.toJson()), c.toJson()]);
          },
        ),
      ]),
      const SizedBox(height: 8),
      if (p.certifications.isEmpty)
        const _Vide('Habilitation électrique, SST, CACES, certification logicielle…')
      else
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in p.certifications)
            JTag(
              label: c.nom,
              detail: c.annee?.toString(),
              onTap: () async {
                final n = await editer<Certification>(context, titre: 'Modifier', largeur: 520, formulaire: (k) => CertificationForm(key: k, initial: c));
                if (n != null) await repo.sauverListe('certifications', p.certifications.map((e) => (e.id == c.id ? n : e).toJson()).toList());
              },
              onRemove: () => majListe(
                'certifications',
                p.certifications.where((e) => e.id != c.id).map((e) => e.toJson()).toList(),
                p.certifications.map((e) => e.toJson()).toList(),
                message: 'Certification retirée.',
              ),
            ),
        ]),
      const SizedBox(height: 20),
      const JMonoLabel('Permis'),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final permis in permisDisponibles)
          _Choix(
            label: permis,
            actif: p.permis.contains(permis),
            onTap: () => repo.majProfil({'permis': p.permis.contains(permis) ? p.permis.where((x) => x != permis).toList() : [...p.permis, permis]}),
          ),
      ]),
      const SizedBox(height: 12),
      JSwitch(value: p.vehicule, onChanged: (v) => repo.majProfil({'vehicule': v}), label: 'Véhiculé', detail: 'Souvent demandé pour les sites industriels peu desservis.'),
    ]);
  }
}

class _Choix extends StatelessWidget {
  const _Choix({required this.label, required this.actif, required this.onTap});
  final String label;
  final bool actif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: JMotion.fast,
          width: 44,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: actif ? JColors.encre : JColors.surface,
            borderRadius: JRadius.control,
            border: Border.all(color: actif ? JColors.encre : JColors.traitFort),
          ),
          child: Text(label, style: JText.monoValue.copyWith(color: actif ? Colors.white : JColors.encre, fontSize: 12.5)),
        ),
      ),
    );
  }
}
