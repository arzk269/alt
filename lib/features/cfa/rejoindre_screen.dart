import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session.dart';
import '../../data/functions.dart';
import '../../data/models/cfa.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../auth/auth_screens.dart';

/// Ouverture d'un lien d'invitation : aperçu, accord explicite de l'apprenti, puis rattachement.
class RejoindreScreen extends ConsumerStatefulWidget {
  const RejoindreScreen({super.key, required this.code});
  final String code;

  @override
  ConsumerState<RejoindreScreen> createState() => _RejoindreScreenState();
}

class _RejoindreScreenState extends ConsumerState<RejoindreScreen> {
  late Future<ApercuInvitation> _apercu = _charger();
  bool _accord = false;
  bool _envoi = false;
  String? _erreur;

  Future<ApercuInvitation> _charger() => ref.read(functionsProvider).apercuInvitation(widget.code);

  @override
  void didUpdateWidget(RejoindreScreen old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code) _apercu = _charger();
  }

  void _quitter() {
    codeInvitationEnAttente.definir(null);
    context.go('/');
  }

  Future<void> _rejoindre(ApercuInvitation a) async {
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await ref.read(functionsProvider).rejoindreCfa(widget.code, consentement: !a.pourEquipe && _accord);
      codeInvitationEnAttente.definir(null);
      toastSucces(a.pourEquipe ? 'Bienvenue dans l\'équipe de ${a.cfaNom}.' : 'Tu es rattaché à ${a.cfaNom}.');
      if (mounted) context.go(a.pourEquipe ? '/cfa' : '/mon-cfa');
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = messageErreur(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ApercuInvitation>(
      future: _apercu,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const CadreAuth(titre: 'Invitation', sousTitre: 'Vérification du lien…', children: [SizedBox(height: 60, child: Center(child: JSpinner()))]);
        }
        if (snap.hasError) {
          return CadreAuth(
            titre: 'Invitation non valable',
            sousTitre: 'Ce lien ne fonctionne pas ou plus.',
            children: [
              MessageErreurAuth(messageErreur(snap.error!)),
              const SizedBox(height: 20),
              JButton.secondary(label: 'Continuer sans rejoindre', expand: true, onPressed: _quitter),
            ],
          );
        }
        final a = snap.data!;
        return a.pourEquipe ? _equipe(a) : _apprenti(a);
      },
    );
  }

  Widget _equipe(ApercuInvitation a) {
    final role = (a.role ?? RoleCfa.charge).label.toLowerCase();
    return CadreAuth(
      titre: 'Rejoindre ${a.cfaNom}',
      sousTitre: 'Tu es invité dans l\'équipe en tant que $role.',
      children: [
        _Encart(
          icon: JIcons.equipe,
          lignes: const [
            'Tu suivras l\'avancement des apprentis qui ont donné leur accord.',
            'Tu pourras échanger avec eux, publier des annonces et partager des offres.',
          ],
        ),
        if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
        const SizedBox(height: 20),
        JButton(label: 'Rejoindre l\'équipe', size: JButtonSize.large, expand: true, loading: _envoi, onPressed: () => _rejoindre(a)),
        const SizedBox(height: 10),
        JButton.ghost(label: 'Pas maintenant', expand: true, onPressed: _quitter),
      ],
    );
  }

  Widget _apprenti(ApercuInvitation a) {
    return CadreAuth(
      titre: '${a.cfaNom} t\'invite',
      sousTitre: a.promoNom.isEmpty ? 'Ton CFA veut t\'accompagner dans ta recherche.' : 'Promo ${a.promoNom}',
      children: [
        _Encart(
          icon: JIcons.oeil,
          titre: 'Ce que ton CFA verra',
          lignes: const [
            'Tes candidatures : entreprise, poste, statut et dates.',
            'Le CV et la lettre que tu as envoyés.',
            'Ton nom, ton email, ton téléphone et ta ville.',
          ],
        ),
        const SizedBox(height: 10),
        _Encart(
          icon: JIcons.bouclier,
          titre: 'Ce qu\'il ne verra jamais',
          fond: JColors.surfaceAlt,
          couleur: JColors.graphite,
          lignes: const [
            'Tes notes personnelles sur les candidatures.',
            'Ton profil complet et tes brouillons.',
          ],
        ),
        const SizedBox(height: 16),
        JCheckbox(
          value: _accord,
          onChanged: (v) => setState(() => _accord = v),
          label: 'J\'accepte de partager le suivi de ma recherche avec ${a.cfaNom}.',
          detail: 'Tu peux retirer ton accord à tout moment dans tes réglages.',
        ),
        if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
        const SizedBox(height: 20),
        JButton(label: 'Rejoindre mon CFA', size: JButtonSize.large, expand: true, loading: _envoi, onPressed: _accord ? () => _rejoindre(a) : null),
        const SizedBox(height: 10),
        JButton.ghost(label: 'Refuser', expand: true, onPressed: _quitter),
      ],
    );
  }
}

class _Encart extends StatelessWidget {
  const _Encart({required this.icon, required this.lignes, this.titre, this.fond = JColors.primairePale, this.couleur = JColors.primaireFonce});
  final IconData icon;
  final String? titre;
  final List<String> lignes;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: fond, borderRadius: JRadius.panel),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: couleur),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (titre != null) ...[Text(titre!, style: JText.label.copyWith(color: couleur)), const SizedBox(height: 4)],
            for (final l in lignes)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('- $l', style: JText.body.copyWith(fontSize: 13.5)),
              ),
          ]),
        ),
      ]),
    );
  }
}
