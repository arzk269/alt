import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Classeur Excel minimal (une feuille, première ligne en gras, colonnes dimensionnées).
Uint8List? genererXlsx(List<List<Object?>> lignes, {String feuille = 'Feuille 1'}) {
  String echapper(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

  String colonne(int i) {
    var n = i + 1;
    var s = '';
    while (n > 0) {
      final r = (n - 1) % 26;
      s = String.fromCharCode(65 + r) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  final nbColonnes = lignes.fold<int>(0, (m, l) => l.length > m ? l.length : m);
  final largeurs = List<int>.filled(nbColonnes, 8);
  for (final l in lignes) {
    for (var i = 0; i < l.length; i++) {
      final t = '${l[i] ?? ''}'.length;
      if (t > largeurs[i]) largeurs[i] = t > 60 ? 60 : t;
    }
  }

  final feuilleXml = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
    ..write('<sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>')
    ..write('<cols>');
  for (var i = 0; i < nbColonnes; i++) {
    feuilleXml.write('<col min="${i + 1}" max="${i + 1}" width="${largeurs[i] + 2}" customWidth="1"/>');
  }
  feuilleXml.write('</cols><sheetData>');
  for (var r = 0; r < lignes.length; r++) {
    feuilleXml.write('<row r="${r + 1}">');
    for (var c = 0; c < lignes[r].length; c++) {
      final v = lignes[r][c];
      final ref = '${colonne(c)}${r + 1}';
      final style = r == 0 ? ' s="1"' : '';
      if (v is num) {
        feuilleXml.write('<c r="$ref"$style><v>$v</v></c>');
      } else {
        feuilleXml.write('<c r="$ref" t="inlineStr"$style><is><t xml:space="preserve">${echapper('${v ?? ''}')}</t></is></c>');
      }
    }
    feuilleXml.write('</row>');
  }
  feuilleXml.write('</sheetData>');
  if (lignes.isNotEmpty && nbColonnes > 0) feuilleXml.write('<autoFilter ref="A1:${colonne(nbColonnes - 1)}${lignes.length}"/>');
  feuilleXml.write('</worksheet>');

  final nomFeuille = echapper(feuille.length > 31 ? feuille.substring(0, 31) : feuille);
  final fichiers = <String, String>{
    '[Content_Types].xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '</Types>',
    '_rels/.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="$nomFeuille" sheetId="1" r:id="rId1"/></sheets>'
        '<definedNames><definedName name="_xlnm._FilterDatabase" localSheetId="0" hidden="1">\'$nomFeuille\'!\$A\$1:\$${colonne(nbColonnes == 0 ? 0 : nbColonnes - 1)}\$${lignes.isEmpty ? 1 : lignes.length}</definedName></definedNames>'
        '</workbook>',
    'xl/_rels/workbook.xml.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '</Relationships>',
    'xl/styles.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
        '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>'
        '</styleSheet>',
    'xl/worksheets/sheet1.xml': feuilleXml.toString(),
  };

  final archive = Archive();
  fichiers.forEach((nom, contenu) {
    final octets = utf8.encode(contenu);
    archive.addFile(ArchiveFile(nom, octets.length, octets));
  });
  return ZipEncoder().encodeBytes(archive);
}
