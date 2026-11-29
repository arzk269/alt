import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/format.dart';
import '../../../data/models/cv.dart';
import 'templates.dart';
import 'texte_ats.dart';

final _cachePolices = <String, pw.Font>{};

Future<pw.Font> chargerPolice(String nom) async {
  final cached = _cachePolices[nom];
  if (cached != null) return cached;
  final data = await rootBundle.load('assets/fonts/$nom.ttf');
  final font = pw.Font.ttf(data);
  _cachePolices[nom] = font;
  return font;
}

class _Styles {
  _Styles(this.t, this.regulier, this.gras, this.titre, this.mono);

  final TemplateCv t;
  final pw.Font regulier;
  final pw.Font gras;
  final pw.Font titre;
  final pw.Font? mono;

  static final encre = PdfColor.fromInt(0xFF16181D);

  pw.TextStyle get corps => pw.TextStyle(font: regulier, fontBold: gras, fontSize: t.corps, color: encre, lineSpacing: t.interligne);
  pw.TextStyle get corpsSecondaire => corps.copyWith(color: t.secondaire);
  pw.TextStyle get titreEntree => pw.TextStyle(font: gras, fontSize: t.corps + 0.3, color: encre, lineSpacing: t.interligne);
  pw.TextStyle get dates => mono != null
      ? pw.TextStyle(font: mono, fontSize: t.corps - 1.4, color: t.secondaire, lineSpacing: t.interligne)
      : corpsSecondaire;
  pw.TextStyle get gras_ => avecPolice(corps, gras);
}

PdfColor _gris(int v) => PdfColor.fromInt(v);

pw.Widget _titreSection(_Styles s, String texte) {
  final t = s.t;
  switch (t.styleTitre) {
    case StyleTitre.cartouche:
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 4),
        padding: const pw.EdgeInsets.only(bottom: 2),
        decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _gris(0xFFC9CDD4), width: 0.5))),
        child: pw.Row(children: [
          pw.Container(width: 8.5, height: 1.4, color: t.accent),
          pw.SizedBox(width: 5.5),
          pw.Expanded(child: TexteAts.simple(texte.toUpperCase(), pw.TextStyle(font: s.mono ?? s.gras, fontSize: t.tailleTitreSection, letterSpacing: 0.35, color: _Styles.encre))),
        ]),
      );
    case StyleTitre.classique:
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 4),
        padding: const pw.EdgeInsets.only(bottom: 1.5),
        decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: t.accent, width: 1))),
        child: TexteAts.simple(texte.toUpperCase(), pw.TextStyle(font: s.titre, fontSize: t.tailleTitreSection, letterSpacing: 0.4, color: t.accent)),
      );
    case StyleTitre.recherche:
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: TexteAts.simple(texte, pw.TextStyle(font: s.titre, fontSize: t.tailleTitreSection, color: t.accent)),
      );
    case StyleTitre.compact:
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: TexteAts.simple(texte.toUpperCase(), pw.TextStyle(font: s.titre, fontSize: t.tailleTitreSection, letterSpacing: 0.4, color: t.accent)),
      );
    case StyleTitre.terrain:
      return pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 4),
        padding: const pw.EdgeInsets.symmetric(horizontal: 5.5, vertical: 2.2),
        color: _gris(0xFFEEF1F4),
        child: TexteAts.simple(texte.toUpperCase(), pw.TextStyle(font: s.titre, fontSize: t.tailleTitreSection, letterSpacing: 0.4, color: _gris(0xFF12263A))),
      );
  }
}

double _retrait(_Styles s) => s.t.styleTitre == StyleTitre.terrain ? 5.5 : 0;

pw.Widget _puce(_Styles s, String texte) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 0.5),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: 10, child: TexteAts.simple('•', s.corps)),
        pw.Expanded(child: TexteAts.simple(texte, s.corps)),
      ]),
    );

pw.Widget _entree(_Styles s, CvEntree e) {
  final ligne2 = <Segment>[];
  if (e.organisme.isNotEmpty) ligne2.add(Segment(e.organisme, s.corpsSecondaire));
  if (e.dates.isNotEmpty) {
    if (ligne2.isNotEmpty) ligne2.add(Segment('·', s.corpsSecondaire.copyWith(color: _gris(0xFFA0A6B1))));
    ligne2.add(Segment(e.dates, s.dates));
  }
  return pw.Padding(
    padding: pw.EdgeInsets.only(bottom: 3.5, left: _retrait(s), right: _retrait(s)),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      TexteAts.simple(e.titre, s.titreEntree),
      if (ligne2.isNotEmpty) TexteAts(ligne2),
      if (e.details.isNotEmpty) TexteAts.simple(e.details, s.corpsSecondaire),
      ...e.puces.map((p) => _puce(s, p)),
    ]),
  );
}

List<pw.Widget> _section(_Styles s, CvSection section) {
  final titre = _titreSection(s, section.type.titre);
  final corps = <pw.Widget>[];
  final r = _retrait(s);

  switch (section.type) {
    case TypeSection.profil:
    case TypeSection.interets:
      corps.add(pw.Padding(padding: pw.EdgeInsets.symmetric(horizontal: r), child: TexteAts.simple(section.texte, s.corps)));
    case TypeSection.competences:
      corps.add(pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: r),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: section.lignes
              .map((l) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 1),
                    child: TexteAts([Segment('${l.libelle} :', s.gras_), Segment(l.valeur, s.corps)]),
                  ))
              .toList(),
        ),
      ));
    case TypeSection.langues:
      final spans = <Segment>[];
      for (var i = 0; i < section.lignes.length; i++) {
        final l = section.lignes[i];
        spans.add(Segment(i > 0 ? '· ${l.libelle}' : l.libelle, s.gras_));
        spans.add(Segment(': ${l.valeur}', s.corps));
      }
      corps.add(pw.Padding(padding: pw.EdgeInsets.symmetric(horizontal: r), child: TexteAts(spans)));
    case TypeSection.certifications:
      corps.add(pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: r),
        child: TexteAts.simple(section.lignes.map((l) => l.valeur).join(' · '), s.corps),
      ));
    case TypeSection.formation:
    case TypeSection.experience:
    case TypeSection.projets:
    case TypeSection.engagements:
    case TypeSection.distinctions:
      corps.addAll(section.entrees.map((e) => _entree(s, e)));
  }

  if (corps.isEmpty) return const [];
  return [
    pw.SizedBox(height: s.t.espaceSection),
    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [titre, corps.first]),
    ...corps.skip(1),
  ];
}

pw.Widget _entete(_Styles s, CvData cv, pw.ImageProvider? photo) {
  final t = s.t;
  final nom = t.nomEnMajuscules ? _nomAvecMajuscules(cv.nom) : cv.nom;
  final contactSegments = <Segment>[];
  final styleContact = s.corpsSecondaire.copyWith(fontSize: t.corps - 0.8);
  final styleSep = styleContact.copyWith(color: _gris(0xFFA0A6B1));
  for (var i = 0; i < cv.contact.length; i++) {
    if (i > 0) contactSegments.add(Segment('·', styleSep));
    contactSegments.add(Segment(cv.contact[i], styleContact));
  }
  final align = t.enteteCentre ? pw.CrossAxisAlignment.center : pw.CrossAxisAlignment.start;
  final textAlign = t.enteteCentre ? pw.TextAlign.center : pw.TextAlign.left;

  final nomW = TexteAts.simple(nom, pw.TextStyle(font: s.titre, fontSize: t.tailleNom, color: _Styles.encre), alignement: textAlign);
  final titreW = cv.titre.isEmpty
      ? null
      : pw.Padding(
          padding: const pw.EdgeInsets.only(top: 2),
          child: TexteAts.simple(cv.titre, pw.TextStyle(font: s.regulier, fontSize: t.corps + 1.4, color: t.styleTitre == StyleTitre.cartouche ? t.secondaire : t.accent), alignement: textAlign),
        );
  final contactW = TexteAts(contactSegments, alignement: textAlign);
  final dispoW = cv.disponibilite.isEmpty ? null : TexteAts.simple(cv.disponibilite, avecPolice(s.corps, s.gras, taille: t.corps - 0.4), alignement: textAlign);

  if (t.styleTitre == StyleTitre.cartouche) {
    final bloc = pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      nomW,
      if (titreW != null) titreW,
      pw.Container(
        margin: const pw.EdgeInsets.only(top: 7),
        padding: const pw.EdgeInsets.symmetric(vertical: 5),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: _Styles.encre, width: 1.2), bottom: pw.BorderSide(color: _Styles.encre, width: 0.5)),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          contactW,
          if (dispoW != null)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 3),
              child: pw.Row(children: [pw.Container(width: 6, height: 6, color: t.accent), pw.SizedBox(width: 5), pw.Expanded(child: dispoW)]),
            ),
        ]),
      ),
    ]);
    if (photo == null) return bloc;
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
      pw.Expanded(child: bloc),
      pw.Container(
        width: 22 * PdfPageFormat.mm,
        height: 27.5 * PdfPageFormat.mm,
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: pw.BorderSide(color: _Styles.encre, width: 1.2),
            bottom: pw.BorderSide(color: _Styles.encre, width: 0.5),
            left: pw.BorderSide(color: _Styles.encre, width: 0.5),
          ),
        ),
        padding: const pw.EdgeInsets.all(3),
        child: pw.Image(photo, fit: pw.BoxFit.cover),
      ),
    ]);
  }

  final texte = pw.Column(crossAxisAlignment: align, children: [
    nomW,
    if (titreW != null) titreW,
    pw.SizedBox(height: 4),
    contactW,
    if (dispoW != null) pw.Padding(padding: const pw.EdgeInsets.only(top: 2), child: dispoW),
  ]);

  pw.Widget contenu = texte;
  if (photo != null) {
    switch (t.styleTitre) {
      case StyleTitre.classique:
        contenu = pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Container(
            width: 18 * PdfPageFormat.mm,
            height: 18 * PdfPageFormat.mm,
            margin: const pw.EdgeInsets.only(bottom: 6),
            decoration: pw.BoxDecoration(shape: pw.BoxShape.circle, border: pw.Border.all(color: t.accent, width: 0.8)),
            padding: const pw.EdgeInsets.all(1.6),
            child: pw.ClipOval(child: pw.Image(photo, fit: pw.BoxFit.cover)),
          ),
          texte,
        ]);
      case StyleTitre.recherche:
        contenu = pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Expanded(child: texte),
          pw.SizedBox(width: 6 * PdfPageFormat.mm),
          pw.SizedBox(width: 20 * PdfPageFormat.mm, height: 25 * PdfPageFormat.mm, child: pw.Image(photo, fit: pw.BoxFit.cover)),
        ]);
      case StyleTitre.compact:
        contenu = pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Expanded(child: texte),
          pw.SizedBox(width: 5 * PdfPageFormat.mm),
          pw.ClipRRect(
            horizontalRadius: 2,
            verticalRadius: 2,
            child: pw.SizedBox(width: 18 * PdfPageFormat.mm, height: 18 * PdfPageFormat.mm, child: pw.Image(photo, fit: pw.BoxFit.cover)),
          ),
        ]);
      case StyleTitre.terrain:
        contenu = pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Container(
            width: 20 * PdfPageFormat.mm,
            height: 25 * PdfPageFormat.mm,
            margin: const pw.EdgeInsets.only(right: 5 * PdfPageFormat.mm),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: _gris(0xFFC9CED6), width: 0.6)),
            padding: const pw.EdgeInsets.all(2),
            child: pw.Image(photo, fit: pw.BoxFit.cover),
          ),
          pw.Expanded(child: texte),
        ]);
      case StyleTitre.cartouche:
        break;
    }
  }

  return pw.Container(
    width: double.infinity,
    padding: t.styleTitre == StyleTitre.recherche ? const pw.EdgeInsets.only(bottom: 6) : pw.EdgeInsets.zero,
    decoration: t.styleTitre == StyleTitre.recherche ? pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: t.accent, width: 0.6))) : null,
    child: contenu,
  );
}

String _nomAvecMajuscules(String nom) {
  final parts = nom.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) return nom;
  return '${parts.first} ${parts.skip(1).join(' ').toUpperCase()}';
}

/// Résultat de génération : les octets du PDF, le nombre de pages et le niveau
/// de resserrement appliqué (0 = mise en page d'origine).
typedef CvPdf = ({Uint8List octets, int pages, int resserrement});

Future<Uint8List> genererCvPdf(CvData cv, {Uint8List? photo}) async => (await genererCvPdfDetail(cv, photo: photo)).octets;

Future<CvPdf> genererCvPdfDetail(CvData cv, {Uint8List? photo}) async {
  final base = templateParId(cv.templateId);
  final image = photo != null ? pw.MemoryImage(photo) : null;
  final premier = await _rendre(cv, base, image);
  if (premier.pages <= 1) return (octets: premier.octets, pages: 1, resserrement: 0);
  for (var niveau = 1; niveau <= 4; niveau++) {
    final essai = await _rendre(cv, base.resserre(niveau), image);
    if (essai.pages <= 1) return (octets: essai.octets, pages: 1, resserrement: niveau);
  }
  return (octets: premier.octets, pages: premier.pages, resserrement: 0);
}

Future<({Uint8List octets, int pages})> _rendre(CvData cv, TemplateCv t, pw.ImageProvider? photo) async {
  final s = _Styles(
    t,
    await chargerPolice(t.polices.regulier),
    await chargerPolice(t.polices.gras),
    await chargerPolice(t.polices.titre),
    t.polices.mono != null ? await chargerPolice(t.polices.mono!) : null,
  );

  final doc = pw.Document(title: 'CV ${cv.nom}', author: cv.auteur, creator: 'Jalon', subject: cv.titre, keywords: 'CV');
  final widgets = <pw.Widget>[_entete(s, cv, photo)];
  for (final type in t.ordre) {
    final section = cv.sections[type];
    if (section != null && !section.vide) widgets.addAll(_section(s, section));
  }

  var pages = 0;
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.copyWith(
      marginTop: t.marges.haut * PdfPageFormat.mm,
      marginBottom: t.marges.bas * PdfPageFormat.mm,
      marginLeft: t.marges.cotes * PdfPageFormat.mm,
      marginRight: t.marges.cotes * PdfPageFormat.mm,
    ),
    theme: pw.ThemeData.withFont(base: s.regulier, bold: s.gras),
    header: (ctx) {
      if (ctx.pageNumber > pages) pages = ctx.pageNumber;
      return pw.SizedBox();
    },
    build: (_) => widgets,
  ));
  final octets = await doc.save();
  return (octets: octets, pages: pages);
}

String nomFichierCv(String nom, String entreprise) {
  final base = ['CV', nom, if (entreprise.trim().isNotEmpty) entreprise].join(' ');
  return '${nomFichier(base)}.pdf';
}
