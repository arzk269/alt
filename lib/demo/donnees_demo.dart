import '../data/json.dart';
import '../data/models/candidature.dart';
import '../data/models/parcours.dart';
import '../data/models/profil.dart';
import '../features/documents/cv_builder.dart';

DonneesProfil donneesDemo() {
  const profil = Profil(
    uid: 'demo',
    prenom: 'Inès',
    nom: 'Laurent',
    emailCompte: 'ines.laurent@email.fr',
    emailCv: 'ines.laurent@email.fr',
    telephone: '+33 6 12 34 56 78',
    ville: 'Paris',
    linkedin: 'https://www.linkedin.com/in/ines-laurent',
    siteWeb: 'github.com/ineslaurent',
    titre: 'Élève ingénieure en mécanique et énergétique',
    accroche:
        'Je réalise des simulations thermiques et structurelles par éléments finis sous Ansys Mechanical et je cherche une alternance en bureau d\'études calcul, pour dimensionner des pièces soumises à des chargements thermomécaniques.',
    competences: [
      Competence(id: 'c1', nom: 'Ansys Mechanical', categorie: CategorieCompetence.logiciel, domaine: 'Simulation', niveau: NiveauCompetence.avance),
      Competence(id: 'c2', nom: 'Ansys Fluent', categorie: CategorieCompetence.logiciel, domaine: 'Simulation', niveau: NiveauCompetence.intermediaire),
      Competence(id: 'c3', nom: 'SolidWorks', categorie: CategorieCompetence.logiciel, domaine: 'CAO', niveau: NiveauCompetence.avance),
      Competence(id: 'c4', nom: 'CATIA V5', categorie: CategorieCompetence.logiciel, domaine: 'CAO', niveau: NiveauCompetence.intermediaire),
      Competence(id: 'c5', nom: 'Python', categorie: CategorieCompetence.logiciel, domaine: 'Programmation', niveau: NiveauCompetence.avance),
      Competence(id: 'c6', nom: 'MATLAB', categorie: CategorieCompetence.logiciel, domaine: 'Programmation', niveau: NiveauCompetence.intermediaire),
      Competence(id: 'c7', nom: 'méthode des éléments finis (MEF)', categorie: CategorieCompetence.savoirFaire),
      Competence(id: 'c8', nom: 'résistance des matériaux (RDM)', categorie: CategorieCompetence.savoirFaire),
      Competence(id: 'c9', nom: 'cotation ISO GPS', categorie: CategorieCompetence.savoirFaire),
    ],
    langues: [
      Langue(id: 'l1', nom: 'Français', niveau: NiveauLangue.natif),
      Langue(id: 'l2', nom: 'Anglais', niveau: NiveauLangue.c1, test: 'TOEIC 945/990', annee: 2026),
      Langue(id: 'l3', nom: 'Espagnol', niveau: NiveauLangue.b1),
    ],
    certifications: [
      Certification(id: 'ce1', nom: 'Habilitation électrique B0H0V', annee: 2025),
      Certification(id: 'ce2', nom: 'Sauveteur secouriste du travail, SST', annee: 2025),
    ],
    permis: ['B'],
    vehicule: true,
    interets: [Interet(id: 'i1', nom: 'Course à pied', detail: 'semi-marathon en 1 h 50'), Interet(id: 'i2', nom: 'Photographie argentique')],
    recherches: [
      Recherche(id: 'r1', type: TypeContrat.alternance, dureeMois: 24, rythme: '3 semaines entreprise / 1 semaine école'),
    ],
  );

  final recherche = profil.recherches.first.copyWith(dateDebut: () => DateTime(2027, 9));
  return DonneesProfil(
    profil: Profil(
      uid: profil.uid,
      prenom: profil.prenom,
      nom: profil.nom,
      emailCompte: profil.emailCompte,
      emailCv: profil.emailCv,
      telephone: profil.telephone,
      ville: profil.ville,
      linkedin: profil.linkedin,
      siteWeb: profil.siteWeb,
      titre: profil.titre,
      accroche: profil.accroche,
      competences: profil.competences,
      langues: profil.langues,
      certifications: profil.certifications,
      permis: profil.permis,
      vehicule: profil.vehicule,
      interets: profil.interets,
      recherches: [recherche],
    ),
    formations: [
      Formation(
        id: 'f1',
        diplome: 'Master Mécanique',
        specialite: 'parcours Énergétique',
        etablissement: 'Sorbonne Université',
        ville: 'Paris',
        dateDebut: DateTime(2026, 9),
        dateFin: DateTime(2028, 6),
        enCours: true,
        anneeActuelle: 'M1',
        modules: ['éléments finis', 'transferts thermiques', 'mécanique des fluides numérique', 'vibrations'],
      ),
      Formation(
        id: 'f2',
        diplome: 'Licence Mécanique',
        etablissement: 'Sorbonne Université',
        ville: 'Paris',
        dateDebut: DateTime(2023, 9),
        dateFin: DateTime(2026, 6),
        mention: 'Bien',
      ),
    ],
    experiences: [
      Experience(
        id: 'e1',
        poste: 'Stagiaire ingénieure calcul',
        entreprise: 'Vectral Industries',
        ville: 'Toulouse',
        type: TypeExperience.stage,
        dateDebut: DateTime(2026, 4),
        dateFin: DateTime(2026, 7, 31),
        missions: ['Modélisé sous Ansys Mechanical un support moteur en aluminium soumis à des chargements thermiques et vibratoires.'],
        realisations: [
          'Automatisé le post-traitement des résultats en Python, ce qui a réduit de 3 h à 20 min la production de chaque note de calcul.',
          'Rédigé la note de justification, validée par le responsable du bureau d\'études.',
        ],
        outils: ['Ansys Mechanical', 'Python'],
      ),
      Experience(
        id: 'e2',
        poste: 'Opératrice de maintenance (stage ouvrier)',
        entreprise: 'Ferrovia Services',
        ville: 'Villeneuve-Saint-Georges',
        type: TypeExperience.stage,
        dateDebut: DateTime(2025, 6),
        dateFin: DateTime(2025, 7, 31),
        missions: ['Réalisé la maintenance préventive des bogies dans une équipe de 6 techniciens, en appliquant les procédures de consignation.'],
      ),
    ],
    projets: [
      Projet(
        id: 'p1',
        titre: 'Dimensionnement d\'une poutre de pont roulant',
        cadre: CadreProjet.academique,
        tailleEquipe: 3,
        dateDebut: DateTime(2026, 2),
        dateFin: DateTime(2026, 5),
        resultats: ['Calcul analytique en RDM recoupé par simulation Ansys : écart inférieur à 4 % sur la flèche.'],
      ),
      Projet(
        id: 'p2',
        titre: 'Simulation de l\'écoulement autour d\'un profil NACA 0012',
        cadre: CadreProjet.personnel,
        dateDebut: DateTime(2025, 10),
        dateFin: DateTime(2025, 12),
        resultats: ['Coefficient de portance calculé sous OpenFOAM, à 5 % des données expérimentales.'],
      ),
    ],
    engagements: [
      Engagement(
        id: 'g1',
        structure: 'Équipe Formula Student de l\'université',
        role: 'Membre du pôle châssis',
        dateDebut: DateTime(2024, 9),
        enCours: true,
        description: 'Dimensionnement des triangles de suspension et suivi des essais de rigidité.',
      ),
    ],
  );
}

DateTime _jours(int n) => DateTime.now().subtract(Duration(days: n));

Map<String, dynamic> _ev(Statut s, int ilYa, {bool creation = false}) => {'id': '${s.name}$ilYa', 'statut': s.name, 'date': _jours(ilYa).toIso8601String(), 'creation': creation};

final Json analyseDemo = {
  'id': 'a1',
  'poste': 'Ingénieur calcul thermomécanique en alternance',
  'entreprise': 'Vectral Industries',
  'score': 78,
  'domaine': 'Calcul de structures',
  'notes': [
    {'critere': 'Compétences techniques', 'points': 32, 'max': 40, 'justification': 'Ansys Mechanical et MEF demandés, maîtrisés.'},
    {'critere': 'Formation', 'points': 18, 'max': 20, 'justification': 'Master mécanique adapté.'},
    {'critere': 'Expériences', 'points': 14, 'max': 20, 'justification': 'Un stage calcul pertinent.'},
    {'critere': 'Contrat', 'points': 8, 'max': 10, 'justification': 'Rythme compatible.'},
    {'critere': 'Localisation', 'points': 6, 'max': 10, 'justification': 'Toulouse, hors zone principale.'},
  ],
  'bloquants': [
    {'critere': 'Date de début', 'statut': 'compatible', 'detail': 'Septembre 2027, comme ta recherche.'},
    {'critere': 'Lieu', 'statut': 'aVerifier', 'detail': 'Toulouse, à confirmer avec ta zone.'},
  ],
  'competencesTrouvees': ['Ansys Mechanical', 'MEF', 'Python', 'RDM'],
  'competencesManquantes': ['Abaqus', 'Fatigue'],
  'pointsForts': ['Stage calcul avec automatisation Python', 'Projet poutre de pont roulant'],
  'infos': {'typeContrat': 'Alternance', 'duree': '24 mois', 'dateDebut': 'Septembre 2027', 'lieu': 'Toulouse', 'remuneration': 'Selon grille'},
};

List<(String, Json)> candidaturesDemo() => [
      ('k8Qa1', {
        'entreprise': 'Vectral Industries',
        'poste': 'Ingénieur calcul thermomécanique',
        'type': 'alternance',
        'lieu': 'Toulouse',
        'lien': 'https://exemple.fr/offre',
        'statut': 'relancee',
        'historique': [_ev(Statut.aPostuler, 21, creation: true), _ev(Statut.envoyee, 19), _ev(Statut.relancee, 9)],
        'relanceLe': _jours(1).toIso8601String(),
        'analyse': analyseDemo,
        'aDesDocuments': true,
        'createdAt': _jours(21).toIso8601String(),
        'contact': {'nom': 'Claire Martin', 'email': 'recrutement@vectral.fr'},
      }),
      ('b2', {
        'entreprise': 'Hélios Énergie',
        'poste': 'Alternance bureau d\'études thermique',
        'type': 'alternance',
        'lieu': 'Lyon',
        'statut': 'entretien',
        'historique': [_ev(Statut.aPostuler, 14, creation: true), _ev(Statut.envoyee, 13), _ev(Statut.entretien, 3)],
        'analyse': {...analyseDemo, 'score': 64},
        'createdAt': _jours(14).toIso8601String(),
      }),
      ('c3', {
        'entreprise': 'Aérostructures Sud',
        'poste': 'Ingénieur simulation structures',
        'type': 'alternance',
        'statut': 'aPostuler',
        'historique': [_ev(Statut.aPostuler, 2, creation: true)],
        'analyse': {...analyseDemo, 'score': 46},
        'createdAt': _jours(2).toIso8601String(),
      }),
      ('d4', {
        'entreprise': 'Nordmeca',
        'poste': 'Alternance méthodes',
        'type': 'alternance',
        'statut': 'refusee',
        'historique': [_ev(Statut.aPostuler, 30, creation: true), _ev(Statut.envoyee, 29), _ev(Statut.refusee, 12)],
        'createdAt': _jours(30).toIso8601String(),
      }),
    ];

class _FauxFirestore extends Fake implements FirebaseFirestore {}

