import 'dart:ui' show FontFeature;

import 'package:flutter/widgets.dart';

abstract final class JColors {
  // Fonds et texte : gris froids, fond légèrement bleuté.
  static const papier = Color(0xFFF6F7FB);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF1F2F8);
  static const encre = Color(0xFF14152B);
  static const graphite = Color(0xFF454862);
  static const gris = Color(0xFF656882);
  static const grisClair = Color(0xFF9497AD);
  static const trait = Color(0xFFE4E5EE);
  static const traitFort = Color(0xFFCDCFDC);

  // Couleur principale : bleu-violet.
  static const primaire = Color(0xFF5B5BD6);
  static const primaireSurvol = Color(0xFF4F4FC4);
  static const primaireFonce = Color(0xFF4343B0);
  static const primairePale = Color(0xFFEEF0FF);
  static const primaireDegrade = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6E6AF0), Color(0xFF8B5CF6)]);

  // Anciens noms conservés : ils désignent désormais la couleur principale.
  static const rouge = primaire;
  static const rougeFonce = primaireFonce;
  static const rougePale = primairePale;

  // Sémantique.
  static const danger = Color(0xFFD92D20);
  static const dangerPale = Color(0xFFFEF3F2);
  static const vert = Color(0xFF079455);
  static const vertPale = Color(0xFFECFDF3);
  static const ambre = Color(0xFFB54708);
  static const amberPale = Color(0xFFFFF6E5);
  static const brique = Color(0xFFB42318);
  static const briquePale = Color(0xFFFEF3F2);
  static const bleuEncre = Color(0xFF3E3EA8);
  static const bleuPale = primairePale;
  static const focus = primaire;
}

abstract final class JSpace {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;
}

abstract final class JRadius {
  static const control = BorderRadius.all(Radius.circular(8));
  static const panel = BorderRadius.all(Radius.circular(12));
  static const small = BorderRadius.all(Radius.circular(4));
}

abstract final class JText {
  static const sans = 'Inter';
  static const mono = 'Inter';
  static const _chiffres = [FontFeature.tabularFigures()];

  static const display = TextStyle(fontFamily: sans, fontSize: 28, height: 1.15, fontWeight: FontWeight.w600, color: JColors.encre, letterSpacing: -0.6);
  static const h1 = TextStyle(fontFamily: sans, fontSize: 22, height: 1.25, fontWeight: FontWeight.w600, color: JColors.encre, letterSpacing: -0.4);
  static const h2 = TextStyle(fontFamily: sans, fontSize: 17, height: 1.3, fontWeight: FontWeight.w600, color: JColors.encre);
  static const h3 = TextStyle(fontFamily: sans, fontSize: 15, height: 1.35, fontWeight: FontWeight.w600, color: JColors.encre);
  static const body = TextStyle(fontFamily: sans, fontSize: 14, height: 1.5, fontWeight: FontWeight.w400, color: JColors.encre);
  static const bodyStrong = TextStyle(fontFamily: sans, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500, color: JColors.encre);
  static const small = TextStyle(fontFamily: sans, fontSize: 13, height: 1.45, fontWeight: FontWeight.w400, color: JColors.gris);
  static const label = TextStyle(fontFamily: sans, fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: JColors.encre);
  static const monoSmall = TextStyle(fontFamily: mono, fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w400, color: JColors.gris, fontFeatures: _chiffres);
  static const monoLabel = TextStyle(fontFamily: mono, fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w600, color: JColors.graphite, fontFeatures: _chiffres);
  static const monoValue = TextStyle(fontFamily: mono, fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: JColors.encre, fontFeatures: _chiffres);
}

abstract final class JMotion {
  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 160);
  static const slow = Duration(milliseconds: 240);
  static const curve = Curves.easeOutCubic;
}

abstract final class JBreakpoints {
  static const double tablette = 600;
  static const double ordinateur = 1024;
}

enum JTaille { telephone, tablette, ordinateur }

extension JTailleContext on BuildContext {
  JTaille get taille {
    final w = MediaQuery.sizeOf(this).width;
    if (w < JBreakpoints.tablette) return JTaille.telephone;
    if (w < JBreakpoints.ordinateur) return JTaille.tablette;
    return JTaille.ordinateur;
  }

  bool get estTelephone => taille == JTaille.telephone;
  bool get estOrdinateur => taille == JTaille.ordinateur;
}
