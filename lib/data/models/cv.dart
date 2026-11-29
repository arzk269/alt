import '../json.dart';

enum TypeSection { profil, formation, experience, projets, competences, langues, certifications, engagements, distinctions, interets }

extension TypeSectionTitre on TypeSection {
  String get titre => switch (this) {
        TypeSection.profil => 'Profil',
        TypeSection.formation => 'Formation',
        TypeSection.experience => 'Expérience professionnelle',
        TypeSection.projets => 'Projets',
        TypeSection.competences => 'Compétences techniques',
        TypeSection.langues => 'Langues',
        TypeSection.certifications => 'Certifications et permis',
        TypeSection.engagements => 'Engagements associatifs',
        TypeSection.distinctions => 'Distinctions et communications',
        TypeSection.interets => 'Centres d\'intérêt',
      };
}

class CvEntree {
  const CvEntree({required this.titre, this.organisme = '', this.dates = '', this.details = '', this.puces = const []});
  final String titre;
  final String organisme;
  final String dates;
  final String details;
  final List<String> puces;

  Json toJson() => {'titre': titre, 'organisme': organisme, 'dates': dates, 'details': details, 'puces': puces};
  factory CvEntree.fromJson(Json m) => CvEntree(
        titre: str(m, 'titre'),
        organisme: str(m, 'organisme'),
        dates: str(m, 'dates'),
        details: str(m, 'details'),
        puces: strList(m, 'puces'),
      );
}

class CvLigne {
  const CvLigne(this.libelle, this.valeur);
  final String libelle;
  final String valeur;
  Json toJson() => {'libelle': libelle, 'valeur': valeur};
  factory CvLigne.fromJson(Json m) => CvLigne(str(m, 'libelle'), str(m, 'valeur'));
}

class CvSection {
  const CvSection({required this.type, this.texte = '', this.entrees = const [], this.lignes = const []});
  final TypeSection type;
  final String texte;
  final List<CvEntree> entrees;
  final List<CvLigne> lignes;

  bool get vide => texte.trim().isEmpty && entrees.isEmpty && lignes.isEmpty;

  Json toJson() => {
        'type': type.name,
        'texte': texte,
        'entrees': entrees.map((e) => e.toJson()).toList(),
        'lignes': lignes.map((e) => e.toJson()).toList(),
      };
  factory CvSection.fromJson(Json m) => CvSection(
        type: enumOf(TypeSection.values, m['type'], TypeSection.profil),
        texte: str(m, 'texte'),
        entrees: mapList(m, 'entrees').map(CvEntree.fromJson).toList(),
        lignes: mapList(m, 'lignes').map(CvLigne.fromJson).toList(),
      );
}

class CvData {
  const CvData({
    required this.templateId,
    required this.nom,
    this.titre = '',
    this.disponibilite = '',
    this.contact = const [],
    this.sections = const {},
    this.auteur = '',
  });

  final String templateId;
  final String nom;
  final String titre;
  final String disponibilite;
  final List<String> contact;
  final Map<TypeSection, CvSection> sections;
  final String auteur;

  Json toJson() => {
        'templateId': templateId,
        'nom': nom,
        'titre': titre,
        'disponibilite': disponibilite,
        'contact': contact,
        'sections': sections.values.map((s) => s.toJson()).toList(),
        'auteur': auteur,
      };

  factory CvData.fromJson(Json m) {
    final sections = <TypeSection, CvSection>{};
    for (final s in mapList(m, 'sections').map(CvSection.fromJson)) {
      sections[s.type] = s;
    }
    return CvData(
      templateId: str(m, 'templateId', 'cartouche'),
      nom: str(m, 'nom'),
      titre: str(m, 'titre'),
      disponibilite: str(m, 'disponibilite'),
      contact: strList(m, 'contact'),
      sections: sections,
      auteur: str(m, 'auteur'),
    );
  }

  CvData avecTemplate(String id) => CvData(
        templateId: id,
        nom: nom,
        titre: titre,
        disponibilite: disponibilite,
        contact: contact,
        sections: sections,
        auteur: auteur,
      );
}

enum TypeElement { experience, projet, engagement }

class ElementCv {
  const ElementCv({required this.refId, required this.type, this.visible = true, this.puces = const []});
  final String refId;
  final TypeElement type;
  final bool visible;
  final List<String> puces;

  Json toJson() => {'refId': refId, 'type': type.name, 'visible': visible, 'puces': puces};
  factory ElementCv.fromJson(Json m) => ElementCv(
        refId: str(m, 'refId', str(m, 'id')),
        type: enumOf(TypeElement.values, m['type'], TypeElement.experience),
        visible: boolOf(m, 'visible', true),
        puces: strList(m, 'puces'),
      );

  ElementCv copyWith({bool? visible, List<String>? puces}) =>
      ElementCv(refId: refId, type: type, visible: visible ?? this.visible, puces: puces ?? this.puces);
}

class CvContenu {
  const CvContenu({
    this.templateId = 'cartouche',
    this.titre = '',
    this.disponibilite = '',
    this.accroche = '',
    this.elements = const [],
    this.competencesIds = const [],
    this.sectionsMasquees = const [],
    this.afficherPhoto = false,
    this.modifieLe,
  });

  final String templateId;
  final String titre;
  final String disponibilite;
  final String accroche;
  final List<ElementCv> elements;
  final List<String> competencesIds;
  final List<TypeSection> sectionsMasquees;
  final bool afficherPhoto;
  final DateTime? modifieLe;

  bool get estGenerique => elements.isEmpty;

  Json toJson() => {
        'templateId': templateId,
        'titre': titre,
        'disponibilite': disponibilite,
        'accroche': accroche,
        'elements': elements.map((e) => e.toJson()).toList(),
        'competencesIds': competencesIds,
        'sectionsMasquees': sectionsMasquees.map((e) => e.name).toList(),
        'afficherPhoto': afficherPhoto,
      };

  factory CvContenu.fromJson(Json m) => CvContenu(
        templateId: str(m, 'templateId', 'cartouche'),
        titre: str(m, 'titre'),
        disponibilite: str(m, 'disponibilite'),
        accroche: str(m, 'accroche'),
        elements: mapList(m, 'elements').map(ElementCv.fromJson).toList(),
        competencesIds: strList(m, 'competencesIds'),
        sectionsMasquees: strList(m, 'sectionsMasquees').map((s) => enumOf(TypeSection.values, s, TypeSection.profil)).toList(),
        afficherPhoto: boolOf(m, 'afficherPhoto'),
        modifieLe: dateOf(m, 'modifieLe'),
      );

  CvContenu copyWith({
    String? templateId,
    String? titre,
    String? disponibilite,
    String? accroche,
    List<ElementCv>? elements,
    List<String>? competencesIds,
    List<TypeSection>? sectionsMasquees,
    bool? afficherPhoto,
  }) =>
      CvContenu(
        templateId: templateId ?? this.templateId,
        titre: titre ?? this.titre,
        disponibilite: disponibilite ?? this.disponibilite,
        accroche: accroche ?? this.accroche,
        elements: elements ?? this.elements,
        competencesIds: competencesIds ?? this.competencesIds,
        sectionsMasquees: sectionsMasquees ?? this.sectionsMasquees,
        afficherPhoto: afficherPhoto ?? this.afficherPhoto,
        modifieLe: modifieLe,
      );
}

class LettreMotivation {
  const LettreMotivation({this.objet = '', this.destinataire = '', this.texte = '', this.modifieLe});
  final String objet;
  final String destinataire;
  final String texte;
  final DateTime? modifieLe;

  Json toJson() => {'objet': objet, 'destinataire': destinataire, 'texte': texte};
  factory LettreMotivation.fromJson(Json m) => LettreMotivation(
        objet: str(m, 'objet'),
        destinataire: str(m, 'destinataire'),
        texte: str(m, 'texte'),
        modifieLe: dateOf(m, 'modifieLe'),
      );

  LettreMotivation copyWith({String? objet, String? destinataire, String? texte}) =>
      LettreMotivation(objet: objet ?? this.objet, destinataire: destinataire ?? this.destinataire, texte: texte ?? this.texte, modifieLe: modifieLe);
}
