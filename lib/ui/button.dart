import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

enum JButtonVariant { primary, secondary, ghost, danger }

enum JButtonSize { small, medium, large }

class JButton extends StatefulWidget {
  const JButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = JButtonVariant.primary,
    this.size = JButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = false,
    this.tooltip,
  });

  const JButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = JButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = false,
    this.tooltip,
  }) : variant = JButtonVariant.secondary;

  const JButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = JButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = false,
    this.tooltip,
  }) : variant = JButtonVariant.ghost;

  const JButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = JButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = false,
    this.tooltip,
  }) : variant = JButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final JButtonVariant variant;
  final JButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool expand;
  final String? tooltip;

  @override
  State<JButton> createState() => _JButtonState();
}

class _JButtonState extends State<JButton> {
  bool _hover = false;
  bool _pressed = false;
  bool _focus = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  double get _height => switch (widget.size) {
        JButtonSize.small => 30,
        JButtonSize.medium => 36,
        JButtonSize.large => 44,
      };

  double get _fontSize => widget.size == JButtonSize.small ? 13 : 14;

  ({Color bg, Color fg, Color border}) _colors() {
    final v = widget.variant;
    if (!_enabled && !widget.loading) {
      return switch (v) {
        JButtonVariant.primary => (bg: JColors.traitFort, fg: Colors.white, border: JColors.traitFort),
        _ => (bg: Colors.transparent, fg: JColors.grisClair, border: v == JButtonVariant.ghost ? Colors.transparent : JColors.trait),
      };
    }
    switch (v) {
      case JButtonVariant.primary:
        final bg = _pressed ? JColors.rougeFonce : (_hover ? JColors.primaireSurvol : JColors.primaire);
        return (bg: bg, fg: Colors.white, border: bg);
      case JButtonVariant.secondary:
        return (
          bg: _pressed ? JColors.surfaceAlt : (_hover ? JColors.papier : JColors.surface),
          fg: JColors.encre,
          border: _hover ? JColors.traitFort : JColors.trait,
        );
      case JButtonVariant.ghost:
        return (bg: _pressed ? JColors.trait : (_hover ? JColors.surfaceAlt : Colors.transparent), fg: JColors.encre, border: Colors.transparent);
      case JButtonVariant.danger:
        return (
          bg: _pressed ? JColors.briquePale : (_hover ? const Color(0xFFFBF1ED) : JColors.surface),
          fg: JColors.brique,
          border: _hover ? JColors.brique : const Color(0xFFF3C7C2),
        );
    }
  }

  void _activate() {
    if (_enabled) widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final c = _colors();
    final textStyle = TextStyle(fontFamily: JText.sans, fontSize: _fontSize, fontWeight: FontWeight.w500, color: c.fg, height: 1.2);
    final iconSize = widget.size == JButtonSize.small ? 14.0 : 16.0;
    final hPad = widget.size == JButtonSize.small ? 10.0 : (widget.size == JButtonSize.large ? 18.0 : 14.0);

    Widget content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.loading)
          SizedBox(width: iconSize, height: iconSize, child: _Spinner(color: c.fg))
        else if (widget.icon != null)
          Icon(widget.icon, size: iconSize, color: c.fg),
        if (widget.loading || widget.icon != null) const SizedBox(width: 8),
        Flexible(child: Text(widget.label, style: textStyle, overflow: TextOverflow.ellipsis, maxLines: 1)),
        if (widget.trailingIcon != null) ...[
          const SizedBox(width: 6),
          Icon(widget.trailingIcon, size: iconSize, color: c.fg),
        ],
      ],
    );

    Widget button = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate())},
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: _enabled ? _activate : null,
        child: AnimatedContainer(
          duration: JMotion.fast,
          curve: JMotion.curve,
          height: _height,
          constraints: BoxConstraints(minWidth: _height),
          padding: EdgeInsets.symmetric(horizontal: hPad),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: JRadius.control,
            border: Border.all(color: c.border),
            boxShadow: _focus ? const [BoxShadow(color: JColors.focus, spreadRadius: 2, blurRadius: 0)] : null,
          ),
          child: content,
        ),
      ),
    );

    button = Semantics(button: true, enabled: _enabled, label: widget.label, child: ExcludeSemantics(child: button));
    if (widget.tooltip != null) button = Tooltip(message: widget.tooltip!, child: button);
    return button;
  }
}

class JIconButton extends StatefulWidget {
  const JIconButton({super.key, required this.icon, required this.onPressed, required this.tooltip, this.size = 32, this.color, this.danger = false});

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final Color? color;
  final bool danger;

  @override
  State<JIconButton> createState() => _JIconButtonState();
}

class _JIconButtonState extends State<JIconButton> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final fg = !enabled
        ? JColors.grisClair
        : (widget.danger && _hover ? JColors.brique : (widget.color ?? (_hover ? JColors.encre : JColors.graphite)));
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: FocusableActionDetector(
          enabled: enabled,
          mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call())},
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: JMotion.fast,
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: _hover && enabled ? (widget.danger ? JColors.briquePale : JColors.surfaceAlt) : Colors.transparent,
                borderRadius: JRadius.control,
                boxShadow: _focus ? const [BoxShadow(color: JColors.focus, spreadRadius: 2)] : null,
              ),
              alignment: Alignment.center,
              child: Icon(widget.icon, size: 16, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class JLink extends StatefulWidget {
  const JLink({super.key, required this.label, required this.onTap, this.style});

  final String label;
  final VoidCallback onTap;
  final TextStyle? style;

  @override
  State<JLink> createState() => _JLinkState();
}

class _JLinkState extends State<JLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? JText.body).copyWith(color: JColors.encre, fontWeight: FontWeight.w500);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.label, style: style),
            AnimatedContainer(
              duration: JMotion.base,
              curve: JMotion.curve,
              height: 1,
              width: _hover ? _textWidth(widget.label, style) : 0,
              color: JColors.rouge,
            ),
          ],
        ),
      ),
    );
  }

  double _textWidth(String text, TextStyle style) {
    final painter = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
    return painter.width;
  }
}

class _Spinner extends StatefulWidget {
  const _Spinner({required this.color});
  final Color color;

  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _c,
      child: CustomPaint(painter: _ArcPainter(widget.color)),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Offset.zero & size, 0, 4.4, false, p);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.color != color;
}

class JSpinner extends StatelessWidget {
  const JSpinner({super.key, this.size = 18, this.color = JColors.graphite});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: _Spinner(color: color));
}
