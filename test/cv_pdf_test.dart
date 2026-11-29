import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/data/models/cv.dart';
import 'package:jalon/data/models/profil.dart';
import 'package:jalon/features/documents/cv_builder.dart';
import 'package:jalon/features/documents/pdf/cv_pdf.dart';
import 'package:jalon/features/documents/pdf/lm_pdf.dart';
import 'package:jalon/features/documents/pdf/templates.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('disponibilité alternance et stage', () {
    final alternance = Recherche(id: 'a', type: TypeContrat.alternance, dureeMois: 24, dateDebut: DateTime(2027, 9), rythme: '3 semaines / 1 semaine');
    expect(disponibiliteDe(alternance), 'Alternance de 24 mois à partir de septembre 2027, rythme 3 semaines / 1 semaine');
    final stage = Recherche(id: 's', type: TypeContrat.stage, dureeMois: 6, dateDebut: DateTime(2027, 2), natureStage: NatureStage.finEtudes);
    expect(disponibiliteDe(stage), 'Stage de fin d\'études de 6 mois à partir de février 2027');
  });

  test('le CV contient toutes les sections du profil de démonstration', () {
    final cv = construireCv(donneesDemo());
    expect(cv.sections.keys, containsAll([TypeSection.profil, TypeSection.formation, TypeSection.experience, TypeSection.projets, TypeSection.competences, TypeSection.langues, TypeSection.certifications, TypeSection.engagements, TypeSection.interets]));
    final exp = cv.sections[TypeSection.experience]!.entrees.first;
    expect(exp.dates, 'Avril 2026 – Juillet 2026, stage de 4 mois');
    expect(cv.contact, contains('linkedin.com/in/ines-laurent'));
  });

  test('génère les 5 templates et la lettre en PDF', () async {
    final out = Directory('build/test_pdfs')..createSync(recursive: true);
    final donnees = donneesDemo();
    for (final t in templatesCv) {
      final sans = await genererCvPdfDetail(construireCv(donnees, templateId: t.id));
      File('${out.path}/CV_${t.id}.pdf').writeAsBytesSync(sans.octets);
      expect(sans.octets.length, greaterThan(5000));
      final avec = await genererCvPdfDetail(construireCv(donnees, templateId: t.id), photo: File('test/assets/photo_demo.jpg').readAsBytesSync());
      File('${out.path}/CV_${t.id}_photo.pdf').writeAsBytesSync(avec.octets);
      // ignore: avoid_print
      print('${t.id}: ${sans.pages} page(s), resserrement ${sans.resserrement} | photo: ${avec.pages} page(s), resserrement ${avec.resserrement}');
    }
    final lm = await genererLmPdf(
      profil: donnees.profil,
      entreprise: 'Vectral Industries',
      lettre: const LettreMotivation(
        objet: 'Candidature à l\'alternance Ingénieur calcul',
        texte: 'Madame, Monsieur,\n\nPremier paragraphe de démonstration.\n\nDeuxième paragraphe.\n\nJe vous prie d\'agréer, Madame, Monsieur, mes salutations distinguées.',
      ),
      date: DateTime(2026, 11, 29),
    );
    File('${out.path}/LM_demo.pdf').writeAsBytesSync(lm);

    final p = donnees.profil;
    File('${out.path}/attendu.json').writeAsStringSync(jsonEncode({
      'obligatoires': [p.emailCv, p.telephone, 'linkedin.com/in/ines-laurent', 'Formation', 'Expérience professionnelle', 'Compétences techniques', 'Langues', 'Ansys Mechanical', 'certifications'],
      'blocs': [
        for (final e in donnees.experiences) [e.poste, e.entreprise, 'Avril 2026'].take(2).toList(),
        for (final f in donnees.formations) [f.intitule, f.etablissement],
      ],
      'nom': p.nomComplet,
    }));
  });
}
