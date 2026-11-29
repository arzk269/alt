import 'dart:async';

import 'package:flutter/material.dart';

import 'icons.dart';
import 'tokens.dart';

enum JToastType { info, succes, erreur }

class _ToastData {
  _ToastData({required this.id, required this.message, required this.type, this.actionLabel, this.onAction});
  final int id;
  final String message;
  final JToastType type;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class JToastHost extends StatefulWidget {
  const JToastHost({super.key, required this.child});
  final Widget child;

  static JToastHostState? _state;

  @override
  State<JToastHost> createState() => JToastHostState();
}

class JToastHostState extends State<JToastHost> {
  final _toasts = <_ToastData>[];
  int _next = 0;

  @override
  void initState() {
    super.initState();
    JToastHost._state = this;
  }

  @override
  void dispose() {
    if (JToastHost._state == this) JToastHost._state = null;
    super.dispose();
  }

  void show(String message, {JToastType type = JToastType.info, String? actionLabel, VoidCallback? onAction, Duration? duree}) {
    final t = _ToastData(id: _next++, message: message, type: type, actionLabel: actionLabel, onAction: onAction);
    setState(() {
      _toasts.add(t);
      if (_toasts.length > 3) _toasts.removeAt(0);
    });
    Timer(duree ?? Duration(seconds: actionLabel != null ? 6 : 3), () => _remove(t.id));
  }

  void _remove(int id) {
    if (!mounted) return;
    setState(() => _toasts.removeWhere((t) => t.id == id));
  }

  @override
  Widget build(BuildContext context) {
    final telephone = MediaQuery.sizeOf(context).width < JBreakpoints.tablette;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: telephone ? null : 16,
          bottom: telephone ? 70 : null,
          right: 16,
          left: telephone ? 16 : null,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _toasts.map((t) => _ToastCard(key: ValueKey(t.id), data: t, onClose: () => _remove(t.id))).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({super.key, required this.data, required this.onClose});
  final _ToastData data;
  final VoidCallback onClose;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: JMotion.base)..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final accent = switch (d.type) {
      JToastType.succes => JColors.vert,
      JToastType.erreur => JColors.brique,
      JToastType.info => JColors.encre,
    };
    return FadeTransition(
      opacity: CurvedAnimation(parent: _c, curve: JMotion.curve),
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -0.25), end: Offset.zero).animate(CurvedAnimation(parent: _c, curve: JMotion.curve)),
        child: Material(
          type: MaterialType.transparency,
          child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          constraints: const BoxConstraints(maxWidth: 380, minWidth: 260),
          decoration: BoxDecoration(
            color: JColors.surface,
            borderRadius: JRadius.panel,
            border: Border.all(color: JColors.trait),
            boxShadow: const [BoxShadow(color: Color(0x1A16181D), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3, decoration: BoxDecoration(color: accent, borderRadius: const BorderRadius.horizontal(left: Radius.circular(6)))),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                    child: Row(
                      children: [
                        Expanded(child: Text(d.message, style: JText.body.copyWith(fontSize: 13.5))),
                        if (d.actionLabel != null)
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: JColors.rouge, textStyle: JText.bodyStrong.copyWith(fontSize: 13.5)),
                            onPressed: () {
                              d.onAction?.call();
                              widget.onClose();
                            },
                            child: Text(d.actionLabel!),
                          ),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: widget.onClose,
                            child: const Padding(padding: EdgeInsets.all(8), child: Icon(JIcons.fermer, size: 14, color: JColors.gris)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

void toast(String message, {JToastType type = JToastType.info, String? actionLabel, VoidCallback? onAction}) {
  JToastHost._state?.show(message, type: type, actionLabel: actionLabel, onAction: onAction);
}

void toastSucces(String message, {String? actionLabel, VoidCallback? onAction}) =>
    toast(message, type: JToastType.succes, actionLabel: actionLabel, onAction: onAction);

void toastErreur(String message) => toast(message, type: JToastType.erreur);
