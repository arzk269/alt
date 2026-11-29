import 'package:flutter/widgets.dart';

abstract final class JColors {
  static const papier = Color(0xFFF7F6F2);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF1F0EB);
  static const encre = Color(0xFF16181D);
  static const graphite = Color(0xFF4B5160);
  static const gris = Color(0xFF5F6573);
  static const grisClair = Color(0xFF8A8F99);
  static const trait = Color(0xFFE2E0D8);
  static const traitFort = Color(0xFFC9C6BB);
  static const rouge = Color(0xFFB3261E);
  static const rougeFonce = Color(0xFF8F1E18);
  static const rougePale = Color(0xFFFBECEA);
  static const vert = Color(0xFF2F6B4F);
  static const vertPale = Color(0xFFE8F1EC);
  static const ambre = Color(0xFF8A5A12);
  static const amberPale = Color(0xFFF7EEDC);
  static const brique = Color(0xFF9A3A22);
  static const briquePale = Color(0xFFF6E6E0);
  static const bleuEncre = Color(0xFF2A4A6B);
  static const bleuPale = Color(0xFFE8EEF4);
  static const focus = Color(0xFF2A4A6B);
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
  static const control = BorderRadius.all(Radius.circular(4));
  static const panel = BorderRadius.all(Radius.circular(6));
  static const small = BorderRadius.all(Radius.circular(2));
}

abstract final class JText {
  static const sans = 'Plex';
  static const mono = 'PlexMono';

  static const display = TextStyle(fontFamily: sans, fontSize: 28, height: 1.15, fontWeight: FontWeight.w600, color: JColors.encre, letterSpacing: -0.3);
  static const h1 = TextStyle(fontFamily: sans, fontSize: 22, height: 1.25, fontWeight: FontWeight.w600, color: JColors.encre, letterSpacing: -0.2);
  static const h2 = TextStyle(fontFamily: sans, fontSize: 17, height: 1.3, fontWeight: FontWeight.w600, color: JColors.encre);
  static const h3 = TextStyle(fontFamily: sans, fontSize: 15, height: 1.35, fontWeight: FontWeight.w600, color: JColors.encre);
  static const body = TextStyle(fontFamily: sans, fontSize: 14, height: 1.5, fontWeight: FontWeight.w400, color: JColors.encre);
  static const bodyStrong = TextStyle(fontFamily: sans, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500, color: JColors.encre);
  static const small = TextStyle(fontFamily: sans, fontSize: 13, height: 1.45, fontWeight: FontWeight.w400, color: JColors.gris);
  static const label = TextStyle(fontFamily: sans, fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: JColors.encre);
  static const monoSmall = TextStyle(fontFamily: mono, fontSize: 12, height: 1.4, fontWeight: FontWeight.w400, color: JColors.gris);
  static const monoLabel = TextStyle(fontFamily: mono, fontSize: 11.5, height: 1.3, fontWeight: FontWeight.w500, color: JColors.graphite, letterSpacing: 0.4);
  static const monoValue = TextStyle(fontFamily: mono, fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: JColors.encre);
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
