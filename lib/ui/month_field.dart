import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'field.dart';
import 'icons.dart';
import 'popover.dart';
import 'tokens.dart';

const _moisCourts = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

String _format(DateTime? d) => d == null ? '' : '${d.month.toString().padLeft(2, '0')}/${d.year}';

DateTime? _parse(String s) {
  final m = RegExp(r'^(\d{1,2})\s*/\s*(\d{4})$').firstMatch(s.trim());
  if (m == null) return null;
  final mois = int.parse(m.group(1)!);
  final annee = int.parse(m.group(2)!);
  if (mois < 1 || mois > 12 || annee < 1950 || annee > 2100) return null;
  return DateTime(annee, mois);
}

class _MoisFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final d = digits.length > 6 ? digits.substring(0, 6) : digits;
    final text = d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class JMonthField extends StatefulWidget {
  const JMonthField({super.key, required this.value, required this.onChanged, this.label, this.helper, this.optional = false, this.enabled = true, this.min, this.max});

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String? label;
  final String? helper;
  final bool optional;
  final bool enabled;
  final DateTime? min;
  final DateTime? max;

  @override
  State<JMonthField> createState() => _JMonthFieldState();
}

class _JMonthFieldState extends State<JMonthField> {
  late final _controller = TextEditingController(text: _format(widget.value));
  final _focus = FocusNode();
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant JMonthField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && widget.value != old.value) _controller.text = _format(widget.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final t = _controller.text.trim();
    if (t.isEmpty) {
      setState(() => _erreur = null);
      if (widget.value != null) widget.onChanged(null);
      return;
    }
    final d = _parse(t);
    if (d == null) {
      setState(() => _erreur = 'Format attendu : MM/AAAA, par exemple 09/2026');
      return;
    }
    if (widget.min != null && d.isBefore(DateTime(widget.min!.year, widget.min!.month))) {
      setState(() => _erreur = 'Cette date est avant la date de début');
      return;
    }
    setState(() => _erreur = null);
    if (d != widget.value) widget.onChanged(d);
  }

  void _pick(DateTime d) {
    _controller.text = _format(d);
    setState(() => _erreur = null);
    widget.onChanged(d);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) JFieldLabel(widget.label!, optional: widget.optional),
        JPopover(
          width: 272,
          anchorBuilder: (ctx, toggle, open) => TextField(
            controller: _controller,
            focusNode: _focus,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            inputFormatters: [_MoisFormatter()],
            style: JText.body.copyWith(fontSize: context.estTelephone ? 16 : 14, fontFamily: JText.mono),
            onSubmitted: (_) => _commit(),
            decoration: jInputDecoration(
              hint: 'MM/AAAA',
              error: _erreur,
              suffix: IconButton(
                tooltip: 'Choisir dans le calendrier',
                onPressed: widget.enabled ? toggle : null,
                icon: Icon(JIcons.calendrier, size: 16, color: open ? JColors.encre : JColors.graphite),
              ),
            ),
          ),
          contentBuilder: (ctx, close) => _MonthGrid(
            initial: widget.value ?? widget.min ?? DateTime.now(),
            selected: widget.value,
            min: widget.min,
            max: widget.max,
            onPick: (d) {
              _pick(d);
              close();
            },
            onClear: widget.optional || widget.value != null
                ? () {
                    _controller.clear();
                    widget.onChanged(null);
                    close();
                  }
                : null,
          ),
        ),
        JFieldMessage(helper: widget.helper, error: _erreur),
      ],
    );
  }
}

class _MonthGrid extends StatefulWidget {
  const _MonthGrid({required this.initial, required this.selected, required this.onPick, this.onClear, this.min, this.max});
  final DateTime initial;
  final DateTime? selected;
  final DateTime? min;
  final DateTime? max;
  final ValueChanged<DateTime> onPick;
  final VoidCallback? onClear;

  @override
  State<_MonthGrid> createState() => _MonthGridState();
}

class _MonthGridState extends State<_MonthGrid> {
  late int _annee = widget.initial.year;

  bool _desactive(int mois) {
    final d = DateTime(_annee, mois);
    if (widget.min != null && d.isBefore(DateTime(widget.min!.year, widget.min!.month))) return true;
    if (widget.max != null && d.isAfter(DateTime(widget.max!.year, widget.max!.month))) return true;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            IconButton(tooltip: 'Année précédente', onPressed: () => setState(() => _annee--), icon: const Icon(JIcons.gauche, size: 16)),
            Expanded(child: Text('$_annee', textAlign: TextAlign.center, style: JText.monoValue)),
            IconButton(tooltip: 'Année suivante', onPressed: () => setState(() => _annee++), icon: const Icon(JIcons.droite, size: 16)),
          ]),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1.7,
            physics: const NeverScrollableScrollPhysics(),
            children: List.generate(12, (i) {
              final mois = i + 1;
              final sel = widget.selected != null && widget.selected!.year == _annee && widget.selected!.month == mois;
              final courant = now.year == _annee && now.month == mois;
              final off = _desactive(mois);
              return _MonthCell(
                label: _moisCourts[i],
                selected: sel,
                courant: courant,
                disabled: off,
                onTap: () => widget.onPick(DateTime(_annee, mois)),
              );
            }),
          ),
          if (widget.onClear != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onClear,
                style: TextButton.styleFrom(foregroundColor: JColors.graphite),
                child: const Text('Effacer'),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthCell extends StatefulWidget {
  const _MonthCell({required this.label, required this.selected, required this.courant, required this.disabled, required this.onTap});
  final String label;
  final bool selected;
  final bool courant;
  final bool disabled;
  final VoidCallback onTap;

  @override
  State<_MonthCell> createState() => _MonthCellState();
}

class _MonthCellState extends State<_MonthCell> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected ? JColors.encre : (_hover && !widget.disabled ? JColors.surfaceAlt : Colors.transparent);
    final fg = widget.disabled ? JColors.grisClair : (widget.selected ? Colors.white : JColors.encre);
    return MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.disabled ? null : widget.onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: JRadius.control,
            border: widget.courant && !widget.selected ? Border.all(color: JColors.rouge) : null,
          ),
          child: Text(widget.label, style: JText.body.copyWith(fontSize: 13, color: fg)),
        ),
      ),
    );
  }
}
