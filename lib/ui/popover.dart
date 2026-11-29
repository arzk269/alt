import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'field.dart';
import 'icons.dart';
import 'tokens.dart';

class JPopover extends StatefulWidget {
  const JPopover({super.key, required this.anchorBuilder, required this.contentBuilder, this.width, this.alignRight = false});

  final Widget Function(BuildContext context, VoidCallback toggle, bool open) anchorBuilder;
  final Widget Function(BuildContext context, VoidCallback close) contentBuilder;
  final double? width;
  final bool alignRight;

  @override
  State<JPopover> createState() => _JPopoverState();
}

class _JPopoverState extends State<JPopover> {
  final _controller = OverlayPortalController();
  final _link = LayerLink();
  double _anchorWidth = 0;

  void _toggle() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null) _anchorWidth = box.size.width;
    setState(_controller.toggle);
  }

  void _close() {
    if (_controller.isShowing) setState(_controller.hide);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _controller,
        overlayChildBuilder: (ctx) => Stack(
          children: [
            Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _close)),
            CompositedTransformFollower(
              link: _link,
              targetAnchor: widget.alignRight ? Alignment.bottomRight : Alignment.bottomLeft,
              followerAnchor: widget.alignRight ? Alignment.topRight : Alignment.topLeft,
              offset: const Offset(0, 4),
              child: CallbackShortcuts(
                bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
                child: Focus(
                  autofocus: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      width: widget.width ?? (_anchorWidth < 200 ? 220 : _anchorWidth),
                      constraints: const BoxConstraints(maxHeight: 320),
                      decoration: BoxDecoration(
                        color: JColors.surface,
                        borderRadius: JRadius.panel,
                        border: Border.all(color: JColors.trait),
                        boxShadow: const [BoxShadow(color: Color(0x1F16181D), blurRadius: 18, offset: Offset(0, 8))],
                      ),
                      child: widget.contentBuilder(ctx, _close),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        child: widget.anchorBuilder(context, _toggle, _controller.isShowing),
      ),
    );
  }
}

class JOption<T> {
  const JOption(this.value, this.label, {this.detail});
  final T value;
  final String label;
  final String? detail;
}

class JSelect<T> extends StatelessWidget {
  const JSelect({super.key, required this.options, required this.value, required this.onChanged, this.label, this.hint = 'Choisir', this.helper, this.optional = false});

  final List<JOption<T>> options;
  final T? value;
  final ValueChanged<T> onChanged;
  final String? label;
  final String hint;
  final String? helper;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final selected = options.where((o) => o.value == value).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) JFieldLabel(label!, optional: optional),
        JPopover(
          anchorBuilder: (ctx, toggle, open) => _SelectAnchor(
            label: selected?.label ?? hint,
            placeholder: selected == null,
            open: open,
            onTap: toggle,
          ),
          contentBuilder: (ctx, close) => ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            shrinkWrap: true,
            children: options
                .map((o) => _OptionTile(
                      label: o.label,
                      detail: o.detail,
                      selected: o.value == value,
                      onTap: () {
                        onChanged(o.value);
                        close();
                      },
                    ))
                .toList(),
          ),
        ),
        JFieldMessage(helper: helper),
      ],
    );
  }
}

class _SelectAnchor extends StatefulWidget {
  const _SelectAnchor({required this.label, required this.placeholder, required this.open, required this.onTap});
  final String label;
  final bool placeholder;
  final bool open;
  final VoidCallback onTap;

  @override
  State<_SelectAnchor> createState() => _SelectAnchorState();
}

class _SelectAnchorState extends State<_SelectAnchor> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final border = widget.open || _focus ? JColors.encre : (_hover ? JColors.graphite : JColors.traitFort);
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: context.estTelephone ? 44 : 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: JColors.surface,
            borderRadius: JRadius.control,
            border: Border.all(color: border, width: widget.open || _focus ? 1.5 : 1),
          ),
          child: Row(children: [
            Expanded(
              child: Text(
                widget.label,
                overflow: TextOverflow.ellipsis,
                style: JText.body.copyWith(color: widget.placeholder ? JColors.grisClair : JColors.encre, fontSize: context.estTelephone ? 16 : 14),
              ),
            ),
            AnimatedRotation(turns: widget.open ? 0.5 : 0, duration: JMotion.fast, child: const Icon(JIcons.basculeBas, size: 16, color: JColors.graphite)),
          ]),
        ),
      ),
    );
  }
}

class _OptionTile extends StatefulWidget {
  const _OptionTile({required this.label, required this.selected, required this.onTap, this.detail});
  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_OptionTile> createState() => _OptionTileState();
}

class _OptionTileState extends State<_OptionTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _hover = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(color: _hover ? JColors.surfaceAlt : Colors.transparent, borderRadius: JRadius.control),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.label, style: JText.body.copyWith(fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w400)),
                if (widget.detail != null) Text(widget.detail!, style: JText.small.copyWith(fontSize: 12)),
              ]),
            ),
            if (widget.selected) const Icon(JIcons.valider, size: 15, color: JColors.rouge),
          ]),
        ),
      ),
    );
  }
}

class JMenuItem {
  const JMenuItem(this.label, this.onTap, {this.icon, this.danger = false});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool danger;
}

class JMenu extends StatelessWidget {
  const JMenu({super.key, required this.items, required this.anchor});
  final List<JMenuItem> items;
  final Widget Function(VoidCallback toggle) anchor;

  @override
  Widget build(BuildContext context) {
    return JPopover(
      width: 220,
      alignRight: true,
      anchorBuilder: (_, toggle, _) => anchor(toggle),
      contentBuilder: (_, close) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: items
            .map((i) => _MenuTile(
                  item: i,
                  onTap: () {
                    close();
                    i.onTap();
                  },
                ))
            .toList(),
      ),
    );
  }
}

class _MenuTile extends StatefulWidget {
  const _MenuTile({required this.item, required this.onTap});
  final JMenuItem item;
  final VoidCallback onTap;

  @override
  State<_MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<_MenuTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.item.danger ? JColors.brique : JColors.encre;
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _hover = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(color: _hover ? JColors.surfaceAlt : Colors.transparent, borderRadius: JRadius.control),
          child: Row(children: [
            if (widget.item.icon != null) ...[Icon(widget.item.icon, size: 15, color: color), const SizedBox(width: 10)],
            Expanded(child: Text(widget.item.label, style: JText.body.copyWith(color: color))),
          ]),
        ),
      ),
    );
  }
}
