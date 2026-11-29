import 'package:flutter/material.dart';

import 'field.dart';
import 'layout.dart';
import 'tokens.dart';

class JTagsInput extends StatefulWidget {
  const JTagsInput({super.key, required this.valeurs, required this.onChanged, this.label, this.hint = 'Saisir puis Entrée', this.helper, this.optional = false, this.suggestions = const []});

  final List<String> valeurs;
  final ValueChanged<List<String>> onChanged;
  final String? label;
  final String hint;
  final String? helper;
  final bool optional;
  final List<String> suggestions;

  @override
  State<JTagsInput> createState() => _JTagsInputState();
}

class _JTagsInputState extends State<JTagsInput> {
  final _c = TextEditingController();
  final _f = FocusNode();

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  void _ajouter([String? v]) {
    final morceaux = (v ?? _c.text).split(RegExp(r'[,;\n]')).map((s) => s.trim()).where((s) => s.isNotEmpty);
    final nouvelles = [...widget.valeurs];
    for (final m in morceaux) {
      if (!nouvelles.any((x) => x.toLowerCase() == m.toLowerCase())) nouvelles.add(m);
    }
    _c.clear();
    widget.onChanged(nouvelles);
    _f.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final restantes = widget.suggestions.where((s) => !widget.valeurs.any((v) => v.toLowerCase() == s.toLowerCase())).take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) JFieldLabel(widget.label!, optional: widget.optional),
        if (widget.valeurs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.valeurs.map((v) => JTag(label: v, onRemove: () => widget.onChanged(widget.valeurs.where((x) => x != v).toList()))).toList(),
            ),
          ),
        TextField(
          controller: _c,
          focusNode: _f,
          onSubmitted: (_) => _ajouter(),
          onChanged: (v) {
            if (v.endsWith(',') || v.endsWith(';')) _ajouter(v);
          },
          style: JText.body.copyWith(fontSize: context.estTelephone ? 16 : 14),
          decoration: jInputDecoration(hint: widget.hint, dense: true),
        ),
        if (restantes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Text('Suggestions :', style: JText.small.copyWith(fontSize: 12.5)),
                ...restantes.map((s) => JTag(label: '+ $s', onTap: () => _ajouter(s))),
              ],
            ),
          ),
        JFieldMessage(helper: widget.helper),
      ],
    );
  }
}
