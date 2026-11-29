import 'package:flutter/material.dart';

import 'icons.dart';
import 'tokens.dart';

class JPanel extends StatelessWidget {
  const JPanel({super.key, required this.child, this.padding, this.color = JColors.surface, this.borderColor = JColors.trait});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final p = padding ?? EdgeInsets.all(context.estTelephone ? 16 : 20);
    return Container(
      width: double.infinity,
      padding: p,
      decoration: BoxDecoration(color: color, borderRadius: JRadius.panel, border: Border.all(color: borderColor)),
      child: child,
    );
  }
}

class JPanelHeader extends StatelessWidget {
  const JPanelHeader({super.key, required this.titre, this.sousTitre, this.trailing, this.badge});
  final String titre;
  final String? sousTitre;
  final Widget? trailing;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: Text(titre, style: JText.h3)),
                  if (badge != null) ...[const SizedBox(width: 8), badge!],
                ]),
                if (sousTitre != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sousTitre!, style: JText.small)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

class JCartouche extends StatelessWidget {
  const JCartouche({super.key, required this.titre, this.reference, this.etat, this.actions = const [], this.retour});
  final String titre;
  final String? reference;
  final Widget? etat;
  final List<Widget> actions;
  final Widget? retour;

  @override
  Widget build(BuildContext context) {
    final telephone = context.estTelephone;
    final titreW = Text(titre, style: telephone ? JText.h2.copyWith(fontSize: 20) : JText.h1);
    final meta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reference != null) Text(reference!, style: JText.monoSmall),
        if (reference != null && etat != null) Container(width: 1, height: 12, margin: const EdgeInsets.symmetric(horizontal: 10), color: JColors.traitFort),
        if (etat != null) etat!,
      ],
    );
    return Container(
      padding: const EdgeInsets.only(bottom: 14),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: JColors.encre, width: 1))),
      child: telephone || actions.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (retour != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: retour),
                titreW,
                if (reference != null || etat != null) Padding(padding: const EdgeInsets.only(top: 6), child: meta),
                if (actions.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Wrap(spacing: 8, runSpacing: 8, children: actions)),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (retour != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: retour),
                      titreW,
                      if (reference != null || etat != null) Padding(padding: const EdgeInsets.only(top: 6), child: meta),
                    ],
                  ),
                ),
                Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            ),
    );
  }
}

class JPage extends StatelessWidget {
  const JPage({super.key, required this.children, this.maxWidth = 960, this.padding});
  final List<Widget> children;
  final double maxWidth;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final t = context.taille;
    final p = padding ??
        switch (t) {
          JTaille.telephone => const EdgeInsets.fromLTRB(16, 16, 16, 96),
          JTaille.tablette => const EdgeInsets.fromLTRB(28, 28, 28, 48),
          JTaille.ordinateur => const EdgeInsets.fromLTRB(40, 36, 40, 64),
        };
    return SelectionArea(
      child: SingleChildScrollView(
        padding: p,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    );
  }
}

class JEmptyState extends StatelessWidget {
  const JEmptyState({super.key, required this.titre, required this.message, this.action, this.dessin});
  final String titre;
  final String message;
  final Widget? action;
  final Widget? dessin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: JColors.surface,
        borderRadius: JRadius.panel,
        border: Border.all(color: JColors.trait),
      ),
      child: Column(
        children: [
          dessin ?? const SizedBox(width: 120, height: 64, child: CustomPaint(painter: JalonDessin())),
          const SizedBox(height: 16),
          Text(titre, style: JText.h3, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(message, style: JText.small.copyWith(fontSize: 14), textAlign: TextAlign.center),
          ),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

class JalonDessin extends CustomPainter {
  const JalonDessin({this.jalons = 3, this.couleur = JColors.rouge});
  final int jalons;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = JColors.encre
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final y = size.height - 8;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), trait);
    for (var i = 0; i <= 20; i++) {
      final x = size.width * i / 20;
      canvas.drawLine(Offset(x, y), Offset(x, y + (i % 5 == 0 ? 6 : 3)), trait..strokeWidth = 0.8);
    }
    for (var j = 0; j < jalons; j++) {
      final x = size.width * (0.2 + 0.3 * j);
      final h = size.height - 16;
      const segments = 5;
      for (var k = 0; k < segments; k++) {
        final r = Rect.fromLTWH(x - 2, y - h + k * h / segments, 4, h / segments);
        canvas.drawRect(r, Paint()..color = k.isEven ? couleur : Colors.white);
      }
      canvas.drawRect(Rect.fromLTWH(x - 2, y - h, 4, h), trait..strokeWidth = 0.8);
    }
  }

  @override
  bool shouldRepaint(JalonDessin old) => old.jalons != jalons || old.couleur != couleur;
}

class JBadge extends StatelessWidget {
  const JBadge({super.key, required this.label, this.fg = JColors.graphite, this.bg = JColors.surfaceAlt, this.icon, this.mono = false});
  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: JRadius.small),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 5)],
        Text(label, style: (mono ? JText.monoSmall : JText.small).copyWith(color: fg, fontSize: 12, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

class JTag extends StatefulWidget {
  const JTag({super.key, required this.label, this.onRemove, this.onTap, this.detail});
  final String label;
  final String? detail;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;

  @override
  State<JTag> createState() => _JTagState();
}

class _JTagState extends State<JTag> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final touch = context.estTelephone;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: JMotion.fast,
          padding: EdgeInsets.only(left: 10, right: widget.onRemove != null ? 4 : 10, top: 4, bottom: 4),
          decoration: BoxDecoration(
            color: _hover ? JColors.surfaceAlt : JColors.surface,
            borderRadius: JRadius.control,
            border: Border.all(color: _hover ? JColors.traitFort : JColors.trait),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.label, style: JText.body.copyWith(fontSize: 13)),
            if (widget.detail != null) Text('  ${widget.detail}', style: JText.monoSmall.copyWith(fontSize: 11.5)),
            if (widget.onRemove != null)
              Opacity(
                opacity: _hover || touch ? 1 : 0.35,
                child: Tooltip(
                  message: 'Retirer',
                  child: GestureDetector(
                    onTap: widget.onRemove,
                    child: const Padding(padding: EdgeInsets.all(4), child: Icon(JIcons.fermer, size: 13, color: JColors.graphite)),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class JSkeleton extends StatefulWidget {
  const JSkeleton({super.key, this.height = 14, this.width, this.radius = 3});
  final double height;
  final double? width;
  final double radius;

  @override
  State<JSkeleton> createState() => _JSkeletonState();
}

class _JSkeletonState extends State<JSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: Color.lerp(JColors.surfaceAlt, JColors.trait, _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class JSkeletonPanel extends StatelessWidget {
  const JSkeletonPanel({super.key, this.lignes = 3});
  final int lignes;

  @override
  Widget build(BuildContext context) {
    return JPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JSkeleton(height: 16, width: 180),
          const SizedBox(height: 14),
          for (var i = 0; i < lignes; i++) ...[JSkeleton(width: i.isEven ? double.infinity : 260), const SizedBox(height: 10)],
        ],
      ),
    );
  }
}

class JMonoLabel extends StatelessWidget {
  const JMonoLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: JText.monoLabel.copyWith(color: color));
}

class JKeyValue extends StatelessWidget {
  const JKeyValue({super.key, required this.cle, required this.valeur, this.largeurCle = 110});
  final String cle;
  final String valeur;
  final double largeurCle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: largeurCle, child: Text(cle, style: JText.small)),
        Expanded(child: Text(valeur, style: JText.body.copyWith(fontSize: 13.5))),
      ]),
    );
  }
}
