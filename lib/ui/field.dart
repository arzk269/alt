import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'icons.dart';
import 'tokens.dart';

InputDecoration jInputDecoration({String? hint, String? error, Widget? suffix, Widget? prefix, bool dense = false}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: JRadius.control, borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    isDense: true,
    hintText: hint,
    hintStyle: JText.body.copyWith(color: JColors.grisClair),
    errorText: null,
    filled: true,
    fillColor: JColors.surface,
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 8 : 10),
    suffixIcon: suffix,
    prefixIcon: prefix,
    prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20),
    suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20),
    border: b(error != null ? JColors.brique : JColors.trait),
    enabledBorder: b(error != null ? JColors.brique : JColors.traitFort.withValues(alpha: 0.9)),
    focusedBorder: b(error != null ? JColors.brique : JColors.primaire, 1.5),
    disabledBorder: b(JColors.trait),
    hoverColor: Colors.transparent,
  );
}

class JFieldLabel extends StatelessWidget {
  const JFieldLabel(this.text, {super.key, this.optional = false, this.trailing});
  final String text;
  final bool optional;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Row(children: [
              Flexible(child: Text(text, style: JText.label)),
              if (optional) Text('  facultatif', style: JText.small.copyWith(fontSize: 12, color: JColors.grisClair)),
            ]),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class JFieldMessage extends StatelessWidget {
  const JFieldMessage({super.key, this.helper, this.error});
  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error == null && helper == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        error ?? helper!,
        style: JText.small.copyWith(fontSize: 12.5, color: error != null ? JColors.brique : JColors.gris),
      ),
    );
  }
}

class JTextField extends StatefulWidget {
  const JTextField({
    super.key,
    this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.error,
    this.optional = false,
    this.onChanged,
    this.onSubmitted,
    this.onBlur,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscure = false,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.autofocus = false,
    this.prefixIcon,
    this.focusNode,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  final String? label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final String? error;
  final bool optional;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onBlur;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscure;
  final int? minLines;
  final int? maxLines;
  final int? maxLength;
  final bool enabled;
  final bool autofocus;
  final IconData? prefixIcon;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  State<JTextField> createState() => _JTextFieldState();
}

class _JTextFieldState extends State<JTextField> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController(text: widget.initialValue ?? '');
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _obscured = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (!_focus.hasFocus) widget.onBlur?.call(_controller.text);
  }

  @override
  void didUpdateWidget(covariant JTextField old) {
    super.didUpdateWidget(old);
    if (widget.controller == null && widget.initialValue != old.initialValue && !_focus.hasFocus) {
      _controller.text = widget.initialValue ?? '';
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTelephone = context.estTelephone;
    final style = JText.body.copyWith(fontSize: isTelephone ? 16 : 14);
    Widget? suffix;
    if (widget.obscure) {
      suffix = IconButton(
        tooltip: _obscured ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
        icon: Icon(_obscured ? JIcons.oeil : JIcons.oeilBarre, size: 16, color: JColors.graphite),
        onPressed: () => setState(() => _obscured = !_obscured),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) JFieldLabel(widget.label!, optional: widget.optional),
        TextField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          style: style,
          obscureText: widget.obscure && _obscured,
          keyboardType: widget.keyboardType ?? (widget.maxLines == 1 ? TextInputType.text : TextInputType.multiline),
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          minLines: widget.minLines,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          textCapitalization: widget.textCapitalization,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          scrollPadding: const EdgeInsets.all(96),
          decoration: jInputDecoration(
            hint: widget.hint,
            error: widget.error,
            suffix: suffix,
            prefix: widget.prefixIcon != null ? Icon(widget.prefixIcon, size: 16, color: JColors.gris) : null,
          ).copyWith(counterText: widget.maxLength != null ? null : ''),
        ),
        JFieldMessage(helper: widget.helper, error: widget.error),
      ],
    );
  }
}

class JTextArea extends StatelessWidget {
  const JTextArea({super.key, this.label, this.controller, this.initialValue, this.hint, this.helper, this.error, this.optional = false, this.onChanged, this.onBlur, this.minLines = 3, this.maxLines = 8});

  final String? label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final String? error;
  final bool optional;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onBlur;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) => JTextField(
        label: label,
        controller: controller,
        initialValue: initialValue,
        hint: hint,
        helper: helper,
        error: error,
        optional: optional,
        onChanged: onChanged,
        onBlur: onBlur,
        minLines: minLines,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
      );
}
