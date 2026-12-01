import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/telechargement.dart';
import '../../data/cfa_repository.dart';
import '../../data/functions.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/modal.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../../demo/demo.dart';
import '../auth/legal.dart';

class ReglagesScreen extends ConsumerWidget {
  const ReglagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const JPage(
      maxWidth: 760,
      children: [
        JCartouche(titre: 'Réglages', reference: 'Compte, utilisation et données'),
        PanneauCompte(),
        SizedBox(height: 20),
        _MonCfa(),
        SizedBox(height: 20),
        _Utilisation(),
        SizedBox(height: 20),
        _Donnees(),
      ],
    );
  }
}

/// Email, mot de passe et déconnexion. Partagé avec les réglages de l'espace CFA.
class PanneauCompte extends ConsumerStatefulWidget {
  const PanneauCompte({super.key});

  @override
  ConsumerState<PanneauCompte> createState() => _PanneauCompteState();
}

class _PanneauCompteState extends ConsumerState<PanneauCompte> {
  bool _envoiVerif = false;
  bool _envoiMdp = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(utilisateurProvider).valueOrNull;
    final email = modeDemo ? (ref.watch(profilProvider).valueOrNull?.emailCompte ?? '') : (user?.email ?? '');
    final verifie = modeDemo || (user?.emailVerified ?? false);

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Compte'),
        Row(children: [
          Expanded(child: JKeyValue(cle: 'Email', valeur: email)),
          verifie
              ? const JBadge(label: 'Vérifié', fg: JColors.vert, bg: JColors.vertPale, icon: JIcons.valider)
              : const JBadge(label: 'Non vérifié', fg: JColors.ambre, bg: JColors.amberPale),
        ]),
        if (!verifie) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: JButton.secondary(
              label: 'Renvoyer l\'email de vérification',
              size: JButtonSize.small,
              loading: _envoiVerif,
              onPressed: () async {
                setState(() => _envoiVerif = true);
                try {
                  await user?.sendEmailVerification();
                  toastSucces('Email envoyé à $email. Pense à regarder les indésirables.');
                } catch (_) {
                  toastErreur('Envoi impossible pour le moment. Réessaie dans quelques minutes.');
                } finally {
                  if (mounted) setState(() => _envoiVerif = false);
                }
              },
            ),
          ),
        ],
        const Divider(height: 28),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Mot de passe', style: JText.label),
              Text('Un lien de réinitialisation est envoyé à ton adresse.', style: JText.small),
            ]),
          ),
          JButton.secondary(
            label: 'Changer',
            size: JButtonSize.small,
            loading: _envoiMdp,
            onPressed: email.isEmpty
                ? null
                : () async {
                    if (modeDemo) {
                      toast('Démo : aucun email n\'est envoyé.');
                      return;
                    }
                    setState(() => _envoiMdp = true);
                    try {
                      await ref.read(authProvider).sendPasswordResetEmail(email: email);
                      toastSucces('Lien envoyé à $email.');
                    } catch (_) {
                      toastErreur('Envoi impossible pour le moment.');
                    } finally {
                      if (mounted) setState(() => _envoiMdp = false);
                    }
                  },
          ),
        ]),
        const Divider(height: 28),
        Row(children: [
          Expanded(child: Text('Se déconnecter de cet appareil', style: JText.label)),
          JButton.ghost(
            label: 'Déconnexion',
            icon: JIcons.deconnexion,
            size: JButtonSize.small,
            onPressed: () async {
              if (modeDemo) {
                demoConnecte.value = false;
                if (context.mounted) context.go('/connexion');
                return;
              }
              await ref.read(authProvider).signOut();
              if (context.mounted) context.go('/connexion');
            },
          ),
        ]),
      ]),
    );
  }
}

class _Utilisation extends ConsumerWidget {
  const _Utilisation();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(usageProvider).valueOrNull;
    final maintenant = DateTime.now();
    final debutMoisSuivant = DateTime(maintenant.year, maintenant.month + 1);

    Widget ligne(String libelle, int valeur, int limite) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(libelle, style: JText.label)),
              Text('$valeur / $limite', style: JText.monoValue.copyWith(color: valeur >= limite ? JColors.danger : JColors.encre)),
            ]),
            const SizedBox(height: 6),
            JJalonBar(valeur: limite == 0 ? 0 : (valeur / limite).clamp(0, 1), segments: 15, hauteur: 6),
          ]),
        );

    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JPanelHeader(titre: 'Utilisation ce mois-ci', sousTitre: 'Compteurs remis à zéro le ${dateLongue(debutMoisSuivant)}.'),
        if (u == null)
          const JSkeleton(height: 40)
        else ...[
          ligne('Analyses d\'offres', u.analyses, u.limite),
          ligne('CV et lettres générés', u.generations, u.limite),
        ],
      ]),
    );
  }
}

class _Donnees extends ConsumerStatefulWidget {
  const _Donnees();

  @override
  ConsumerState<_Donnees> createState() => _DonneesState();
}

class _DonneesState extends ConsumerState<_Donnees> {
  bool _export = false;

  Future<void> _exporter() async {
    final repo = ref.read(repositoryProvider);
    if (repo == null) return;
    setState(() => _export = true);
    try {
      final export = await repo.exporter();
      final octets = Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(export)));
      telechargerFichier(octets, 'jalon-export-${DateTime.now().toIso8601String().substring(0, 10)}.json', 'application/json');
    } catch (_) {
      toastErreur('Export impossible. Vérifie ta connexion et réessaie.');
    } finally {
      if (mounted) setState(() => _export = false);
    }
  }

  Future<void> _supprimer() async {
    final confirmation = TextEditingController();
    var enCours = false;
    await showJModal<void>(
      context: context,
      titre: 'Supprimer mon compte',
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
          'Ton profil, tes candidatures, tes CV, tes lettres et ta photo seront effacés définitivement. Cette action ne peut pas être annulée. Pense à exporter tes données avant.',
          style: JText.body.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 16),
        JTextField(label: 'Écris SUPPRIMER pour confirmer', controller: confirmation, autofocus: true, textCapitalization: TextCapitalization.characters),
      ]),
      actions: (ctx) => [
        JButton.secondary(label: 'Annuler', onPressed: () => Navigator.of(ctx).pop()),
        StatefulBuilder(
          builder: (ctx, set) => ListenableBuilder(
            listenable: confirmation,
            builder: (ctx, _) => JButton.danger(
              label: 'Supprimer définitivement',
              loading: enCours,
              onPressed: confirmation.text.trim().toUpperCase() != 'SUPPRIMER' || enCours
                  ? null
                  : () async {
                      set(() => enCours = true);
                      try {
                        await ref.read(functionsProvider).supprimerCompte();
                        await ref.read(authProvider).signOut();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        toast('Compte supprimé. Merci d\'avoir utilisé Jalon.');
                        if (mounted) context.go('/connexion');
                      } catch (e) {
                        set(() => enCours = false);
                        toastErreur(messageErreur(e));
                      }
                    },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Données personnelles'),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Exporter mes données', style: JText.label),
              Text('Un fichier JSON avec ton profil, tes candidatures et tes documents.', style: JText.small),
            ]),
          ),
          JButton.secondary(label: 'Exporter', icon: JIcons.export, size: JButtonSize.small, loading: _export, onPressed: _exporter),
        ]),
        const Divider(height: 28),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Politique de confidentialité', style: JText.label),
              Text('Ce que Jalon stocke, pourquoi, et combien de temps.', style: JText.small),
            ]),
          ),
          JButton.ghost(label: 'Lire', size: JButtonSize.small, onPressed: () => afficherConfidentialite(context)),
        ]),
        const Divider(height: 28),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Supprimer mon compte', style: JText.label.copyWith(color: JColors.danger)),
              Text('Efface tout, définitivement.', style: JText.small),
            ]),
          ),
          JButton.danger(label: 'Supprimer', size: JButtonSize.small, onPressed: _supprimer),
        ]),
      ]),
    );
  }
}

class _MonCfa extends ConsumerStatefulWidget {
  const _MonCfa();

  @override
  ConsumerState<_MonCfa> createState() => _MonCfaState();
}

class _MonCfaState extends ConsumerState<_MonCfa> {
  final _code = TextEditingController();
  bool _envoi = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _rejoindre() {
    final code = _code.text.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (code.length < 6) {
      toastErreur('Le code d\'invitation fait 8 caractères.');
      return;
    }
    context.go('/rejoindre/$code');
  }

  Future<void> _retirer(String cfaNom) async {
    final ok = await confirmer(
      context,
      titre: 'Retirer ton accord ?',
      message: '$cfaNom ne verra plus tes candidatures et vos échanges seront effacés. Tes candidatures restent dans ton espace. Tu pourras rejoindre ton CFA de nouveau avec son lien.',
      confirmer: 'Retirer mon accord',
      danger: true,
    );
    if (!ok) return;
    setState(() => _envoi = true);
    try {
      await ref.read(functionsProvider).quitterCfa();
      toastSucces('Ton suivi n\'est plus partagé avec $cfaNom.');
    } catch (e) {
      toastErreur(messageErreur(e));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(rattachementProvider);
    return JPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const JPanelHeader(titre: 'Mon CFA'),
        if (r != null) ...[
          JKeyValue(cle: 'CFA', valeur: r.cfaNom),
          if (r.promoNom.isNotEmpty) JKeyValue(cle: 'Promo', valeur: r.promoNom),
          if (r.rejointLe != null) JKeyValue(cle: 'Depuis le', valeur: dateCourte(r.rejointLe!)),
          const SizedBox(height: 10),
          Text(
            'Ton CFA voit tes candidatures (entreprise, poste, statut, dates), le CV et la lettre envoyés, et tes coordonnées. Il ne voit jamais tes notes personnelles.',
            style: JText.small.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: JButton.secondary(label: 'Retirer mon accord', size: JButtonSize.small, loading: _envoi, onPressed: () => _retirer(r.cfaNom)),
          ),
        ] else ...[
          Text('Ton CFA utilise Jalon ? Saisis le code qu\'il t\'a donné pour partager ton suivi avec ton chargé de relations entreprises.', style: JText.small.copyWith(fontSize: 13.5)),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: JTextField(controller: _code, hint: 'Code d\'invitation', textCapitalization: TextCapitalization.characters, onSubmitted: (_) => _rejoindre())),
            const SizedBox(width: 10),
            JButton.secondary(label: 'Rejoindre', onPressed: _rejoindre),
          ]),
        ],
      ]),
    );
  }
}
