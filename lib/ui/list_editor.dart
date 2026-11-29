import 'package:flutter/material.dart';

import 'button.dart';
import 'field.dart';
import 'icons.dart';
import 'tokens.dart';

class JListEditor extends StatefulWidget {
  const JListEditor({
    super.key,
    required this.items,
    required this.onChanged,
    this.label,
    this.helper,
    this.placeholder = 'Ajouter une ligne',
    this.exemple,
    this.ajouterLabel = 'Ajouter',
    this.optional = false,
  });

  final List<String> items;
  final ValueChanged<List<String>> onChanged;
  final String? label;
  final String? helper;
  final String placeholder;
  final String? exemple;
  final String ajouterLabel;
  final bool optional;

  @override
  State<JListEditor> createState() => _JListEditorState();
}

class _JListEditorState extends State<JListEditor> {
  late List<TextEditingController> _controllers = widget.items.map((s) => TextEditingController(text: s)).toList();
  final _nouveau = TextEditingController();
  final _nouveauFocus = FocusNode();

  @override
  void didUpdateWidget(covariant JListEditor old) {
    super.didUpdateWidget(old);
    final actuel = _controllers.map((c) => c.text).toList();
    if (widget.items.length != actuel.length || !_egal(widget.items, actuel)) {
      for (final c in _controllers) {
        c.dispose();
      }
      _controllers = widget.items.map((s) => TextEditingController(text: s)).toList();
    }
  }

  bool _egal(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    _nouveau.dispose();
    _nouveauFocus.dispose();
    super.dispose();
  }

  void _emit() => widget.onChanged(_controllers.map((c) => c.text.trim()).where((s) => s.isNotEmpty).toList());

  void _ajouter() {
    final t = _nouveau.text.trim();
    if (t.isEmpty) return;
    final lignes = t.split('\n').map((l) => l.replaceFirst(RegExp(r'^\s*[-•*]\s*'), '').trim()).where((l) => l.isNotEmpty);
    setState(() {
      _controllers.addAll(lignes.map((l) => TextEditingController(text: l)));
      _nouveau.clear();
    });
    _emit();
    _nouveauFocus.requestFocus();
  }

  void _supprimer(int i) {
    setState(() => _controllers.removeAt(i).dispose());
    _emit();
  }

  void _deplacer(int i, int delta) {
    final j = i + delta;
    if (j < 0 || j >= _controllers.length) return;
    setState(() {
      final c = _controllers.removeAt(i);
      _controllers.insert(j, c);
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) JFieldLabel(widget.label!, optional: widget.optional),
        for (var i = 0; i < _controllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 11, right: 8),
                child: Text('${i + 1}'.padLeft(2, '0'), style: JText.monoSmall.copyWith(color: JColors.grisClair)),
              ),
              Expanded(
                child: Focus(
                  onFocusChange: (f) {
                    if (!f) _emit();
                  },
                  child: TextField(
                    controller: _controllers[i],
                    minLines: 1,
                    maxLines: 4,
                    style: JText.body.copyWith(fontSize: context.estTelephone ? 16 : 14),
                    decoration: jInputDecoration(dense: true),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Column(mainAxisSize: MainAxisSize.min, children: [
                JIconButton(icon: JIcons.flecheHaut, tooltip: 'Monter', size: 24, onPressed: i > 0 ? () => _deplacer(i, -1) : null),
                JIconButton(icon: JIcons.flecheBas, tooltip: 'Descendre', size: 24, onPressed: i < _controllers.length - 1 ? () => _deplacer(i, 1) : null),
              ]),
              JIconButton(icon: JIcons.supprimer, tooltip: 'Supprimer', danger: true, onPressed: () => _supprimer(i)),
            ]),
          ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextField(
              controller: _nouveau,
              focusNode: _nouveauFocus,
              minLines: 1,
              maxLines: 4,
              onSubmitted: (_) => _ajouter(),
              textInputAction: TextInputAction.done,
              style: JText.body.copyWith(fontSize: context.estTelephone ? 16 : 14),
              decoration: jInputDecoration(hint: widget.placeholder, dense: true),
            ),
          ),
          const SizedBox(width: 8),
          JButton.secondary(label: widget.ajouterLabel, icon: JIcons.nouvelle, onPressed: _ajouter),
        ]),
        if (widget.exemple != null && _controllers.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Exemple : ${widget.exemple}', style: JText.small.copyWith(fontSize: 12.5, fontStyle: FontStyle.italic)),
          ),
        JFieldMessage(helper: widget.helper),
      ],
    );
  }
}
