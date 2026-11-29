import 'package:flutter/material.dart';

import '../../data/models/candidature.dart';
import '../../data/models/profil.dart';
import '../../ui/tokens.dart';

({Color fg, Color bg}) couleursStatut(Statut s) => switch (s) {
      Statut.aPostuler => (fg: JColors.bleuEncre, bg: JColors.bleuPale),
      Statut.envoyee => (fg: JColors.graphite, bg: JColors.surfaceAlt),
      Statut.relancee => (fg: JColors.ambre, bg: JColors.amberPale),
      Statut.entretien => (fg: JColors.vert, bg: JColors.vertPale),
      Statut.signee => (fg: Colors.white, bg: JColors.vert),
      Statut.refusee => (fg: JColors.brique, bg: JColors.briquePale),
      Statut.sansReponse => (fg: JColors.gris, bg: JColors.surfaceAlt),
    };

class PastilleStatut extends StatelessWidget {
  const PastilleStatut({super.key, required this.statut, required this.type});
  final Statut statut;
  final TypeContrat type;

  @override
  Widget build(BuildContext context) {
    final c = couleursStatut(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.bg, borderRadius: JRadius.small),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: c.fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(statut.libelle(type), style: JText.small.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: c.fg)),
      ]),
    );
  }
}

Color couleurScore(int score) {
  if (score >= 75) return JColors.vert;
  if (score >= 50) return JColors.ambre;
  return JColors.brique;
}

class Score extends StatelessWidget {
  const Score({super.key, required this.score, this.grand = false});
  final int? score;
  final bool grand;

  @override
  Widget build(BuildContext context) {
    if (score == null) return Text('–', style: JText.monoSmall);
    final c = couleurScore(score!);
    return Tooltip(
      message: 'Adéquation avec l\'offre : $score sur 100',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: grand ? 60 : 28,
          height: 4,
          child: ClipRRect(
            borderRadius: JRadius.small,
            child: LinearProgressIndicator(value: score! / 100, backgroundColor: JColors.surfaceAlt, color: c, minHeight: 4),
          ),
        ),
        const SizedBox(width: 6),
        Text('$score', style: JText.monoValue.copyWith(fontSize: grand ? 15 : 12.5, color: c)),
      ]),
    );
  }
}
