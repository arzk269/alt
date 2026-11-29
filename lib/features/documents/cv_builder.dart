import '../../core/format.dart';
import '../../data/models/cv.dart';
import '../../data/models/parcours.dart';
import '../../data/models/profil.dart';

class DonneesProfil {
  const DonneesProfil({required this.profil, this.formations = const [], this.experiences = const [], this.projets = const [], this.engagements = const []});
  final Profil profil;
  final List<Formation> formations;
  final List<Experience> experiences;
  final List<Projet> projets;
  final List<Engagement> engagements;
}

String disponibiliteDe(Recherche? r) {
  if (r == null) return '';
  final debut = r.dateDebut != null ? ' à partir de ${moisAnnee(r.dateDebut!, capitale: false)}' : '';
  final duree = r.dureeMois != null ? ' de ${r.dureeMois} mois' : '';
  if (r.type == TypeContrat.alternance) {
    final rythme = r.rythme.trim().isNotEmpty ? ', rythme ${r.rythme.trim()}' : '';
    return 'Alternance$duree$debut$rythme';
  }
  final nature = r.natureStage?.label ?? 'Stage';
  final obligatoire = r.obligatoire ? ', stage obligatoire' : '';
  return '$nature$duree$debut$obligatoire';
}

String _lieu(String ville) {
  final v = ville.trim();
  if (v.isEmpty) return '';
  return v.contains(',') ? v : '$v, France';
}

String _joindre(List<String> parts, [String sep = ', ']) => parts.where((p) => p.trim().isNotEmpty).join(sep);

String _lienCourt(String url) => url.trim().replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'^www\.'), '').replaceFirst(RegExp(r'/$'), '');

List<String> _pucesParDefaut(List<String> a, List<String> b, [int max = 3]) => [...a, ...b].where((s) => s.trim().isNotEmpty).take(max).toList();

String _dateSortable(DateTime? d) => d == null ? '0000' : d.toIso8601String();

CvData construireCv(DonneesProfil d, {CvContenu contenu = const CvContenu(), String? templateId}) {
  final p = d.profil;
  final masquees = contenu.sectionsMasquees.toSet();
  final sections = <TypeSection, CvSection>{};

  void ajouter(CvSection s) {
    if (!masquees.contains(s.type) && !s.vide) sections[s.type] = s;
  }

  final accroche = contenu.accroche.trim().isNotEmpty ? contenu.accroche.trim() : p.accroche.trim();
  ajouter(CvSection(type: TypeSection.profil, texte: accroche));

  final formations = [...d.formations]..sort((a, b) => _dateSortable(b.dateDebut).compareTo(_dateSortable(a.dateDebut)));
  ajouter(CvSection(
    type: TypeSection.formation,
    entrees: formations
        .map((f) => CvEntree(
              titre: f.intitule,
              organisme: _joindre([f.etablissement, _lieu(f.ville)]),
              dates: periode(f.dateDebut, f.dateFin),
              details: _joindre([
                if (f.enCours) f.anneeActuelle.isNotEmpty ? 'En cours (${f.anneeActuelle})' : 'En cours',
                if (f.mention.isNotEmpty) 'Mention ${f.mention}',
                if (f.modules.isNotEmpty) 'Modules : ${f.modules.join(', ')}',
              ], '. '),
            ))
        .toList(),
  ));

  final parId = <String, Object>{
    for (final e in d.experiences) e.id: e,
    for (final pr in d.projets) pr.id: pr,
    for (final en in d.engagements) en.id: en,
  };

  CvEntree entreeExperience(Experience e, List<String> puces) {
    final duree = dureeEnMois(e.dateDebut, e.enCours ? null : e.dateFin);
    final type = e.type == TypeExperience.autre ? '' : e.type.label.toLowerCase();
    final typeDuree = type.isEmpty ? '' : (duree != null && (e.type == TypeExperience.stage || e.type == TypeExperience.alternance) ? '$type de $duree mois' : type);
    return CvEntree(
      titre: e.poste,
      organisme: _joindre([e.entreprise, _lieu(e.ville)]),
      dates: _joindre([periode(e.dateDebut, e.dateFin, enCours: e.enCours), typeDuree]),
      puces: puces,
    );
  }

  CvEntree entreeProjet(Projet pr, List<String> puces) => CvEntree(
        titre: pr.titre,
        organisme: pr.cadreLibelle,
        dates: periode(pr.dateDebut, pr.dateFin),
        puces: puces,
      );

  CvEntree entreeEngagement(Engagement en, List<String> puces) => CvEntree(
        titre: en.role.isNotEmpty ? en.role : en.structure,
        organisme: en.role.isNotEmpty ? en.structure : '',
        dates: periode(en.dateDebut, en.dateFin, enCours: en.enCours),
        details: puces.isEmpty ? en.description : '',
        puces: puces,
      );

  final exp = <CvEntree>[];
  final proj = <CvEntree>[];
  final eng = <CvEntree>[];

  if (!contenu.estGenerique) {
    for (final el in contenu.elements.where((e) => e.visible)) {
      final src = parId[el.refId];
      if (src is Experience) exp.add(entreeExperience(src, el.puces.isNotEmpty ? el.puces : _pucesParDefaut(src.realisations, src.missions)));
      if (src is Projet) proj.add(entreeProjet(src, el.puces.isNotEmpty ? el.puces : _pucesParDefaut(src.resultats, [src.description], 2)));
      if (src is Engagement) eng.add(entreeEngagement(src, el.puces));
    }
  } else {
    final experiences = [...d.experiences]..sort((a, b) => _dateSortable(b.dateDebut).compareTo(_dateSortable(a.dateDebut)));
    exp.addAll(experiences.map((e) => entreeExperience(e, _pucesParDefaut(e.realisations, e.missions))));
    final projets = [...d.projets]..sort((a, b) => _dateSortable(b.dateDebut).compareTo(_dateSortable(a.dateDebut)));
    proj.addAll(projets.take(3).map((pr) => entreeProjet(pr, _pucesParDefaut(pr.resultats, [pr.description], 2))));
    eng.addAll(d.engagements.map((en) => entreeEngagement(en, const [])));
  }
  ajouter(CvSection(type: TypeSection.experience, entrees: exp));
  ajouter(CvSection(type: TypeSection.projets, entrees: proj));

  var competences = p.competences;
  if (contenu.competencesIds.isNotEmpty) {
    final byId = {for (final c in p.competences) c.id: c};
    competences = contenu.competencesIds.map((id) => byId[id]).whereType<Competence>().toList();
  }
  final groupes = <String, List<String>>{};
  for (final c in competences) {
    final cle = c.categorie == CategorieCompetence.savoirFaire ? 'Méthodes' : (c.domaine.trim().isNotEmpty ? majuscule(c.domaine.trim()) : 'Logiciels');
    groupes.putIfAbsent(cle, () => []).add(c.niveau != null && c.categorie == CategorieCompetence.logiciel ? '${c.nom} (${c.niveau!.label})' : c.nom);
  }
  final methodes = groupes.remove('Méthodes');
  ajouter(CvSection(
    type: TypeSection.competences,
    lignes: [
      ...groupes.entries.map((e) => CvLigne(e.key, e.value.join(', '))),
      if (methodes != null) CvLigne('Méthodes', methodes.join(', ')),
    ],
  ));

  ajouter(CvSection(type: TypeSection.langues, lignes: p.langues.map((l) => CvLigne(l.nom, l.libelleCv)).toList()));

  final permis = p.permis.isEmpty ? '' : 'Permis ${p.permis.join(', ')}${p.vehicule ? ', véhiculé' : ''}';
  ajouter(CvSection(
    type: TypeSection.certifications,
    lignes: [
      ...p.certifications.map((c) => CvLigne('', c.libelleCv)),
      if (permis.isNotEmpty) CvLigne('', permis),
    ],
  ));

  ajouter(CvSection(type: TypeSection.engagements, entrees: eng));

  ajouter(CvSection(
    type: TypeSection.distinctions,
    entrees: p.distinctions
        .map((x) => CvEntree(titre: '${x.type.label} : ${x.titre}', organisme: x.contexte, dates: x.date != null ? moisAnnee(x.date!) : ''))
        .toList(),
  ));

  ajouter(CvSection(type: TypeSection.interets, texte: p.interets.map((i) => i.libelleCv).join(' · ')));

  final recherche = p.recherchesActives.isNotEmpty ? p.recherchesActives.first : null;
  return CvData(
    templateId: templateId ?? contenu.templateId,
    nom: p.nomComplet,
    titre: contenu.titre.trim().isNotEmpty ? contenu.titre.trim() : p.titre.trim(),
    disponibilite: contenu.disponibilite.trim().isNotEmpty ? contenu.disponibilite.trim() : disponibiliteDe(recherche),
    contact: [
      _lieu(p.ville),
      p.telephone,
      p.emailCv.isNotEmpty ? p.emailCv : p.emailCompte,
      _lienCourt(p.linkedin),
      _lienCourt(p.siteWeb),
    ].where((s) => s.trim().isNotEmpty).toList(),
    sections: sections,
    auteur: p.nomComplet,
  );
}
