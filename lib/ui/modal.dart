import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'button.dart';
import 'icons.dart';
import 'tokens.dart';

Future<T?> showJModal<T>({
  required BuildContext context,
  required String titre,
  String? sousTitre,
  required Widget Function(BuildContext context) builder,
  List<Widget> Function(BuildContext context)? actions,
  double largeur = 560,
}) {
  final telephone = context.estTelephone;
  if (telephone) {
    return Navigator.of(context, rootNavigator: true).push<T>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => _ModalPleinEcran(titre: titre, sousTitre: sousTitre, builder: builder, actions: actions),
    ));
  }
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: const Color(0x5916181D),
    transitionDuration: JMotion.base,
    pageBuilder: (ctx, _, _) => _ModalCentre(titre: titre, sousTitre: sousTitre, builder: builder, actions: actions, largeur: largeur),
    transitionBuilder: (ctx, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: JMotion.curve),
      child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(CurvedAnimation(parent: anim, curve: JMotion.curve)), child: child),
    ),
  );
}

class _ModalCentre extends StatelessWidget {
  const _ModalCentre({required this.titre, required this.builder, this.sousTitre, this.actions, required this.largeur});
  final String titre;
  final String? sousTitre;
  final Widget Function(BuildContext) builder;
  final List<Widget> Function(BuildContext)? actions;
  final double largeur;

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: Focus(
        autofocus: true,
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              width: largeur,
              constraints: BoxConstraints(maxHeight: h * 0.88, maxWidth: MediaQuery.sizeOf(context).width - 48),
              decoration: BoxDecoration(
                color: JColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: JColors.trait),
                boxShadow: const [BoxShadow(color: Color(0x2916181D), blurRadius: 32, offset: Offset(0, 12))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _EnteteModal(titre: titre, sousTitre: sousTitre),
                  Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), child: builder(context))),
                  if (actions != null)
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      decoration: const BoxDecoration(border: Border(top: BorderSide(color: JColors.trait))),
                      child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions!(context)),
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

class _EnteteModal extends StatelessWidget {
  const _EnteteModal({required this.titre, this.sousTitre});
  final String titre;
  final String? sousTitre;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: JColors.trait))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: JText.h3.copyWith(fontSize: 16)),
            if (sousTitre != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(sousTitre!, style: JText.small)),
          ]),
        ),
        JIconButton(icon: JIcons.fermer, tooltip: 'Fermer (Échap)', onPressed: () => Navigator.of(context).maybePop()),
      ]),
    );
  }
}

class _ModalPleinEcran extends StatelessWidget {
  const _ModalPleinEcran({required this.titre, required this.builder, this.sousTitre, this.actions});
  final String titre;
  final String? sousTitre;
  final Widget Function(BuildContext) builder;
  final List<Widget> Function(BuildContext)? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JColors.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _EnteteModal(titre: titre, sousTitre: sousTitre),
            Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), child: builder(context))),
            if (actions != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: JColors.trait))),
                child: SafeArea(
                  top: false,
                  child: Builder(builder: (context) {
                    final liste = actions!(context);
                    return Row(children: [
                      for (final (i, a) in liste.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        i == liste.length - 1 ? Expanded(child: a) : a,
                      ],
                    ]);
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmer(
  BuildContext context, {
  required String titre,
  required String message,
  String confirmer = 'Confirmer',
  bool danger = false,
}) async {
  final r = await showJModal<bool>(
    context: context,
    titre: titre,
    largeur: 440,
    builder: (_) => Text(message, style: JText.body),
    actions: (ctx) => [
      JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop(false)),
      danger
          ? JButton.danger(label: confirmer, onPressed: () => Navigator.of(ctx).pop(true))
          : JButton(label: confirmer, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  return r ?? false;
}

/// Panneau latéral : glisse depuis la droite sur grand écran, plein écran sur téléphone.
Future<T?> ouvrirPanneau<T>({
  required BuildContext context,
  required String titre,
  String? sousTitre,
  required Widget Function(BuildContext context) builder,
  List<Widget> Function(BuildContext context)? actions,
  double largeur = 500,
}) {
  if (context.estTelephone) {
    return Navigator.of(context, rootNavigator: true).push<T>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => _ModalPleinEcran(titre: titre, sousTitre: sousTitre, builder: builder, actions: actions),
    ));
  }
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: const Color(0x4014152B),
    transitionDuration: JMotion.base,
    pageBuilder: (ctx, _, _) => Align(
      alignment: Alignment.centerRight,
      child: _Panneau(titre: titre, sousTitre: sousTitre, builder: builder, actions: actions, largeur: largeur),
    ),
    transitionBuilder: (ctx, anim, _, child) => SlideTransition(
      position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(CurvedAnimation(parent: anim, curve: JMotion.curve)),
      child: FadeTransition(opacity: anim, child: child),
    ),
  );
}

class _Panneau extends StatelessWidget {
  const _Panneau({required this.titre, required this.builder, required this.largeur, this.sousTitre, this.actions});
  final String titre;
  final String? sousTitre;
  final Widget Function(BuildContext) builder;
  final List<Widget> Function(BuildContext)? actions;
  final double largeur;

  @override
  Widget build(BuildContext context) {
    final l = largeur.clamp(320.0, MediaQuery.sizeOf(context).width - 40);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: Focus(
        autofocus: true,
        child: Material(
          color: JColors.surface,
          elevation: 0,
          child: Container(
            width: l,
            height: double.infinity,
            decoration: const BoxDecoration(color: JColors.surface, border: Border(left: BorderSide(color: JColors.trait)), boxShadow: [BoxShadow(color: Color(0x2414152B), blurRadius: 40)]),
            child: SafeArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 14, 14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(titre, style: JText.h2),
                        if (sousTitre != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sousTitre!, style: JText.small.copyWith(fontSize: 13.5))),
                      ]),
                    ),
                    JIconButton(icon: JIcons.fermer, tooltip: 'Fermer', onPressed: () => Navigator.of(context).pop()),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 18, 24, 24), child: builder(context))),
                if (actions != null) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                    child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions!(context)),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
