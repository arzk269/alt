import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/functions.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/tokens.dart';
import '../auth/auth_screens.dart';

/// Premier écran d'un compte « équipe CFA » : créer l'espace du CFA ou rejoindre celui d'un collègue.
class CreerEspaceScreen extends ConsumerStatefulWidget {
  const CreerEspaceScreen({super.key});

  @override
  ConsumerState<CreerEspaceScreen> createState() => _CreerEspaceScreenState();
}

class _CreerEspaceScreenState extends ConsumerState<CreerEspaceScreen> {
  final _nom = TextEditingController();
  final _ville = TextEditingController();
  final _code = TextEditingController();
  bool _avecCode = false;
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _nom.dispose();
    _ville.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _creer() async {
    if (_nom.text.trim().length < 2) {
      setState(() => _erreur = 'Indique le nom du CFA.');
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await ref.read(functionsProvider).creerEspaceCfa(nom: _nom.text.trim(), ville: _ville.text.trim());
      if (mounted) context.go('/cfa');
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = messageErreur(e);
        });
      }
    }
  }

  void _rejoindre() {
    final code = _code.text.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (code.length < 6) {
      setState(() => _erreur = 'Le code fait 8 caractères.');
      return;
    }
    context.go('/rejoindre/$code');
  }

  Future<void> _etudiant() async {
    await ref.read(repositoryProvider)?.majProfil({'typeCompte': 'etudiant'});
  }

  @override
  Widget build(BuildContext context) {
    final prenom = ref.watch(profilProvider).valueOrNull?.prenom ?? '';
    return CadreAuth(
      titre: _avecCode ? 'Rejoindre l\'équipe de ton CFA' : 'Crée l\'espace de ton CFA',
      sousTitre: _avecCode
          ? 'Colle le code reçu de ton collègue, ou ouvre directement le lien qu\'il t\'a envoyé.'
          : '${prenom.isEmpty ? '' : '$prenom, '}tu pourras ensuite créer tes promos, inviter tes apprentis et tes collègues.',
      children: [
        if (_avecCode) ...[
          JTextField(
            label: 'Code d\'invitation',
            controller: _code,
            autofocus: true,
            hint: 'ABCD2345',
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _rejoindre(),
          ),
          if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
          const SizedBox(height: 20),
          JButton(label: 'Continuer', size: JButtonSize.large, expand: true, onPressed: _rejoindre),
        ] else ...[
          JTextField(label: 'Nom du CFA', controller: _nom, autofocus: true, hint: 'CFA Industrie Île-de-France', textCapitalization: TextCapitalization.words),
          const SizedBox(height: 14),
          JTextField(label: 'Ville', controller: _ville, optional: true, hint: 'Trappes', textCapitalization: TextCapitalization.words, onSubmitted: (_) => _creer()),
          if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
          const SizedBox(height: 20),
          JButton(label: 'Créer l\'espace', size: JButtonSize.large, expand: true, loading: _envoi, onPressed: _creer),
          const SizedBox(height: 10),
          Text('Tu seras administrateur du CFA. Tu pourras inviter d\'autres administrateurs et des chargés de relations entreprises.', style: JText.small.copyWith(fontSize: 12.5)),
        ],
        const SizedBox(height: 24),
        Center(
          child: JLink(
            label: _avecCode ? 'Je crée l\'espace de mon CFA' : 'J\'ai un code d\'invitation',
            onTap: () => setState(() {
              _avecCode = !_avecCode;
              _erreur = null;
            }),
          ),
        ),
        const SizedBox(height: 12),
        Center(child: JLink(label: 'Je cherche une alternance ou un stage', onTap: _etudiant, style: JText.small.copyWith(fontSize: 13))),
        const SizedBox(height: 12),
        Center(
          child: JLink(
            label: 'Se déconnecter',
            style: JText.small.copyWith(fontSize: 13),
            onTap: () async {
              await ref.read(authProvider).signOut();
              if (context.mounted) context.go('/connexion');
            },
          ),
        ),
      ],
    );
  }
}
