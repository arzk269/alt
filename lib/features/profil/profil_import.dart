import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/functions.dart';
import '../../data/json.dart';
import '../../data/models/parcours.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/modal.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';

DateTime? _mois(Object? v) {
  if (v is! String) return null;
  final m = RegExp(r'^(\d{4})-(\d{1,2})').firstMatch(v.trim());
  if (m == null) return null;
  return DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!).clamp(1, 12));
}

class ProfilImporte {
  ProfilImporte(this.brut);
  final Json brut;

  Json get identite => mapOf(brut, 'identite');
  List<Json> get formations => mapList(brut, 'formations');
  List<Json> get experiences => mapList(brut, 'experiences');
  List<Json> get projets => mapList(brut, 'projets');
  List<Json> get competences => mapList(brut, 'competences');
  List<Json> get langues => mapList(brut, 'langues');
  List<String> get certifications => strList(brut, 'certifications');
  List<Json> get engagements => mapList(brut, 'engagements');
  List<String> get interets => strList(brut, 'interets');

  List<(String, int)> get resume => [
        ('Formations', formations.length),
        ('Expériences', experiences.length),
        ('Projets', projets.length),
        ('Compétences', competences.length),
        ('Langues', langues.length),
        ('Certifications', certifications.length),
        ('Engagements', engagements.length),
        ('Centres d\'intérêt', interets.length),
      ];
}

Future<void> importerCv(BuildContext context, WidgetRef ref) async {
  final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true);
  final fichier = res?.files.firstOrNull;
  if (fichier == null || fichier.bytes == null) return;
  if (fichier.bytes!.length > 5 * 1024 * 1024) {
    toastErreur('Le fichier dépasse 5 Mo.');
    return;
  }
  if (!context.mounted) return;

  final resultat = await showJModal<ProfilImporte>(
    context: context,
    titre: 'Import de ton CV',
    largeur: 480,
    builder: (ctx) => _ImportEnCours(octets: fichier.bytes!, onTermine: (p) => Navigator.of(ctx).pop(p)),
  );
  if (resultat == null || !context.mounted) return;

  var remplacer = false;
  final ok = await showJModal<bool>(
    context: context,
    titre: 'Vérifie avant d\'ajouter',
    sousTitre: 'Jalon a lu ton CV. Rien n\'est enregistré tant que tu ne valides pas.',
    largeur: 520,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (libelle, n) in resultat.resume)
          if (n > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [Expanded(child: Text(libelle, style: JText.body)), Text('$n', style: JText.monoValue)]),
            ),
        const SizedBox(height: 12),
        JCheckbox(
          value: remplacer,
          onChanged: (v) => setState(() => remplacer = v),
          label: 'Remplacer mon profil actuel',
          detail: 'Sinon, les éléments importés s\'ajoutent à ce que tu as déjà saisi.',
        ),
        const SizedBox(height: 8),
        Text('Relis ensuite chaque section : l\'import peut mal lire une date ou un intitulé.', style: JText.small),
      ]),
    ),
    actions: (ctx) => [
      JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop(false)),
      JButton(label: 'Ajouter au profil', onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  if (ok != true) return;
  await appliquerImport(ref, resultat, remplacer: remplacer);
  toastSucces('Profil complété depuis ton CV.');
}

class _ImportEnCours extends ConsumerStatefulWidget {
  const _ImportEnCours({required this.octets, required this.onTermine});
  final List<int> octets;
  final ValueChanged<ProfilImporte> onTermine;

  @override
  ConsumerState<_ImportEnCours> createState() => _ImportEnCoursState();
}

class _ImportEnCoursState extends ConsumerState<_ImportEnCours> {
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _lancer();
  }

  Future<void> _lancer() async {
    try {
      final r = await ref.read(functionsProvider).importerCv(base64Encode(widget.octets));
      widget.onTermine(ProfilImporte(r));
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreur(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_erreur != null) return Text(_erreur!, style: JText.body.copyWith(color: JColors.brique));
    return Row(children: [
      const JSpinner(),
      const SizedBox(width: 14),
      Expanded(child: Text('Lecture de ton CV : formations, expériences, compétences… Compte 20 à 40 secondes.', style: JText.body)),
    ]);
  }
}

Future<void> appliquerImport(WidgetRef ref, ProfilImporte p, {required bool remplacer}) async {
  final repo = ref.read(repositoryProvider)!;
  final profil = ref.read(profilProvider).valueOrNull;

  if (remplacer) {
    for (final col in ['formations', 'experiences', 'projets', 'engagements']) {
      final docs = await repo.col(col).get();
      for (final d in docs.docs) {
        await d.reference.delete();
      }
    }
  }

  final id = p.identite;
  final champs = <String, Object?>{};
  for (final k in ['prenom', 'nom', 'telephone', 'ville', 'linkedin', 'siteWeb', 'titre', 'accroche']) {
    final v = str(id, k);
    final actuel = switch (k) {
      'prenom' => profil?.prenom,
      'nom' => profil?.nom,
      'telephone' => profil?.telephone,
      'ville' => profil?.ville,
      'linkedin' => profil?.linkedin,
      'siteWeb' => profil?.siteWeb,
      'titre' => profil?.titre,
      _ => profil?.accroche,
    };
    if (v.isNotEmpty && (remplacer || (actuel ?? '').isEmpty)) champs[k] = v;
  }

  final competences = [
    if (!remplacer) ...?profil?.competences,
    ...p.competences.map((c) => Competence(
          id: newId(),
          nom: str(c, 'nom'),
          categorie: str(c, 'categorie') == 'savoirFaire' ? CategorieCompetence.savoirFaire : CategorieCompetence.logiciel,
          domaine: str(c, 'domaine'),
          niveau: enumOfNullable(NiveauCompetence.values, c['niveau']),
        )),
  ].where((c) => c.nom.isNotEmpty).toList();
  final dejaVues = <String>{};
  competences.retainWhere((c) => dejaVues.add(c.nom.toLowerCase()));

  final langues = [
    if (!remplacer) ...?profil?.langues,
    ...p.langues.map((l) => Langue(id: newId(), nom: str(l, 'nom'), niveau: enumOf(NiveauLangue.values, l['niveau'], NiveauLangue.b2), test: str(l, 'test'))),
  ];
  final certifications = [
    if (!remplacer) ...?profil?.certifications,
    ...p.certifications.map((c) => Certification(id: newId(), nom: c)),
  ];
  final interets = [
    if (!remplacer) ...?profil?.interets,
    ...p.interets.map((i) => Interet(id: newId(), nom: i)),
  ];

  await repo.majProfil({
    ...champs,
    'competences': competences.map((c) => c.toJson()).toList(),
    'langues': langues.map((l) => l.toJson()).toList(),
    'certifications': certifications.map((c) => c.toJson()).toList(),
    'interets': interets.map((i) => i.toJson()).toList(),
  });

  for (final f in p.formations) {
    await repo.sauverDoc('formations', '', Formation(
      id: '',
      diplome: str(f, 'diplome'),
      specialite: str(f, 'specialite'),
      etablissement: str(f, 'etablissement'),
      ville: str(f, 'ville'),
      dateDebut: _mois(f['dateDebut']),
      dateFin: _mois(f['dateFin']),
      enCours: boolOf(f, 'enCours'),
      mention: str(f, 'mention'),
      modules: strList(f, 'modules'),
    ).toJson());
  }
  for (final e in p.experiences) {
    await repo.sauverDoc('experiences', '', Experience(
      id: '',
      poste: str(e, 'poste'),
      entreprise: str(e, 'entreprise'),
      ville: str(e, 'ville'),
      type: enumOf(TypeExperience.values, e['type'], TypeExperience.stage),
      dateDebut: _mois(e['dateDebut']),
      dateFin: _mois(e['dateFin']),
      enCours: boolOf(e, 'enCours'),
      missions: strList(e, 'missions'),
      realisations: strList(e, 'realisations'),
      outils: strList(e, 'outils'),
    ).toJson());
  }
  for (final pr in p.projets) {
    await repo.sauverDoc('projets', '', Projet(
      id: '',
      titre: str(pr, 'titre'),
      cadre: enumOf(CadreProjet.values, pr['cadre'], CadreProjet.academique),
      dateDebut: _mois(pr['dateDebut']),
      dateFin: _mois(pr['dateFin']),
      description: str(pr, 'description'),
      resultats: strList(pr, 'resultats'),
      outils: strList(pr, 'outils'),
    ).toJson());
  }
  for (final g in p.engagements) {
    await repo.sauverDoc('engagements', '', Engagement(
      id: '',
      structure: str(g, 'structure'),
      role: str(g, 'role'),
      dateDebut: _mois(g['dateDebut']),
      dateFin: _mois(g['dateFin']),
      enCours: boolOf(g, 'enCours'),
      description: str(g, 'description'),
    ).toJson());
  }
}

T? enumOfNullable<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return null;
}
