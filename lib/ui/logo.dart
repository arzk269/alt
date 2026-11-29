import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Marque Jalon : carré arrondi en dégradé, avec un parcours de trois étapes qui monte.
class LogoMarque extends StatelessWidget {
  const LogoMarque({super.key, this.taille = 28});
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        gradient: JColors.primaireDegrade,
        borderRadius: BorderRadius.circular(taille * 0.28),
        boxShadow: [BoxShadow(color: const Color(0xFF5B5BD6).withValues(alpha: 0.28), blurRadius: taille * 0.35, offset: Offset(0, taille * 0.1))],
      ),
      child: CustomPaint(painter: _Parcours()),
    );
  }
}

class _Parcours extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final points = [Offset(s * 0.27, s * 0.70), Offset(s * 0.50, s * 0.50), Offset(s * 0.73, s * 0.30)];
    final trait = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(points[0], points[1], trait);
    canvas.drawLine(points[1], points[2], trait);
    final plein = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(points[0], s * 0.07, plein);
    canvas.drawCircle(points[1], s * 0.07, plein);
    canvas.drawCircle(points[2], s * 0.11, plein);
  }

  @override
  bool shouldRepaint(_Parcours old) => false;
}

class JalonLogo extends StatelessWidget {
  const JalonLogo({super.key, this.compact = false, this.taille = 28});
  final bool compact;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final marque = LogoMarque(taille: taille);
    if (compact) return marque;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      marque,
      SizedBox(width: taille * 0.36),
      Text('Jalon', style: TextStyle(fontFamily: JText.sans, fontSize: taille * 0.68, fontWeight: FontWeight.w700, color: JColors.encre, letterSpacing: -0.5)),
    ]);
  }
}
