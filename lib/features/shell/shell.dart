import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../ui/icons.dart';
import '../../ui/logo.dart';
import '../../ui/photo.dart';
import '../../ui/tokens.dart';

class NavDest {
  const NavDest(this.chemin, this.label, this.icon, {this.badge = 0, this.labelCourt});
  final String chemin;
  final String label;
  final IconData icon;
  final int badge;
  final String? labelCourt;
}

class ActionPrincipale {
  const ActionPrincipale({required this.label, required this.chemin, this.icon = JIcons.nouvelle, this.raccourci});
  final String label;
  final String chemin;
  final IconData icon;
  final String? raccourci;
}

class Identite {
  const Identite({required this.nom, this.detail = '', this.initiales = '', this.photoUrl});
  final String nom;
  final String detail;
  final String initiales;
  final String? photoUrl;
}

/// Cadre commun des espaces connectés : barre latérale (ordinateur), rail (tablette),
/// barre du bas (téléphone).
class ShellJalon extends StatelessWidget {
  const ShellJalon({
    super.key,
    required this.child,
    required this.destinations,
    required this.reglages,
    this.action,
    this.sousTitre,
    this.piedSidebar,
    this.identite,
    this.barreBas,
  });

  final Widget child;
  final List<NavDest> destinations;
  final NavDest reglages;
  final ActionPrincipale? action;
  final String? sousTitre;
  final Widget? piedSidebar;
  final Identite? identite;

  /// Entrées de la barre du bas sur téléphone (4 au plus, l'action principale se place au milieu).
  final List<NavDest>? barreBas;

  String? _actif(String location) {
    String? meilleur;
    for (final d in [...destinations, reglages]) {
      final ok = location == d.chemin || location.startsWith('${d.chemin}/');
      if (ok && (meilleur == null || d.chemin.length > meilleur.length)) meilleur = d.chemin;
    }
    return meilleur;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final actif = _actif(location);
    final taille = context.taille;

    Widget contenu = Focus(autofocus: true, child: child);
    if (action?.raccourci != null) {
      contenu = CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.keyN, alt: true): () => context.go(action!.chemin)},
        child: contenu,
      );
    }

    if (taille == JTaille.telephone) {
      return Scaffold(
        backgroundColor: JColors.papier,
        body: SafeArea(bottom: false, child: contenu),
        bottomNavigationBar: _BarreBas(items: barreBas ?? [...destinations.take(2), ...destinations.skip(2).take(1), reglages], actif: actif, action: action),
      );
    }
    return Scaffold(
      backgroundColor: JColors.papier,
      body: Row(children: [
        taille == JTaille.ordinateur
            ? _Sidebar(destinations: destinations, reglages: reglages, actif: actif, action: action, sousTitre: sousTitre, pied: piedSidebar, identite: identite)
            : _Rail(destinations: destinations, reglages: reglages, actif: actif, action: action),
        const VerticalDivider(width: 1),
        Expanded(child: contenu),
      ]),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.destinations, required this.reglages, required this.actif, this.action, this.sousTitre, this.pied, this.identite});
  final List<NavDest> destinations;
  final NavDest reglages;
  final String? actif;
  final ActionPrincipale? action;
  final String? sousTitre;
  final Widget? pied;
  final Identite? identite;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      color: JColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
      child: _Defilant(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const JalonLogo(),
              if (sousTitre != null) ...[
                const SizedBox(height: 8),
                Text(sousTitre!, style: JText.small.copyWith(fontSize: 12.5, color: JColors.graphite), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
          const SizedBox(height: 24),
          if (action != null) ...[_BoutonAction(action: action!), const SizedBox(height: 18)],
          for (final d in destinations) _NavItem(dest: d, actif: actif == d.chemin),
          const Spacer(),
          if (pied != null) Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 14), child: pied),
          const Divider(),
          const SizedBox(height: 8),
          _NavItem(dest: reglages, actif: actif == reglages.chemin),
          if (identite != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: Row(children: [
                AvatarJalon(initiales: identite!.initiales, url: identite!.photoUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(identite!.nom, style: JText.label, overflow: TextOverflow.ellipsis),
                    if (identite!.detail.isNotEmpty) Text(identite!.detail, style: JText.small.copyWith(fontSize: 12), overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.destinations, required this.reglages, required this.actif, this.action});
  final List<NavDest> destinations;
  final NavDest reglages;
  final String? actif;
  final ActionPrincipale? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      color: JColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: _Defilant(
        child: Column(children: [
          const JalonLogo(compact: true, taille: 32),
          const SizedBox(height: 24),
          if (action != null) ...[
            Tooltip(message: action!.label, child: _RailBouton(icon: action!.icon, actif: false, primaire: true, onTap: () => context.go(action!.chemin))),
            const SizedBox(height: 12),
          ],
          for (final d in destinations)
            Tooltip(message: d.label, child: _RailBouton(icon: d.icon, actif: actif == d.chemin, badge: d.badge, onTap: () => context.go(d.chemin))),
          const Spacer(),
          Tooltip(message: reglages.label, child: _RailBouton(icon: reglages.icon, actif: actif == reglages.chemin, onTap: () => context.go(reglages.chemin))),
        ]),
      ),
    );
  }
}

class _RailBouton extends StatefulWidget {
  const _RailBouton({required this.icon, required this.actif, required this.onTap, this.primaire = false, this.badge = 0});
  final IconData icon;
  final bool actif;
  final bool primaire;
  final int badge;
  final VoidCallback onTap;

  @override
  State<_RailBouton> createState() => _RailBoutonState();
}

class _RailBoutonState extends State<_RailBouton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.primaire ? (_hover ? JColors.primaireSurvol : JColors.primaire) : (widget.actif ? JColors.primairePale : (_hover ? JColors.surfaceAlt : Colors.transparent));
    final fg = widget.primaire ? Colors.white : (widget.actif ? JColors.primaireFonce : JColors.graphite);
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
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            Icon(widget.icon, size: 18, color: fg),
            if (widget.badge > 0) Positioned(top: 6, right: 6, child: _Pastille(widget.badge)),
          ]),
        ),
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.n);
  final int n;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: JColors.danger, borderRadius: BorderRadius.circular(8), border: Border.all(color: JColors.surface, width: 1.5)),
      child: Text(n > 9 ? '9+' : '$n', style: const TextStyle(fontFamily: JText.sans, fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
    );
  }
}

class _BoutonAction extends StatefulWidget {
  const _BoutonAction({required this.action});
  final ActionPrincipale action;

  @override
  State<_BoutonAction> createState() => _BoutonActionState();
}

class _BoutonActionState extends State<_BoutonAction> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.action;
    final bouton = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => context.go(a.chemin),
        child: AnimatedContainer(
          duration: JMotion.fast,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: _hover ? JColors.primaireSurvol : JColors.primaire, borderRadius: JRadius.control),
          child: Row(children: [
            Icon(a.icon, size: 16, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                a.label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: const TextStyle(fontFamily: JText.sans, fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
              ),
            ),
          ]),
        ),
      ),
    );
    if (a.raccourci == null) return bouton;
    return Tooltip(message: 'Raccourci : ${a.raccourci}', waitDuration: const Duration(milliseconds: 600), child: bouton);
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({required this.dest, required this.actif});
  final NavDest dest;
  final bool actif;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.actif ? JColors.primaireFonce : (_hover ? JColors.encre : JColors.graphite);
    void aller() => context.go(widget.dest.chemin);
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => aller())},
      child: GestureDetector(
        onTap: aller,
        child: AnimatedContainer(
          duration: JMotion.fast,
          height: 36,
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: widget.actif ? JColors.primairePale : (_hover ? JColors.surfaceAlt : Colors.transparent),
            borderRadius: JRadius.control,
          ),
          child: Row(children: [
            const SizedBox(width: 2),
            Icon(widget.dest.icon, size: 16, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(widget.dest.label, overflow: TextOverflow.ellipsis, style: JText.body.copyWith(color: fg, fontWeight: widget.actif ? FontWeight.w600 : FontWeight.w500)),
            ),
            if (widget.dest.badge > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(color: JColors.danger, borderRadius: BorderRadius.circular(10)),
                child: Text('${widget.dest.badge}', style: const TextStyle(fontFamily: JText.sans, fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
          ]),
        ),
      ),
    );
  }
}

class _BarreBas extends StatelessWidget {
  const _BarreBas({required this.items, required this.actif, this.action});
  final List<NavDest> items;
  final String? actif;
  final ActionPrincipale? action;

  @override
  Widget build(BuildContext context) {
    Widget item(NavDest d) {
      final sel = actif == d.chemin;
      return Expanded(
        child: Semantics(
          button: true,
          selected: sel,
          label: d.label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.go(d.chemin),
            child: SizedBox(
              height: 58,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Stack(clipBehavior: Clip.none, children: [
                  Icon(d.icon, size: 20, color: sel ? JColors.primaire : JColors.gris),
                  if (d.badge > 0) Positioned(top: -4, right: -8, child: _Pastille(d.badge)),
                ]),
                const SizedBox(height: 4),
                Text(
                  d.labelCourt ?? d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: JText.sans, fontSize: 11, fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? JColors.primaireFonce : JColors.gris),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    final enfants = <Widget>[for (final d in items) item(d)];
    if (action != null) {
      enfants.insert(
        (enfants.length / 2).floor(),
        Expanded(
          child: Semantics(
            button: true,
            label: action!.label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.go(action!.chemin),
              child: SizedBox(
                height: 58,
                child: Center(
                  child: Container(
                    width: 48,
                    height: 40,
                    decoration: BoxDecoration(gradient: JColors.primaireDegrade, borderRadius: BorderRadius.circular(12)),
                    child: Icon(action!.icon, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(color: JColors.surface, border: Border(top: BorderSide(color: JColors.trait))),
      child: SafeArea(
        top: false,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: enfants),
      ),
    );
  }
}

class AvatarJalon extends StatelessWidget {
  const AvatarJalon({super.key, required this.initiales, this.url, this.taille = 30});
  final String initiales;
  final String? url;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(color: JColors.primairePale, borderRadius: BorderRadius.circular(taille / 2)),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: url != null ? imagePhoto(url!, largeur: taille, hauteur: taille, erreur: _initiales) : _initiales(),
    );
  }

  Widget _initiales() => Text(
        initiales.isEmpty ? '?' : initiales,
        style: TextStyle(fontFamily: JText.sans, fontSize: taille * 0.38, color: JColors.primaireFonce, fontWeight: FontWeight.w600),
      );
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
