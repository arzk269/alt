import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

pw.TextStyle avecPolice(pw.TextStyle s, pw.Font police, {double? taille, PdfColor? couleur}) => pw.TextStyle(
      font: police,
      fontSize: taille ?? s.fontSize,
      color: couleur ?? s.color,
      lineSpacing: s.lineSpacing,
      letterSpacing: s.letterSpacing,
    );

class Segment {
  const Segment(this.texte, this.style);
  final String texte;
  final pw.TextStyle style;
}

class _Mot {
  _Mot(this.texte, this.style, this.espaceApres);
  final String texte;
  final pw.TextStyle style;
  final bool espaceApres;
  double largeur = 0;
  double largeurEspace = 0;
}

class _Morceau {
  _Morceau(this.texte, this.style, this.x, this.largeur);
  String texte;
  final pw.TextStyle style;
  final double x;
  double largeur;
}

class _Ligne {
  final morceaux = <_Morceau>[];
  double largeur = 0;
  double ascent = 0;
  double descent = 0;
  double interligne = 0;
  double get hauteur => ascent + descent;
}

/// Paragraphe qui écrit de vrais espaces dans le PDF, pour que tous les
/// extracteurs de texte (et donc les ATS) séparent correctement les mots.
class TexteAts extends pw.Widget {
  TexteAts(this.segments, {this.alignement = pw.TextAlign.left});

  factory TexteAts.simple(String texte, pw.TextStyle style, {pw.TextAlign alignement = pw.TextAlign.left}) =>
      TexteAts([Segment(texte, style)], alignement: alignement);

  final List<Segment> segments;
  final pw.TextAlign alignement;
  final _lignes = <_Ligne>[];

  PdfFont _police(pw.Context context, pw.TextStyle style) => style.font!.getFont(context);

  double _taille(pw.TextStyle style) => style.fontSize ?? 10;

  double _mesurer(pw.Context context, pw.TextStyle style, String t) {
    if (t.isEmpty) return 0;
    final m = _police(context, style).stringMetrics(t, letterSpacing: (style.letterSpacing ?? 0) / _taille(style));
    return m.advanceWidth * _taille(style);
  }

  @override
  void layout(pw.Context context, pw.BoxConstraints constraints, {bool parentUsesSize = false}) {
    _lignes.clear();
    final mots = <_Mot>[];
    for (final s in segments) {
      if (mots.isNotEmpty && !mots.last.espaceApres) {
        final prev = mots.removeLast();
        mots.add(_Mot(prev.texte, prev.style, true));
      }
      final parts = s.texte.replaceAll('\n', ' ').split(' ');
      for (var i = 0; i < parts.length; i++) {
        final p = parts[i];
        final dernier = i == parts.length - 1;
        if (p.isEmpty) {
          if (!dernier && mots.isNotEmpty) {
            final prev = mots.removeLast();
            mots.add(_Mot(prev.texte, prev.style, true));
          }
          continue;
        }
        mots.add(_Mot(p, s.style, !dernier));
      }
    }
    for (final m in mots) {
      m.largeur = _mesurer(context, m.style, m.texte);
      m.largeurEspace = _mesurer(context, m.style, ' ');
    }

    final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : double.infinity;
    var ligne = _Ligne();
    var x = 0.0;
    var espaceEnAttente = 0.0;
    _Mot? precedent;

    void fermerLigne() {
      if (ligne.morceaux.isNotEmpty) _lignes.add(ligne);
      ligne = _Ligne();
      x = 0;
      espaceEnAttente = 0;
      precedent = null;
    }

    for (final m in mots) {
      var debutLigne = ligne.morceaux.isEmpty;
      final besoin = (debutLigne ? 0 : espaceEnAttente) + m.largeur;
      if (!debutLigne && x + besoin > maxW + 0.01) {
        fermerLigne();
        debutLigne = true;
      }

      final police = _police(context, m.style);
      final taille = _taille(m.style);
      ligne.ascent = ligne.ascent < police.ascent * taille ? police.ascent * taille : ligne.ascent;
      ligne.descent = ligne.descent < -police.descent * taille ? -police.descent * taille : ligne.descent;
      final inter = m.style.lineSpacing ?? 0;
      if (inter > ligne.interligne) ligne.interligne = inter;

      final memeStyle = precedent != null && identical(precedent!.style, m.style) && ligne.morceaux.isNotEmpty;
      if (memeStyle) {
        final dernier = ligne.morceaux.last;
        dernier.texte = '${dernier.texte} ${m.texte}';
        dernier.largeur += espaceEnAttente + m.largeur;
        x += espaceEnAttente + m.largeur;
      } else {
        if (!debutLigne) {
          final dernier = ligne.morceaux.last;
          dernier.texte = '${dernier.texte} ';
          dernier.largeur += espaceEnAttente;
          x += espaceEnAttente;
        }
        ligne.morceaux.add(_Morceau(m.texte, m.style, x, m.largeur));
        x += m.largeur;
      }
      ligne.largeur = x;
      espaceEnAttente = m.espaceApres ? m.largeurEspace : 0;
      precedent = m;
    }
    fermerLigne();

    var hauteur = 0.0;
    for (var i = 0; i < _lignes.length; i++) {
      hauteur += _lignes[i].hauteur + (i < _lignes.length - 1 ? _lignes[i].interligne : 0);
    }
    final plusLongue = _lignes.fold<double>(0, (a, l) => l.largeur > a ? l.largeur : a);
    var largeur = constraints.hasBoundedWidth && plusLongue > constraints.maxWidth ? constraints.maxWidth : plusLongue;
    if (largeur < constraints.minWidth) largeur = constraints.minWidth;
    box = PdfRect(0, 0, largeur, hauteur);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final b = box!;
    var y = b.top;
    for (final l in _lignes) {
      final dx = switch (alignement) {
        pw.TextAlign.center => (b.width - l.largeur) / 2,
        pw.TextAlign.right => b.width - l.largeur,
        _ => 0.0,
      };
      final base = y - l.ascent;
      for (final m in l.morceaux) {
        final style = m.style;
        context.canvas
          ..setFillColor(style.color ?? PdfColors.black)
          ..drawString(_police(context, style), _taille(style), m.texte, b.left + dx + m.x, base, charSpace: style.letterSpacing ?? 0);
      }
      y -= l.hauteur + l.interligne;
    }
  }
}
