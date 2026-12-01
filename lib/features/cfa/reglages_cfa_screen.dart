import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/cfa_repository.dart';
import '../../data/models/cfa.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../settings/reglages_screen.dart';

class ReglagesCfaScreen extends ConsumerWidget {
  const ReglagesCfaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acces = ref.watch(accesCfaProvider);
    final espace = ref.watch(espaceCfaProvider).valueOrNull;
    return JPage(
      maxWidth: 760,
      children: [
        JCartouche(
          titre: 'Réglages',
          reference: acces == null ? 'Compte' : '${acces.role.label} · ${espace?.nom ?? acces.cfaNom}',
          actions: [if (context.estTelephone) JButton.secondary(label: 'Équipe', icon: JIcons.equipe, onPressed: () => context.go('/cfa/equipe'))],
        ),
        if (espace != null && acces != null) ...[
          _Espace(espace: espace, admin: acces.admin),
          const SizedBox(height: 20),
        ],
        const PanneauCompte(),
      ],
    );
  }
}

class _Espace extends ConsumerStatefulWidget {
  const _Espace({required this.espace, required this.admin});
  final EspaceCfa espace;
  final bool admin;

  @override
  ConsumerState<_Espace> createState() => _EspaceState();
}

class _EspaceState extends ConsumerState<_Espace> {
  late final _nom = TextEditingController(text: widget.espace.nom);
  late final _ville = TextEditingController(text: widget.espace.ville);
  bool _envoi = false;

  @override
  void dispose() {
    _nom.dispose();
    _ville.dispose();
    super.dispose();
  }

  Future<void> _maj(Map<String, Object?> champs, String message) async {
    try {
      await ref.read(cfaRepositoryProvider)!.majEspace(widget.espace.id, champs);
      toastSucces(message);
    } catch (_) {
      toastErreur('Modification impossible.');
    }
  }

  Future<void> _enregistrer() async {
    if (_nom.text.trim().length < 2) {
      toastErreur('Indique le nom du CFA.');
      return;
    }
    setState(() => _envoi = true);
    await _maj({'nom': _nom.text.trim(), 'ville': _ville.text.trim()}, 'Espace mis à jour.');
    if (mounted) setState(() => _envoi = false);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.espace;
    final modifie = _nom.text.trim() != e.nom || _ville.text.trim() != e.ville;
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Espace du CFA', sousTitre: widget.admin ? null : 'Seul l\'administrateur du CFA peut modifier ces réglages.'),
        if (widget.admin) ...[
          JTextField(label: 'Nom du CFA', controller: _nom, onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          JTextField(label: 'Ville', controller: _ville, optional: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerRight, child: JButton(label: 'Enregistrer', size: JButtonSize.small, loading: _envoi, onPressed: modifie ? _enregistrer : null)),
          const Divider(height: 32),
        ] else ...[
          JKeyValue(cle: 'Nom', valeur: e.nom),
          if (e.ville.isNotEmpty) JKeyValue(cle: 'Ville', valeur: e.ville),
          const Divider(height: 32),
        ],
        Text('Alerte d\'inactivité', style: JText.label),
        const SizedBox(height: 2),
        Text('Un apprenti apparaît dans « À traiter » quand il n\'a rien fait depuis :', style: JText.small),
        const SizedBox(height: 10),
        IgnorePointer(
          ignoring: !widget.admin,
          child: Opacity(
            opacity: widget.admin ? 1 : 0.6,
            child: JSegmented<int>(
              items: const [(14, '2 semaines'), (21, '3 semaines'), (28, '4 semaines')],
              value: [14, 21, 28].contains(e.seuilInactiviteJours) ? e.seuilInactiviteJours : 21,
              onChanged: (v) => _maj({'seuilInactiviteJours': v}, 'Seuil d\'inactivité modifié.'),
            ),
          ),
        ),
      ]),
    );
  }
}
