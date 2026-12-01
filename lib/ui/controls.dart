import 'package:flutter/material.dart';

import 'icons.dart';
import 'tokens.dart';

class JTabs<T> extends StatelessWidget {
  const JTabs({super.key, required this.items, required this.value, required this.onChanged, this.compteurs = const {}});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final Map<T, int> compteurs;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: JColors.trait))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: items.map((it) {
            final sel = it.$1 == value;
            return _Tab(label: it.$2, compteur: compteurs[it.$1], selected: sel, onTap: () => onChanged(it.$1));
          }).toList(),
        ),
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab({required this.label, required this.selected, required this.onTap, this.compteur});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? compteur;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.selected ? JColors.encre : (_hover ? JColors.encre : JColors.gris);
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: JMotion.fast,
          padding: const EdgeInsets.fromLTRB(2, 10, 2, 9),
          margin: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: widget.selected ? JColors.rouge : Colors.transparent, width: 2)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.label, style: JText.body.copyWith(color: fg, fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500)),
            if (widget.compteur != null) ...[
              const SizedBox(width: 6),
              Text('${widget.compteur}', style: JText.monoSmall.copyWith(color: widget.selected ? JColors.encre : JColors.grisClair)),
            ],
          ]),
        ),
      ),
    );
  }
}

class JSegmented<T> extends StatelessWidget {
  const JSegmented({super.key, required this.items, required this.value, required this.onChanged});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  static const _style = TextStyle(fontFamily: JText.sans, fontSize: 13, fontWeight: FontWeight.w600);

  double _largeurNaturelle() {
    var total = 4.0;
    for (final it in items) {
      final tp = TextPainter(text: TextSpan(text: it.$2, style: _style), textDirection: TextDirection.ltr, maxLines: 1)..layout();
      total += tp.width + 24;
    }
    return total;
  }

  Widget _segment(T v, String libelle, {bool pleineLargeur = false}) {
    final sel = v == value;
    return Semantics(
      button: true,
      selected: sel,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => onChanged(v),
          child: AnimatedContainer(
            duration: JMotion.fast,
            width: pleineLargeur ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: pleineLargeur ? 9 : 6),
            decoration: BoxDecoration(
              color: sel ? JColors.surface : Colors.transparent,
              borderRadius: JRadius.small,
              boxShadow: sel ? const [BoxShadow(color: Color(0x1414152B), blurRadius: 2, offset: Offset(0, 1))] : null,
            ),
            child: Row(mainAxisSize: pleineLargeur ? MainAxisSize.max : MainAxisSize.min, children: [
              Flexible(
                child: Text(
                  libelle,
                  style: JText.body.copyWith(fontSize: 13, fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? JColors.primaireFonce : JColors.gris),
                ),
              ),
              if (pleineLargeur && sel) ...[const SizedBox(width: 8), const Icon(JIcons.valider, size: 14, color: JColors.primaire)],
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(color: JColors.surfaceAlt, borderRadius: JRadius.control, border: Border.all(color: JColors.trait));
    return LayoutBuilder(builder: (context, c) {
      // Trop étroit pour une ligne : les choix passent les uns sous les autres.
      if (c.hasBoundedWidth && _largeurNaturelle() > c.maxWidth) {
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: decoration,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final it in items) _segment(it.$1, it.$2, pleineLargeur: true)]),
        );
      }
      return Container(
        padding: const EdgeInsets.all(2),
        decoration: decoration,
        child: Row(mainAxisSize: MainAxisSize.min, children: [for (final it in items) _segment(it.$1, it.$2)]),
      );
    });
  }
}

class JCheckbox extends StatelessWidget {
  const JCheckbox({super.key, required this.value, required this.onChanged, required this.label, this.detail});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        checked: value,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onChanged(!value))},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: JMotion.fast,
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: value ? JColors.encre : JColors.surface,
                    borderRadius: JRadius.small,
                    border: Border.all(color: value ? JColors.encre : JColors.traitFort, width: 1.2),
                  ),
                  child: value ? const Icon(JIcons.valider, size: 13, color: Colors.white) : null,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: JText.body),
                    if (detail != null) Text(detail!, style: JText.small),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class JSwitch extends StatelessWidget {
  const JSwitch({super.key, required this.value, required this.onChanged, required this.label, this.detail});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onChanged(!value))},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!value),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: JText.body),
                  if (detail != null) Text(detail!, style: JText.small),
                ]),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: JMotion.base,
                width: 34,
                height: 20,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(color: value ? JColors.encre : JColors.traitFort, borderRadius: BorderRadius.circular(10)),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(width: 16, height: 16, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class JJalonBar extends StatelessWidget {
  const JJalonBar({super.key, required this.valeur, this.segments = 10, this.hauteur = 8});
  final double valeur;
  // Conservé pour compatibilité : la barre est désormais continue.
  final int segments;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    final v = valeur.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()} %',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(hauteur),
        child: Container(
          height: hauteur,
          color: JColors.surfaceAlt,
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: JMotion.slow,
            curve: JMotion.curve,
            widthFactor: v,
            heightFactor: 1,
            child: const DecoratedBox(decoration: BoxDecoration(gradient: JColors.primaireDegrade)),
          ),
        ),
      ),
    );
  }
}
