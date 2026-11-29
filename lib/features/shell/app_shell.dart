import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repository.dart';
import '../../ui/icons.dart';
import '../../ui/tokens.dart';

class _Dest {
  const _Dest(this.chemin, this.label, this.icon);
  final String chemin;
  final String label;
  final IconData icon;
}

const _destinations = [
  _Dest('/accueil', 'Accueil', JIcons.accueil),
  _Dest('/candidatures', 'Candidatures', JIcons.suivi),
  _Dest('/profil', 'Profil', JIcons.profil),
  _Dest('/cv', 'CV général', JIcons.fichier),
];

int _indexActif(String location) {
  if (location.startsWith('/candidatures')) return 1;
  if (location.startsWith('/profil')) return 2;
  if (location.startsWith('/cv')) return 3;
  if (location.startsWith('/reglages')) return 4;
  return 0;
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final actif = _indexActif(location);
    final taille = context.taille;

    final contenu = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, alt: true): () => context.go('/candidatures/nouvelle'),
      },
      child: Focus(autofocus: true, child: child),
    );

    if (taille == JTaille.telephone) {
      return Scaffold(
        backgroundColor: JColors.papier,
        body: SafeArea(bottom: false, child: contenu),
        bottomNavigationBar: _BarreBas(actif: actif),
      );
    }
    return Scaffold(
      backgroundColor: JColors.papier,
      body: Row(children: [
        taille == JTaille.ordinateur ? _Sidebar(actif: actif) : _Rail(actif: actif),
        const VerticalDivider(width: 1),
        Expanded(child: contenu),
      ]),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final marque = SizedBox(
      width: 7,
      height: 22,
      child: Column(children: List.generate(5, (i) => Expanded(child: Container(color: i.isEven ? JColors.rouge : JColors.encre)))),
    );
    if (compact) return marque;
    return Row(children: [
      marque,
      const SizedBox(width: 10),
      const Text('Jalon', style: TextStyle(fontFamily: JText.sans, fontSize: 18, fontWeight: FontWeight.w600, color: JColors.encre)),
    ]);
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.actif});
  final int actif;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider).valueOrNull;
    final usage = ref.watch(usageProvider).valueOrNull;
    return Container(
      width: 236,
      color: JColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
      child: _Defilant(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: _Logo()),
          const SizedBox(height: 26),
          _BoutonNouvelle(onTap: () => context.go('/candidatures/nouvelle')),
          const SizedBox(height: 18),
          for (var i = 0; i < _destinations.length; i++)
            _NavItem(dest: _destinations[i], actif: actif == i, onTap: () => context.go(_destinations[i].chemin)),
          const Spacer(),
          if (usage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ANALYSES CE MOIS', style: JText.monoLabel.copyWith(fontSize: 10.5)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: JRadius.small,
                  child: LinearProgressIndicator(
                    value: usage.limite == 0 ? 0 : (usage.analyses / usage.limite).clamp(0, 1).toDouble(),
                    minHeight: 4,
                    backgroundColor: JColors.surfaceAlt,
                    color: JColors.encre,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${usage.analyses} / ${usage.limite}', style: JText.monoSmall),
              ]),
            ),
          const Divider(),
          const SizedBox(height: 8),
          _NavItem(dest: const _Dest('/reglages', 'Réglages', JIcons.reglages), actif: actif == 4, onTap: () => context.go('/reglages')),
          if (profil != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: Row(children: [
                _Avatar(initiales: profil.initiales, url: profil.photoUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(profil.nomComplet.isEmpty ? 'Mon compte' : profil.nomComplet, style: JText.label, overflow: TextOverflow.ellipsis),
                    Text(profil.emailCompte, style: JText.small.copyWith(fontSize: 12), overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ]),
            ),
        ],
      ),
    ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.actif});
  final int actif;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      color: JColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: _Defilant(
        child: Column(children: [
        const _Logo(compact: true),
        const SizedBox(height: 24),
        Tooltip(
          message: 'Nouvelle candidature',
          child: _RailBouton(icon: JIcons.nouvelle, actif: false, primaire: true, onTap: () => context.go('/candidatures/nouvelle')),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _destinations.length; i++)
          Tooltip(message: _destinations[i].label, child: _RailBouton(icon: _destinations[i].icon, actif: actif == i, onTap: () => context.go(_destinations[i].chemin))),
        const Spacer(),
        Tooltip(message: 'Réglages', child: _RailBouton(icon: JIcons.reglages, actif: actif == 4, onTap: () => context.go('/reglages'))),
      ]),
      ),
    );
  }
}

class _RailBouton extends StatefulWidget {
  const _RailBouton({required this.icon, required this.actif, required this.onTap, this.primaire = false});
  final IconData icon;
  final bool actif;
  final bool primaire;
  final VoidCallback onTap;

  @override
  State<_RailBouton> createState() => _RailBoutonState();
}

class _RailBoutonState extends State<_RailBouton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.primaire ? JColors.rouge : (widget.actif ? JColors.surfaceAlt : (_hover ? JColors.papier : Colors.transparent));
    final fg = widget.primaire ? Colors.white : (widget.actif ? JColors.encre : JColors.graphite);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 44,
          height: 44,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(color: bg, borderRadius: JRadius.control),
          child: Icon(widget.icon, size: 18, color: fg),
        ),
      ),
    );
  }
}

class _BoutonNouvelle extends StatefulWidget {
  const _BoutonNouvelle({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_BoutonNouvelle> createState() => _BoutonNouvelleState();
}

class _BoutonNouvelleState extends State<_BoutonNouvelle> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Raccourci : Alt + N',
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: JMotion.fast,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: _hover ? const Color(0xFFA0221B) : JColors.rouge, borderRadius: JRadius.control),
          child: Row(children: [
            const Icon(JIcons.nouvelle, size: 16, color: Colors.white),
            const SizedBox(width: 8),
            const Expanded(child: Text('Nouvelle candidature', maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(fontFamily: JText.sans, fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white))),
          ]),
        ),
      ),
    ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({required this.dest, required this.actif, required this.onTap});
  final _Dest dest;
  final bool actif;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.actif ? JColors.encre : (_hover ? JColors.encre : JColors.graphite);
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: JMotion.fast,
          height: 36,
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: widget.actif ? JColors.surfaceAlt : (_hover ? JColors.papier : Colors.transparent),
            borderRadius: JRadius.control,
          ),
          child: Row(children: [
            Container(width: 2, height: 16, color: widget.actif ? JColors.rouge : Colors.transparent),
            const SizedBox(width: 8),
            Icon(widget.dest.icon, size: 16, color: fg),
            const SizedBox(width: 10),
            Text(widget.dest.label, style: JText.body.copyWith(color: fg, fontWeight: widget.actif ? FontWeight.w600 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

class _BarreBas extends StatelessWidget {
  const _BarreBas({required this.actif});
  final int actif;

  @override
  Widget build(BuildContext context) {
    Widget item(int i, String chemin, String label, IconData icon) {
      final sel = actif == i;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.go(chemin),
          child: SizedBox(
            height: 56,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 20, color: sel ? JColors.encre : JColors.gris),
              const SizedBox(height: 3),
              Text(label, style: TextStyle(fontFamily: JText.sans, fontSize: 11, fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? JColors.encre : JColors.gris)),
              const SizedBox(height: 2),
              Container(width: 16, height: 2, color: sel ? JColors.rouge : Colors.transparent),
            ]),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(color: JColors.surface, border: Border(top: BorderSide(color: JColors.trait))),
      child: SafeArea(
        top: false,
        child: Row(mainAxisSize: MainAxisSize.max, crossAxisAlignment: CrossAxisAlignment.start, children: [
          item(0, '/accueil', 'Accueil', JIcons.accueil),
          item(1, '/candidatures', 'Suivi', JIcons.suivi),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.go('/candidatures/nouvelle'),
              child: SizedBox(
                height: 56,
                child: Center(
                  child: Container(
                  width: 48,
                  height: 40,
                  decoration: BoxDecoration(color: JColors.rouge, borderRadius: JRadius.control),
                    child: const Icon(JIcons.nouvelle, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ),
          ),
          item(2, '/profil', 'Profil', JIcons.profil),
          item(4, '/reglages', 'Réglages', JIcons.reglages),
        ]),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initiales, this.url});
  final String initiales;
  final String? url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(color: JColors.encre, borderRadius: JRadius.control),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: url != null
          ? Image.network(url!, width: 30, height: 30, fit: BoxFit.cover, errorBuilder: (_, _, _) => _initiales())
          : _initiales(),
    );
  }

  Widget _initiales() => Text(initiales, style: const TextStyle(fontFamily: JText.mono, fontSize: 11, color: Colors.white, fontWeight: FontWeight.w500));
}

/// Colonne qui garde ses espaces flexibles quand il y a de la place
/// et défile quand la fenêtre est trop basse (téléphone en paysage).
class _Defilant extends StatelessWidget {
  const _Defilant({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}
