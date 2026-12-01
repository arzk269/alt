import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session.dart';
import '../../data/repository.dart';
import '../../demo/demo.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/layout.dart';
import '../../ui/logo.dart';
import '../../ui/tokens.dart';
import '../../ui/toast.dart';
import 'legal.dart';

String messageAuth(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'Cette adresse email n\'est pas valide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Email ou mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Un compte existe déjà avec cet email. Connecte-toi plutôt.';
      case 'weak-password':
        return 'Mot de passe trop faible : au moins 8 caractères.';
      case 'too-many-requests':
        return 'Trop de tentatives. Patiente quelques minutes.';
      case 'network-request-failed':
        return 'Connexion internet indisponible.';
    }
  }
  return 'Une erreur est survenue. Réessaie.';
}

List<({String regle, bool ok})> reglesMotDePasse(String m) => [
      (regle: '10 caractères minimum', ok: m.length >= 10),
      (regle: 'Une majuscule et une minuscule', ok: RegExp(r'[A-ZÀ-Ý]').hasMatch(m) && RegExp(r'[a-zà-ÿ]').hasMatch(m)),
      (regle: 'Un chiffre', ok: RegExp(r'\d').hasMatch(m)),
      (regle: 'Un caractère spécial', ok: RegExp(r'[^A-Za-zÀ-ÿ0-9]').hasMatch(m)),
    ];

class _ReglesMdp extends StatelessWidget {
  const _ReglesMdp({required this.mdp});
  final String mdp;

  @override
  Widget build(BuildContext context) {
    final regles = reglesMotDePasse(mdp);
    final ok = regles.where((r) => r.ok).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: AnimatedContainer(
              duration: JMotion.base,
              height: 4,
              margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: i < ok ? (ok <= 2 ? JColors.ambre : (ok == 3 ? JColors.primaire : JColors.vert)) : JColors.trait,
              ),
            ),
          ),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 14, runSpacing: 4, children: [
        for (final r in regles)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(r.ok ? JIcons.valider : JIcons.point, size: 13, color: r.ok ? JColors.vert : JColors.grisClair),
            const SizedBox(width: 4),
            Text(r.regle, style: JText.small.copyWith(fontSize: 12.5, color: r.ok ? JColors.vert : JColors.gris)),
          ]),
      ]),
    ]);
  }
}

bool emailValide(String s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(s.trim());

class CadreAuth extends StatelessWidget {
  const CadreAuth({super.key, required this.titre, required this.sousTitre, required this.children});
  final String titre;
  final String sousTitre;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ordinateur = context.estOrdinateur;
    final formulaire = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const JalonLogo(),
                const SizedBox(height: 40),
                Text(titre, style: JText.h1),
                const SizedBox(height: 6),
                Text(sousTitre, style: JText.small.copyWith(fontSize: 14)),
                const SizedBox(height: 28),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: JColors.papier,
      body: ordinateur
          ? Row(children: [
              Expanded(flex: 5, child: formulaire),
              const Expanded(flex: 6, child: _PanneauVitrine()),
            ])
          : SafeArea(child: formulaire),
    );
  }
}

class _PanneauVitrine extends StatelessWidget {
  const _PanneauVitrine();

  @override
  Widget build(BuildContext context) {
    const blanc = Color(0xFFFFFFFF);
    Widget point(IconData icone, String titre, String texte) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: blanc.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(icone, size: 17, color: blanc),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titre, style: JText.bodyStrong.copyWith(color: blanc, fontSize: 15)),
                const SizedBox(height: 2),
                Text(texte, style: JText.body.copyWith(color: blanc.withValues(alpha: 0.78), fontSize: 14)),
              ]),
            ),
          ]),
        );

    return Container(
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF4F46E5), Color(0xFF6D5AE6), Color(0xFF8B5CF6)]),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(children: [
          Positioned(right: -120, top: -120, child: _Halo(taille: 380, alpha: 0.10)),
          Positioned(left: -80, bottom: -140, child: _Halo(taille: 320, alpha: 0.08)),
          Padding(
            padding: const EdgeInsets.fromLTRB(52, 56, 52, 48),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text('Ta recherche d\'alternance, enfin sous contrôle.', style: JText.display.copyWith(color: blanc, fontSize: 34, height: 1.12, letterSpacing: -0.8)),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Text('Analyse chaque offre, envoie un CV taillé pour elle et ne rate plus aucune relance.', style: JText.body.copyWith(color: blanc.withValues(alpha: 0.82), fontSize: 16)),
              ),
              const SizedBox(height: 36),
              point(JIcons.cible, 'Une note sur 100 pour chaque offre', 'Tu sais tout de suite où tu as tes chances.'),
              point(JIcons.fichier, 'CV et lettre adaptés en 30 secondes', 'Cinq modèles pensés pour passer les logiciels de tri.'),
              point(JIcons.relance, 'Relances au bon moment', 'Le suivi te dit quoi faire, et quand.'),
              const Spacer(),
              const Align(alignment: Alignment.bottomRight, child: _CarteExemple()),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({required this.taille, required this.alpha});
  final double taille;
  final double alpha;

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFFFFF).withValues(alpha: alpha)),
      );
}

class _CarteExemple extends StatelessWidget {
  const _CarteExemple();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: JColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x33140F4A), blurRadius: 40, offset: Offset(0, 18))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: JColors.primairePale, borderRadius: BorderRadius.circular(10)),
            child: Text('H', style: JText.h3.copyWith(color: JColors.primaire)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hélia Propulsion', style: JText.bodyStrong),
              Text('Ingénieur calcul · Alternance', style: JText.small.copyWith(fontSize: 12.5)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: JColors.vertPale, borderRadius: BorderRadius.circular(20)),
            child: Text('Entretien', style: JText.label.copyWith(color: JColors.vert, fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Text('Adéquation', style: JText.small.copyWith(fontSize: 12.5)),
          const Spacer(),
          Text('86 / 100', style: JText.monoValue.copyWith(color: JColors.primaire)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(children: [
            Container(height: 6, color: JColors.surfaceAlt),
            FractionallySizedBox(widthFactor: 0.86, child: Container(height: 6, decoration: const BoxDecoration(gradient: JColors.primaireDegrade))),
          ]),
        ),
      ]),
    );
  }
}

class ConnexionScreen extends ConsumerStatefulWidget {
  const ConnexionScreen({super.key});

  @override
  ConsumerState<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends ConsumerState<ConnexionScreen> {
  final _email = TextEditingController(text: modeDemo ? 'ines.laurent@email.fr' : '');
  final _mdp = TextEditingController(text: modeDemo ? 'demonstration' : '');
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _mdp.dispose();
    super.dispose();
  }

  Future<void> _connecter() async {
    if (modeDemo) {
      demoConnecte.value = true;
      return;
    }
    if (!emailValide(_email.text)) {
      setState(() => _erreur = 'Saisis une adresse email valide.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final cred = await ref.read(authProvider).signInWithEmailAndPassword(email: _email.text.trim(), password: _mdp.text);
      final identite = identiteDepuis(cred.user!.displayName);
      await JalonRepository(ref.read(firestoreProvider), cred.user!.uid)
          .creerProfilSiAbsent(email: cred.user!.email ?? _email.text.trim(), prenom: identite.prenom, nom: identite.nom);
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) setState(() => _erreur = messageAuth(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CadreAuth(
      titre: 'Connexion',
      sousTitre: 'Reprends ta recherche là où tu l\'as laissée.',
      children: [
        JTextField(
          label: 'Email',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          autofocus: true,
        ),
        const SizedBox(height: 16),
        JTextField(
          label: 'Mot de passe',
          controller: _mdp,
          obscure: true,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _connecter(),
        ),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child: JLink(label: 'Mot de passe oublié ?', onTap: () => context.go('/mot-de-passe-oublie'), style: JText.small.copyWith(fontSize: 13))),
        if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
        const SizedBox(height: 20),
        JButton(label: 'Se connecter', onPressed: _connecter, loading: _chargement, size: JButtonSize.large, expand: true),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('Pas encore de compte ?  ', style: JText.small.copyWith(fontSize: 14)),
          JLink(label: 'Créer un compte', onTap: () => context.go('/inscription')),
        ]),
      ],
    );
  }
}

class InscriptionScreen extends ConsumerStatefulWidget {
  const InscriptionScreen({super.key});

  @override
  ConsumerState<InscriptionScreen> createState() => _InscriptionScreenState();
}

class _InscriptionScreenState extends ConsumerState<InscriptionScreen> {
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _mdp = TextEditingController();
  final _mdp2 = TextEditingController();
  bool _equipeCfa = false;
  bool _accepte = false;
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _email, _mdp, _mdp2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _inscrire() async {
    String? err;
    if (_prenom.text.trim().isEmpty || _nom.text.trim().isEmpty) {
      err = 'Indique ton prénom et ton nom.';
    } else if (!emailValide(_email.text)) {
      err = 'Saisis une adresse email valide.';
    } else if (reglesMotDePasse(_mdp.text).any((r) => !r.ok)) {
      err = 'Ton mot de passe ne respecte pas encore toutes les règles.';
    } else if (_mdp.text != _mdp2.text) {
      err = 'Les deux mots de passe ne sont pas identiques.';
    } else if (!_accepte) {
      err = 'Accepte la politique de confidentialité pour continuer.';
    }
    if (err != null) {
      setState(() => _erreur = err);
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    if (modeDemo) {
      demoConnecte.value = true;
      return;
    }
    try {
      final auth = ref.read(authProvider);
      final cred = await auth.createUserWithEmailAndPassword(email: _email.text.trim(), password: _mdp.text);
      final user = cred.user!;
      // L'email de confirmation part en premier : rien après ne doit pouvoir l'empêcher.
      try {
        await auth.setLanguageCode('fr');
        await user.sendEmailVerification();
      } catch (_) {
        toastErreur('L\'email de confirmation n\'a pas pu partir. Utilise « Renvoyer l\'email » dans un instant.');
      }
      try {
        await user.updateDisplayName('${_prenom.text.trim()} ${_nom.text.trim()}');
        await JalonRepository(ref.read(firestoreProvider), user.uid)
            .creerProfilSiAbsent(email: _email.text.trim(), prenom: _prenom.text.trim(), nom: _nom.text.trim(), typeCompte: _equipeCfa ? 'cfa' : 'etudiant');
      } catch (_) {}
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) setState(() => _erreur = messageAuth(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final telephone = context.estTelephone;
    final noms = [
      JTextField(label: 'Prénom', controller: _prenom, autofillHints: const [AutofillHints.givenName], textCapitalization: TextCapitalization.words, autofocus: true),
      JTextField(label: 'Nom', controller: _nom, autofillHints: const [AutofillHints.familyName], textCapitalization: TextCapitalization.words),
    ];
    final invite = codeInvitationEnAttente.value != null;
    return CadreAuth(
      titre: 'Créer un compte',
      sousTitre: invite
          ? 'Crée ton compte pour accepter l\'invitation reçue.'
          : (_equipeCfa ? 'Pour suivre les apprentis de ton CFA.' : 'Gratuit. Ton profil sert à générer chaque CV et chaque lettre.'),
      children: [
        if (!invite) ...[
          JSegmented<bool>(
            items: const [(false, 'Je cherche une alternance ou un stage'), (true, 'Je travaille dans un CFA')],
            value: _equipeCfa,
            onChanged: (v) => setState(() => _equipeCfa = v),
          ),
          const SizedBox(height: 20),
        ],
        if (telephone) ...[noms[0], const SizedBox(height: 16), noms[1]] else Row(children: [Expanded(child: noms[0]), const SizedBox(width: 12), Expanded(child: noms[1])]),
        const SizedBox(height: 16),
        JTextField(label: 'Email', controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email]),
        const SizedBox(height: 16),
        JTextField(
          label: 'Mot de passe',
          controller: _mdp,
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        _ReglesMdp(mdp: _mdp.text),
        const SizedBox(height: 16),
        JTextField(
          label: 'Confirme le mot de passe',
          controller: _mdp2,
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          error: _mdp2.text.isNotEmpty && _mdp2.text != _mdp.text ? 'Les deux mots de passe ne sont pas identiques.' : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _inscrire(),
        ),
        const SizedBox(height: 16),
        JCheckbox(
          value: _accepte,
          onChanged: (v) => setState(() => _accepte = v),
          label: 'J\'accepte la politique de confidentialité',
          detail: 'Tes données servent uniquement à générer tes documents. Tu peux tout supprimer à tout moment.',
        ),
        Padding(
          padding: const EdgeInsets.only(left: 28, top: 2),
          child: JLink(label: 'Lire la politique', onTap: () => afficherConfidentialite(context), style: JText.small.copyWith(fontSize: 13)),
        ),
        if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
        const SizedBox(height: 20),
        JButton(label: 'Créer mon compte', onPressed: _inscrire, loading: _chargement, size: JButtonSize.large, expand: true),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('Déjà un compte ?  ', style: JText.small.copyWith(fontSize: 14)),
          JLink(label: 'Se connecter', onTap: () => context.go('/connexion')),
        ]),
      ],
    );
  }
}

class MotDePasseOublieScreen extends ConsumerStatefulWidget {
  const MotDePasseOublieScreen({super.key});

  @override
  ConsumerState<MotDePasseOublieScreen> createState() => _MotDePasseOublieScreenState();
}

class _MotDePasseOublieScreenState extends ConsumerState<MotDePasseOublieScreen> {
  final _email = TextEditingController();
  bool _chargement = false;
  bool _envoye = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!emailValide(_email.text)) {
      setState(() => _erreur = 'Saisis une adresse email valide.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    if (modeDemo) {
      setState(() {
        _chargement = false;
        _envoye = true;
      });
      return;
    }
    try {
      await ref.read(authProvider).sendPasswordResetEmail(email: _email.text.trim());
      if (mounted) setState(() => _envoye = true);
    } catch (e) {
      if (e is FirebaseAuthException && e.code == 'user-not-found') {
        if (mounted) setState(() => _envoye = true);
      } else if (mounted) {
        setState(() => _erreur = messageAuth(e));
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CadreAuth(
      titre: 'Mot de passe oublié',
      sousTitre: 'On t\'envoie un lien pour en choisir un nouveau.',
      children: [
        if (_envoye)
          JPanel(
            child: Text(
              'Si un compte existe pour ${_email.text.trim()}, un email vient de partir. Pense à vérifier tes indésirables.',
              style: JText.body,
            ),
          )
        else ...[
          JTextField(label: 'Email', controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], onSubmitted: (_) => _envoyer(), autofocus: true),
          if (_erreur != null) ...[const SizedBox(height: 12), MessageErreurAuth(_erreur!)],
          const SizedBox(height: 20),
          JButton(label: 'Envoyer le lien', onPressed: _envoyer, loading: _chargement, size: JButtonSize.large, expand: true),
        ],
        const SizedBox(height: 24),
        Center(child: JLink(label: 'Retour à la connexion', onTap: () => context.go('/connexion'))),
      ],
    );
  }
}

class MessageErreurAuth extends StatelessWidget {
  const MessageErreurAuth(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: JColors.briquePale, borderRadius: JRadius.control, border: Border.all(color: const Color(0xFFE5C4B8))),
      child: Text(message, style: JText.small.copyWith(color: JColors.brique, fontSize: 13.5)),
    );
  }
}

void toastVerificationEnvoyee() => toastSucces('Email de vérification envoyé.');

class VerificationEmailScreen extends ConsumerStatefulWidget {
  const VerificationEmailScreen({super.key});

  @override
  ConsumerState<VerificationEmailScreen> createState() => _VerificationEmailScreenState();
}

class _VerificationEmailScreenState extends ConsumerState<VerificationEmailScreen> {
  Timer? _surveillance;
  Timer? _decompte;
  int _attente = 0;
  bool _verification = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _surveillance = Timer.periodic(const Duration(seconds: 5), (_) => _verifier(silencieux: true));
  }

  @override
  void dispose() {
    _surveillance?.cancel();
    _decompte?.cancel();
    super.dispose();
  }

  Future<void> _verifier({bool silencieux = false}) async {
    final user = ref.read(authProvider).currentUser;
    if (user == null) return;
    if (!silencieux) setState(() => _verification = true);
    try {
      await user.reload();
      final frais = ref.read(authProvider).currentUser;
      if (frais != null && frais.emailVerified) {
        await frais.getIdToken(true);
        emailConfirme.value = true;
        if (mounted) context.go('/');
        return;
      }
      if (!silencieux && mounted) setState(() => _message = 'Ton adresse n\'est pas encore confirmée. Clique sur le lien reçu par email, puis réessaie.');
    } catch (_) {
      if (!silencieux && mounted) setState(() => _message = 'Vérification impossible pour le moment. Réessaie dans un instant.');
    } finally {
      if (!silencieux && mounted) setState(() => _verification = false);
    }
  }

  Future<void> _renvoyer() async {
    final user = ref.read(authProvider).currentUser;
    if (user == null || _attente > 0) return;
    try {
      await ref.read(authProvider).setLanguageCode('fr');
      await user.sendEmailVerification();
      toastSucces('Email renvoyé à ${user.email}.');
      setState(() => _attente = 60);
      _decompte?.cancel();
      _decompte = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() => _attente--);
        if (_attente <= 0) t.cancel();
      });
    } on FirebaseAuthException catch (e) {
      toastErreur(e.code == 'too-many-requests' ? 'Trop de demandes. Attends quelques minutes avant de renvoyer l\'email.' : 'Envoi impossible pour le moment.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(utilisateurProvider).valueOrNull?.email ?? '';
    return CadreAuth(
      titre: 'Confirme ton adresse email',
      sousTitre: 'Une dernière étape avant d\'accéder à Jalon.',
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: JColors.primairePale, borderRadius: JRadius.panel),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(JIcons.email, size: 20, color: JColors.primaire),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(TextSpan(children: [
                const TextSpan(text: 'On a envoyé un lien de confirmation à '),
                TextSpan(text: email, style: JText.bodyStrong),
                const TextSpan(text: '. Clique dessus, la page se mettra à jour toute seule. Pense à regarder dans tes indésirables.'),
              ]), style: JText.body.copyWith(fontSize: 14)),
            ),
          ]),
        ),
        if (_message != null) ...[const SizedBox(height: 12), MessageErreurAuth(_message!)],
        const SizedBox(height: 20),
        JButton(label: 'J\'ai confirmé mon adresse', onPressed: _verifier, loading: _verification, size: JButtonSize.large, expand: true),
        const SizedBox(height: 10),
        JButton.secondary(
          label: _attente > 0 ? 'Renvoyer l\'email (${_attente}s)' : 'Renvoyer l\'email',
          onPressed: _attente > 0 ? null : _renvoyer,
          expand: true,
        ),
        const SizedBox(height: 24),
        Center(
          child: JLink(
            label: 'Utiliser une autre adresse',
            onTap: () async {
              await ref.read(authProvider).signOut();
              if (context.mounted) context.go('/inscription');
            },
          ),
        ),
      ],
    );
  }
}
