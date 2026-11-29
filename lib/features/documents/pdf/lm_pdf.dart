import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/format.dart';
import '../../../data/models/cv.dart';
import '../../../data/models/profil.dart';
import 'cv_pdf.dart';

Future<Uint8List> genererLmPdf({required Profil profil, required LettreMotivation lettre, required String entreprise, DateTime? date}) async {
  final regulier = await chargerPolice('IBMPlexSans-Regular');
  final gras = await chargerPolice('IBMPlexSans-SemiBold');
  final encre = PdfColor.fromInt(0xFF16181D);
  final gris = PdfColor.fromInt(0xFF4B5160);
  final corps = pw.TextStyle(font: regulier, fontBold: gras, fontSize: 10.8, color: encre, lineSpacing: 3.2);
  final petit = corps.copyWith(fontSize: 10, color: gris, lineSpacing: 1.6);

  final expediteur = [
    profil.nomComplet,
    profil.ville,
    profil.telephone,
    profil.emailCv.isNotEmpty ? profil.emailCv : profil.emailCompte,
  ].where((s) => s.trim().isNotEmpty).toList();

  final ville = profil.ville.split(',').first.trim();
  final ligneDate = '${ville.isNotEmpty ? '$ville, le ' : 'Le '}${dateLongue(date ?? DateTime.now())}';
  final paragraphes = lettre.texte.split(RegExp(r'\n\s*\n')).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();

  final doc = pw.Document(title: 'Lettre de motivation ${profil.nomComplet}', author: profil.nomComplet, creator: 'Jalon');
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.copyWith(
      marginTop: 20 * PdfPageFormat.mm,
      marginBottom: 18 * PdfPageFormat.mm,
      marginLeft: 22 * PdfPageFormat.mm,
      marginRight: 22 * PdfPageFormat.mm,
    ),
    theme: pw.ThemeData.withFont(base: regulier, bold: gras),
    build: (_) => [
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(expediteur.first, style: corps.copyWith(font: gras)),
        ...expediteur.skip(1).map((l) => pw.Text(l, style: petit)),
      ]),
      pw.SizedBox(height: 18),
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(entreprise, style: corps.copyWith(font: gras)),
          if (lettre.destinataire.trim().isNotEmpty) pw.Text(lettre.destinataire.trim(), style: petit),
          pw.SizedBox(height: 10),
          pw.Text(ligneDate, style: petit),
        ]),
      ),
      pw.SizedBox(height: 22),
      if (lettre.objet.trim().isNotEmpty)
        pw.RichText(text: pw.TextSpan(children: [
          pw.TextSpan(text: 'Objet : ', style: corps.copyWith(font: gras)),
          pw.TextSpan(text: lettre.objet.trim(), style: corps),
        ])),
      pw.SizedBox(height: 16),
      ...paragraphes.map((p) => pw.Padding(padding: const pw.EdgeInsets.only(bottom: 9), child: pw.Text(p, style: corps, textAlign: pw.TextAlign.justify))),
      pw.SizedBox(height: 14),
      pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text(profil.nomComplet, style: corps.copyWith(font: gras))),
    ],
  ));
  return doc.save();
}
