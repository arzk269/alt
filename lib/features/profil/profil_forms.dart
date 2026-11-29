import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/functions.dart';
import '../../data/json.dart';
import '../../data/models/parcours.dart';
import '../../data/models/profil.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/list_editor.dart';
import '../../ui/modal.dart';
import '../../ui/month_field.dart';
import '../../ui/popover.dart';
import '../../ui/tags_input.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';

abstract class EditeurState<W extends StatefulWidget, T> extends State<W> {
  T? valider();
}

Future<T?> editer<T>(
  BuildContext context, {
  required String titre,
  String? sousTitre,
  required Widget Function(GlobalKey<EditeurState<StatefulWidget, T>> key) formulaire,
  double largeur = 620,
}) {
  final key = GlobalKey<EditeurState<StatefulWidget, T>>();
  return showJModal<T>(
    context: context,
    titre: titre,
    sousTitre: sousTitre,
    largeur: largeur,
    builder: (_) => formulaire(key),
    actions: (ctx) => [
      JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop()),
      JButton(
        label: 'Enregistrer',
        onPressed: () {
          final v = key.currentState?.valider();
          if (v != null) Navigator.of(ctx).pop(v);
        },
      ),
    ],
  );
}

class _Grille extends StatelessWidget {
  const _Grille({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (context.estTelephone) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(height: 16), c],
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: c)],
    ]);
  }
}

const _espace = SizedBox(height: 16);

String? _requis(String v, String nom) => v.trim().isEmpty ? '$nom est obligatoire.' : null;

class RechercheForm extends StatefulWidget {
  const RechercheForm({super.key, this.initial});
  final Recherche? initial;

  @override
  State<RechercheForm> createState() => _RechercheFormState();
}

class _RechercheFormState extends EditeurState<RechercheForm, Recherche> {
  late Recherche r = widget.initial ?? Recherche(id: newId(), type: TypeContrat.alternance, dureeMois: 24, rythme: '');
  late final _intitule = TextEditingController(text: r.intitule);
  late final _rythme = TextEditingController(text: r.rythme);
  late final _niveau = TextEditingController(text: r.niveau);
  late final _duree = TextEditingController(text: r.dureeMois?.toString() ?? '');
  String? _erreurDuree;

  @override
  Recherche? valider() {
    final duree = int.tryParse(_duree.text.trim());
    if (_duree.text.trim().isNotEmpty && (duree == null || duree < 1 || duree > 48)) {
      setState(() => _erreurDuree = 'Entre 1 et 48 mois.');
      return null;
    }
    return r.copyWith(intitule: _intitule.text.trim(), rythme: _rythme.text.trim(), niveau: _niveau.text.trim(), dureeMois: () => duree);
  }

  @override
  Widget build(BuildContext context) {
    final alternance = r.type == TypeContrat.alternance;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const JFieldLabel('Type de contrat'),
      Align(
        alignment: Alignment.centerLeft,
        child: JSegmented<TypeContrat>(
          items: const [(TypeContrat.alternance, 'Alternance'), (TypeContrat.stage, 'Stage')],
          value: r.type,
          onChanged: (v) => setState(() => r = r.copyWith(type: v, natureStage: () => v == TypeContrat.stage ? (r.natureStage ?? NatureStage.assistantIngenieur) : null)),
        ),
      ),
      _espace,
      JTextField(label: 'Poste visé', controller: _intitule, optional: true, hint: 'Ingénieur calcul, ingénieur méthodes…'),
      _espace,
      _Grille(children: [
        JMonthField(label: 'Début souhaité', value: r.dateDebut, onChanged: (d) => setState(() => r = r.copyWith(dateDebut: () => d))),
        JTextField(
          label: 'Durée (mois)',
          controller: _duree,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          error: _erreurDuree,
          hint: alternance ? '12, 24 ou 36' : '2 à 6',
        ),
      ]),
      _espace,
      if (alternance)
        JTextField(label: 'Rythme', controller: _rythme, optional: true, hint: '3 semaines entreprise / 1 semaine école')
      else ...[
        JSelect<NatureStage>(
          label: 'Nature du stage',
          value: r.natureStage,
          options: NatureStage.values.map((n) => JOption(n, n.label)).toList(),
          onChanged: (v) => setState(() => r = r.copyWith(natureStage: () => v)),
        ),
        _espace,
        JCheckbox(value: r.obligatoire, onChanged: (v) => setState(() => r = r.copyWith(obligatoire: v)), label: 'Stage obligatoire dans ma formation'),
      ],
      _espace,
      JTextField(label: 'Niveau d\'études pendant la période', controller: _niveau, optional: true, hint: 'M1, M2, 4e année…'),
      _espace,
      JTagsInput(
        label: 'Zones géographiques acceptées',
        optional: true,
        valeurs: r.zones,
        onChanged: (v) => setState(() => r = r.copyWith(zones: v)),
        hint: 'Île-de-France, Lyon, toute la France…',
        suggestions: const ['Île-de-France', 'Toute la France', 'Lyon', 'Toulouse', 'Grenoble', 'Nantes', 'Bordeaux'],
      ),
      _espace,
      JSwitch(value: r.teletravail, onChanged: (v) => setState(() => r = r.copyWith(teletravail: v)), label: 'Ouvert au télétravail partiel'),
      const SizedBox(height: 10),
      JSwitch(
        value: r.active,
        onChanged: (v) => setState(() => r = r.copyWith(active: v)),
        label: 'Recherche active',
        detail: 'Une recherche inactive n\'est plus utilisée pour l\'analyse des offres.',
      ),
    ]);
  }
}

class FormationForm extends StatefulWidget {
  const FormationForm({super.key, this.initial});
  final Formation? initial;

  @override
  State<FormationForm> createState() => _FormationFormState();
}

class _FormationFormState extends EditeurState<FormationForm, Formation> {
  late final f = widget.initial;
  late final _diplome = TextEditingController(text: f?.diplome ?? '');
  late final _specialite = TextEditingController(text: f?.specialite ?? '');
  late final _etab = TextEditingController(text: f?.etablissement ?? '');
  late final _ville = TextEditingController(text: f?.ville ?? '');
  late final _annee = TextEditingController(text: f?.anneeActuelle ?? '');
  late final _mention = TextEditingController(text: f?.mention ?? '');
  late DateTime? _debut = f?.dateDebut;
  late DateTime? _fin = f?.dateFin;
  late bool _enCours = f?.enCours ?? false;
  late List<String> _modules = [...?f?.modules];
  final _erreurs = <String, String?>{};

  @override
  Formation? valider() {
    _erreurs
      ..clear()
      ..['diplome'] = _requis(_diplome.text, 'Le diplôme')
      ..['etab'] = _requis(_etab.text, 'L\'établissement')
      ..['debut'] = _debut == null ? 'Indique la date de début.' : null;
    setState(() {});
    if (_erreurs.values.any((e) => e != null)) return null;
    return Formation(
      id: f?.id ?? '',
      diplome: _diplome.text.trim(),
      specialite: _specialite.text.trim(),
      etablissement: _etab.text.trim(),
      ville: _ville.text.trim(),
      dateDebut: _debut,
      dateFin: _fin,
      enCours: _enCours,
      anneeActuelle: _enCours ? _annee.text.trim() : '',
      mention: _mention.text.trim(),
      modules: _modules,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Grille(children: [
        JTextField(label: 'Diplôme', controller: _diplome, hint: 'Master Mécanique', error: _erreurs['diplome']),
        JTextField(label: 'Spécialité ou parcours', controller: _specialite, optional: true, hint: 'parcours Énergétique'),
      ]),
      _espace,
      _Grille(children: [
        JTextField(label: 'Établissement', controller: _etab, hint: 'Sorbonne Université', error: _erreurs['etab']),
        JTextField(label: 'Ville', controller: _ville, hint: 'Paris'),
      ]),
      _espace,
      _Grille(children: [
        JMonthField(label: 'Début', value: _debut, onChanged: (d) => setState(() => _debut = d), helper: _erreurs['debut']),
        JMonthField(label: _enCours ? 'Fin prévue' : 'Fin', value: _fin, min: _debut, optional: true, onChanged: (d) => setState(() => _fin = d)),
      ]),
      const SizedBox(height: 10),
      JCheckbox(value: _enCours, onChanged: (v) => setState(() => _enCours = v), label: 'Formation en cours'),
      if (_enCours) ...[
        const SizedBox(height: 10),
        JTextField(label: 'Année en cours', controller: _annee, optional: true, hint: 'M1'),
      ],
      _espace,
      JTextField(label: 'Mention', controller: _mention, optional: true, hint: 'Bien'),
      _espace,
      JTagsInput(
        label: 'Modules clés',
        valeurs: _modules,
        onChanged: (v) => setState(() => _modules = v),
        hint: 'Éléments finis, transferts thermiques…',
        helper: '3 à 5 modules : ils servent de mots-clés pour les logiciels de tri.',
      ),
    ]);
  }
}

class ExperienceForm extends ConsumerStatefulWidget {
  const ExperienceForm({super.key, this.initial});
  final Experience? initial;

  @override
  ConsumerState<ExperienceForm> createState() => _ExperienceFormState();
}

class _ExperienceFormState extends ConsumerState<ExperienceForm> implements EditeurState<ExperienceForm, Experience> {
  late final e = widget.initial;
  late final _poste = TextEditingController(text: e?.poste ?? '');
  late final _entreprise = TextEditingController(text: e?.entreprise ?? '');
  late final _ville = TextEditingController(text: e?.ville ?? '');
  late final _equipe = TextEditingController(text: e?.equipe ?? '');
  final _vrac = TextEditingController();
  late TypeExperience _type = e?.type ?? TypeExperience.stage;
  late DateTime? _debut = e?.dateDebut;
  late DateTime? _fin = e?.dateFin;
  late bool _enCours = e?.enCours ?? false;
  late List<String> _missions = [...?e?.missions];
  late List<String> _realisations = [...?e?.realisations];
  late List<String> _outils = [...?e?.outils];
  bool _decoupage = false;
  bool _vracOuvert = false;
  final _erreurs = <String, String?>{};

  @override
  Experience? valider() {
    _erreurs
      ..clear()
      ..['poste'] = _requis(_poste.text, 'Le poste')
      ..['entreprise'] = _requis(_entreprise.text, 'L\'entreprise')
      ..['debut'] = _debut == null ? 'Indique la date de début.' : null;
    setState(() {});
    if (_erreurs.values.any((x) => x != null)) return null;
    return Experience(
      id: e?.id ?? '',
      poste: _poste.text.trim(),
      entreprise: _entreprise.text.trim(),
      ville: _ville.text.trim(),
      type: _type,
      dateDebut: _debut,
      dateFin: _enCours ? null : _fin,
      enCours: _enCours,
      equipe: _equipe.text.trim(),
      missions: _missions,
      realisations: _realisations,
      outils: _outils,
    );
  }

  Future<void> _decouper() async {
    if (_vrac.text.trim().length < 20) {
      toastErreur('Écris au moins une ou deux phrases sur cette expérience.');
      return;
    }
    setState(() => _decoupage = true);
    try {
      final r = await ref.read(functionsProvider).decouperExperience(_vrac.text, poste: _poste.text);
      setState(() {
        _missions = [..._missions, ...r.missions];
        _realisations = [..._realisations, ...r.realisations];
        _outils = {..._outils, ...r.outils}.toList();
        _vrac.clear();
        _vracOuvert = false;
      });
      toastSucces('Texte découpé : relis et ajuste chaque ligne.');
    } catch (err) {
      toastErreur(messageErreur(err));
    } finally {
      if (mounted) setState(() => _decoupage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Grille(children: [
        JTextField(label: 'Poste', controller: _poste, hint: 'Stagiaire ingénieur calcul', error: _erreurs['poste']),
        JSelect<TypeExperience>(
          label: 'Type',
          value: _type,
          options: TypeExperience.values.map((t) => JOption(t, t.label)).toList(),
          onChanged: (v) => setState(() => _type = v),
        ),
      ]),
      _espace,
      _Grille(children: [
        JTextField(label: 'Entreprise', controller: _entreprise, error: _erreurs['entreprise']),
        JTextField(label: 'Ville', controller: _ville),
      ]),
      _espace,
      _Grille(children: [
        JMonthField(label: 'Début', value: _debut, onChanged: (d) => setState(() => _debut = d), helper: _erreurs['debut']),
        JMonthField(label: 'Fin', value: _enCours ? null : _fin, min: _debut, enabled: !_enCours, optional: true, onChanged: (d) => setState(() => _fin = d)),
      ]),
      const SizedBox(height: 10),
      JCheckbox(value: _enCours, onChanged: (v) => setState(() => _enCours = v), label: 'Poste actuel'),
      _espace,
      JTextField(label: 'Service ou équipe', controller: _equipe, optional: true, hint: 'Bureau d\'études thermique, 8 personnes'),
      const SizedBox(height: 20),
      JPanel(
        color: JColors.papier,
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(JIcons.note, size: 16, color: JColors.graphite),
            const SizedBox(width: 8),
            Expanded(child: Text('Plus simple : décris cette expérience en vrac, Jalon la découpe pour toi.', style: JText.small.copyWith(color: JColors.encre, fontSize: 13.5))),
            if (!_vracOuvert) JButton.ghost(label: 'Écrire en vrac', size: JButtonSize.small, onPressed: () => setState(() => _vracOuvert = true)),
          ]),
          if (_vracOuvert) ...[
            const SizedBox(height: 10),
            JTextArea(controller: _vrac, hint: 'Ce que tu faisais, avec quels outils, ce que ça a donné…', minLines: 4),
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerRight, child: JButton(label: 'Découper en missions', size: JButtonSize.small, loading: _decoupage, onPressed: _decouper)),
          ],
        ]),
      ),
      const SizedBox(height: 20),
      JListEditor(
        label: 'Missions',
        items: _missions,
        onChanged: (v) => _missions = v,
        placeholder: 'Une mission par ligne',
        exemple: 'Modélisé sous Ansys Mechanical un support moteur soumis à des chargements thermiques.',
        helper: 'Commence par un verbe d\'action au passé composé.',
      ),
      const SizedBox(height: 20),
      JListEditor(
        label: 'Réalisations et résultats',
        items: _realisations,
        onChanged: (v) => _realisations = v,
        placeholder: 'Un résultat par ligne',
        exemple: 'Automatisé le post-traitement en Python : de 3 h à 20 min par note de calcul.',
        helper: 'Un chiffre rend une réalisation crédible : temps gagné, coût réduit, écart mesuré.',
      ),
      const SizedBox(height: 20),
      JTagsInput(label: 'Outils et logiciels', valeurs: _outils, onChanged: (v) => setState(() => _outils = v), hint: 'Ansys, Python, CATIA…'),
    ]);
  }
}

class ProjetForm extends StatefulWidget {
  const ProjetForm({super.key, this.initial});
  final Projet? initial;

  @override
  State<ProjetForm> createState() => _ProjetFormState();
}

class _ProjetFormState extends EditeurState<ProjetForm, Projet> {
  late final p = widget.initial;
  late final _titre = TextEditingController(text: p?.titre ?? '');
  late final _role = TextEditingController(text: p?.role ?? '');
  late final _taille = TextEditingController(text: p?.tailleEquipe?.toString() ?? '');
  late final _description = TextEditingController(text: p?.description ?? '');
  late final _lien = TextEditingController(text: p?.lien ?? '');
  late CadreProjet _cadre = p?.cadre ?? CadreProjet.academique;
  late DateTime? _debut = p?.dateDebut;
  late DateTime? _fin = p?.dateFin;
  late List<String> _resultats = [...?p?.resultats];
  late List<String> _outils = [...?p?.outils];
  String? _erreurTitre;

  @override
  Projet? valider() {
    setState(() => _erreurTitre = _requis(_titre.text, 'Le titre'));
    if (_erreurTitre != null) return null;
    return Projet(
      id: p?.id ?? '',
      titre: _titre.text.trim(),
      cadre: _cadre,
      role: _role.text.trim(),
      tailleEquipe: int.tryParse(_taille.text.trim()),
      dateDebut: _debut,
      dateFin: _fin,
      description: _description.text.trim(),
      resultats: _resultats,
      outils: _outils,
      lien: _lien.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(label: 'Titre du projet', controller: _titre, error: _erreurTitre, hint: 'Dimensionnement d\'une poutre de pont roulant'),
      _espace,
      _Grille(children: [
        JSelect<CadreProjet>(label: 'Cadre', value: _cadre, options: CadreProjet.values.map((c) => JOption(c, c.label)).toList(), onChanged: (v) => setState(() => _cadre = v)),
        JTextField(label: 'Taille de l\'équipe', controller: _taille, optional: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
      ]),
      _espace,
      JTextField(label: 'Ton rôle', controller: _role, optional: true, hint: 'Responsable du calcul de structure'),
      _espace,
      _Grille(children: [
        JMonthField(label: 'Début', value: _debut, optional: true, onChanged: (d) => setState(() => _debut = d)),
        JMonthField(label: 'Fin', value: _fin, min: _debut, optional: true, onChanged: (d) => setState(() => _fin = d)),
      ]),
      _espace,
      JTextArea(label: 'Description', controller: _description, hint: 'Objectif du projet et ce que tu as fait', minLines: 3),
      _espace,
      JListEditor(label: 'Résultats', items: _resultats, onChanged: (v) => _resultats = v, placeholder: 'Un résultat par ligne', exemple: 'Écart inférieur à 4 % entre le calcul analytique et la simulation.'),
      _espace,
      JTagsInput(label: 'Outils', valeurs: _outils, onChanged: (v) => setState(() => _outils = v), optional: true),
      _espace,
      JTextField(label: 'Lien', controller: _lien, optional: true, hint: 'github.com/…', keyboardType: TextInputType.url),
    ]);
  }
}

class EngagementForm extends StatefulWidget {
  const EngagementForm({super.key, this.initial});
  final Engagement? initial;

  @override
  State<EngagementForm> createState() => _EngagementFormState();
}

class _EngagementFormState extends EditeurState<EngagementForm, Engagement> {
  late final g = widget.initial;
  late final _structure = TextEditingController(text: g?.structure ?? '');
  late final _role = TextEditingController(text: g?.role ?? '');
  late final _description = TextEditingController(text: g?.description ?? '');
  late DateTime? _debut = g?.dateDebut;
  late DateTime? _fin = g?.dateFin;
  late bool _enCours = g?.enCours ?? false;
  String? _erreur;

  @override
  Engagement? valider() {
    setState(() => _erreur = _requis(_structure.text, 'L\'association'));
    if (_erreur != null) return null;
    return Engagement(
      id: g?.id ?? '',
      structure: _structure.text.trim(),
      role: _role.text.trim(),
      dateDebut: _debut,
      dateFin: _enCours ? null : _fin,
      enCours: _enCours,
      description: _description.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(label: 'Association ou équipe', controller: _structure, error: _erreur, hint: 'Équipe Formula Student, BDE, Junior-Entreprise…'),
      _espace,
      JTextField(label: 'Rôle', controller: _role, hint: 'Membre du pôle châssis'),
      _espace,
      _Grille(children: [
        JMonthField(label: 'Début', value: _debut, optional: true, onChanged: (d) => setState(() => _debut = d)),
        JMonthField(label: 'Fin', value: _enCours ? null : _fin, min: _debut, optional: true, enabled: !_enCours, onChanged: (d) => setState(() => _fin = d)),
      ]),
      const SizedBox(height: 10),
      JCheckbox(value: _enCours, onChanged: (v) => setState(() => _enCours = v), label: 'Engagement en cours'),
      _espace,
      JTextArea(label: 'Ce que tu y fais', controller: _description, optional: true, minLines: 2),
    ]);
  }
}

class CompetenceForm extends StatefulWidget {
  const CompetenceForm({super.key, this.initial, this.categorie = CategorieCompetence.logiciel});
  final Competence? initial;
  final CategorieCompetence categorie;

  @override
  State<CompetenceForm> createState() => _CompetenceFormState();
}

const domainesSuggeres = ['Simulation', 'CAO', 'Programmation', 'Calcul', 'Bureautique', 'Électronique', 'Automatisme', 'Gestion de projet'];

class _CompetenceFormState extends EditeurState<CompetenceForm, Competence> {
  late final c = widget.initial;
  late final _nom = TextEditingController(text: c?.nom ?? '');
  late final _domaine = TextEditingController(text: c?.domaine ?? '');
  late CategorieCompetence _categorie = c?.categorie ?? widget.categorie;
  late NiveauCompetence? _niveau = c?.niveau ?? (widget.categorie == CategorieCompetence.logiciel ? NiveauCompetence.intermediaire : null);
  String? _erreur;

  @override
  Competence? valider() {
    setState(() => _erreur = _requis(_nom.text, 'Le nom'));
    if (_erreur != null) return null;
    return Competence(
      id: c?.id ?? newId(),
      nom: _nom.text.trim(),
      categorie: _categorie,
      domaine: _categorie == CategorieCompetence.logiciel ? _domaine.text.trim() : '',
      niveau: _categorie == CategorieCompetence.logiciel ? _niveau : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final logiciel = _categorie == CategorieCompetence.logiciel;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: JSegmented<CategorieCompetence>(
          items: const [(CategorieCompetence.logiciel, 'Logiciel ou langage'), (CategorieCompetence.savoirFaire, 'Savoir-faire')],
          value: _categorie,
          onChanged: (v) => setState(() => _categorie = v),
        ),
      ),
      _espace,
      JTextField(
        label: logiciel ? 'Nom exact' : 'Savoir-faire',
        controller: _nom,
        error: _erreur,
        autofocus: true,
        hint: logiciel ? 'Ansys Mechanical' : 'Dimensionnement en fatigue',
        helper: logiciel ? 'Écris-le comme dans les offres : les logiciels de tri cherchent le nom exact.' : null,
      ),
      if (logiciel) ...[
        _espace,
        JTagsInput(
          label: 'Domaine',
          valeurs: _domaine.text.isEmpty ? const [] : [_domaine.text],
          onChanged: (v) => setState(() => _domaine.text = v.isEmpty ? '' : v.last),
          hint: 'Simulation, CAO…',
          suggestions: domainesSuggeres,
        ),
        _espace,
        JSelect<NiveauCompetence>(
          label: 'Niveau',
          value: _niveau,
          options: const [
            JOption(NiveauCompetence.notions, 'Notions', detail: 'Utilisé en cours ou en tutoriel'),
            JOption(NiveauCompetence.intermediaire, 'Intermédiaire', detail: 'Utilisé sur un projet réel'),
            JOption(NiveauCompetence.avance, 'Avancé', detail: 'Utilisé en autonomie en entreprise'),
            JOption(NiveauCompetence.expert, 'Expert', detail: 'Tu pourrais le former à quelqu\'un'),
          ],
          onChanged: (v) => setState(() => _niveau = v),
        ),
      ],
    ]);
  }
}

class LangueForm extends StatefulWidget {
  const LangueForm({super.key, this.initial});
  final Langue? initial;

  @override
  State<LangueForm> createState() => _LangueFormState();
}

class _LangueFormState extends EditeurState<LangueForm, Langue> {
  late final l = widget.initial;
  late final _nom = TextEditingController(text: l?.nom ?? '');
  late final _test = TextEditingController(text: l?.test ?? '');
  late final _annee = TextEditingController(text: l?.annee?.toString() ?? '');
  late NiveauLangue _niveau = l?.niveau ?? NiveauLangue.b2;
  String? _erreur;

  @override
  Langue? valider() {
    setState(() => _erreur = _requis(_nom.text, 'La langue'));
    if (_erreur != null) return null;
    return Langue(id: l?.id ?? newId(), nom: _nom.text.trim(), niveau: _niveau, test: _test.text.trim(), annee: int.tryParse(_annee.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Grille(children: [
        JTextField(label: 'Langue', controller: _nom, error: _erreur, autofocus: true, hint: 'Anglais'),
        JSelect<NiveauLangue>(
          label: 'Niveau',
          value: _niveau,
          options: NiveauLangue.values.map((n) => JOption(n, '${n.court} · ${n.label}')).toList(),
          onChanged: (v) => setState(() => _niveau = v),
        ),
      ]),
      _espace,
      _Grille(children: [
        JTextField(label: 'Test', controller: _test, optional: true, hint: 'TOEIC 945/990'),
        JTextField(label: 'Année du test', controller: _annee, optional: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
      ]),
    ]);
  }
}

class CertificationForm extends StatefulWidget {
  const CertificationForm({super.key, this.initial});
  final Certification? initial;

  @override
  State<CertificationForm> createState() => _CertificationFormState();
}

class _CertificationFormState extends EditeurState<CertificationForm, Certification> {
  late final c = widget.initial;
  late final _nom = TextEditingController(text: c?.nom ?? '');
  late final _org = TextEditingController(text: c?.organisme ?? '');
  late final _annee = TextEditingController(text: c?.annee?.toString() ?? '');
  late DateTime? _expiration = c?.expiration;
  String? _erreur;

  @override
  Certification? valider() {
    setState(() => _erreur = _requis(_nom.text, 'Le nom'));
    if (_erreur != null) return null;
    return Certification(id: c?.id ?? newId(), nom: _nom.text.trim(), organisme: _org.text.trim(), annee: int.tryParse(_annee.text.trim()), expiration: _expiration);
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(label: 'Certification ou habilitation', controller: _nom, error: _erreur, autofocus: true, hint: 'Habilitation électrique B0H0V'),
      _espace,
      JTextField(label: 'Organisme', controller: _org, optional: true),
      _espace,
      _Grille(children: [
        JTextField(label: 'Année d\'obtention', controller: _annee, optional: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        JMonthField(label: 'Expiration', value: _expiration, optional: true, onChanged: (d) => setState(() => _expiration = d)),
      ]),
    ]);
  }
}

class DistinctionForm extends StatefulWidget {
  const DistinctionForm({super.key, this.initial});
  final Distinction? initial;

  @override
  State<DistinctionForm> createState() => _DistinctionFormState();
}

class _DistinctionFormState extends EditeurState<DistinctionForm, Distinction> {
  late final x = widget.initial;
  late final _titre = TextEditingController(text: x?.titre ?? '');
  late final _contexte = TextEditingController(text: x?.contexte ?? '');
  late TypeDistinction _type = x?.type ?? TypeDistinction.poster;
  late DateTime? _date = x?.date;
  String? _erreur;

  @override
  Distinction? valider() {
    setState(() => _erreur = _requis(_titre.text, 'Le titre'));
    if (_erreur != null) return null;
    return Distinction(id: x?.id ?? newId(), type: _type, titre: _titre.text.trim(), contexte: _contexte.text.trim(), date: _date);
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Grille(children: [
        JSelect<TypeDistinction>(label: 'Type', value: _type, options: TypeDistinction.values.map((t) => JOption(t, t.label)).toList(), onChanged: (v) => setState(() => _type = v)),
        JMonthField(label: 'Date', value: _date, optional: true, onChanged: (d) => setState(() => _date = d)),
      ]),
      _espace,
      JTextField(label: 'Titre', controller: _titre, error: _erreur, hint: 'Simulation thermique d\'un échangeur à tubes'),
      _espace,
      JTextField(label: 'Contexte', controller: _contexte, optional: true, hint: 'Journée scientifique du master, Sorbonne Université'),
    ]);
  }
}

class InteretForm extends StatefulWidget {
  const InteretForm({super.key, this.initial});
  final Interet? initial;

  @override
  State<InteretForm> createState() => _InteretFormState();
}

class _InteretFormState extends EditeurState<InteretForm, Interet> {
  late final i = widget.initial;
  late final _nom = TextEditingController(text: i?.nom ?? '');
  late final _detail = TextEditingController(text: i?.detail ?? '');
  String? _erreur;

  @override
  Interet? valider() {
    setState(() => _erreur = _requis(_nom.text, 'Le centre d\'intérêt'));
    if (_erreur != null) return null;
    return Interet(id: i?.id ?? newId(), nom: _nom.text.trim(), detail: _detail.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      JTextField(label: 'Centre d\'intérêt', controller: _nom, error: _erreur, autofocus: true, hint: 'Course à pied'),
      _espace,
      JTextField(label: 'Détail concret', controller: _detail, optional: true, hint: 'semi-marathon en 1 h 50', helper: 'Un détail précis donne une accroche en entretien.'),
    ]);
  }
}
