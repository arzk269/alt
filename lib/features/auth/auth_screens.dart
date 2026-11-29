import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repository.dart';
import '../../demo/demo.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/layout.dart';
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

bool emailValide(String s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(s.trim());

class _AuthLayout extends StatelessWidget {
  const _AuthLayout({required this.titre, required this.sousTitre, required this.children});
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
              const Expanded(flex: 6, child: _PanneauPlan()),
            ])
          : SafeArea(child: formulaire),
    );
  }
}

class JalonLogo extends StatelessWidget {
  const JalonLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SizedBox(
        width: 8,
        height: 26,
        child: Column(children: List.generate(5, (i) => Expanded(child: Container(color: i.isEven ? JColors.rouge : JColors.encre)))),
      ),
      const SizedBox(width: 10),
      const Text('Jalon', style: TextStyle(fontFamily: JText.sans, fontSize: 20, fontWeight: FontWeight.w600, color: JColors.encre, letterSpacing: -0.2)),
    ]);
  }
}

class _PanneauPlan extends StatelessWidget {
  const _PanneauPlan();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
      child: ClipRRect(
        borderRadius: JRadius.panel,
        child: CustomPaint(
          painter: GrillePainter(),
          child: Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const JMonoLabel('Recherche d\'alternance et de stage'),
                const Spacer(),
                const SizedBox(height: 150, width: double.infinity, child: CustomPaint(painter: _ReglePainter())),
                const SizedBox(height: 36),
                const Text('Chaque candidature, un jalon.', style: JText.display),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Text(
                    'Un CV ciblé pour chaque offre, lisible par les logiciels de recrutement, et un suivi qui te dit quand relancer.',
                    style: JText.body.copyWith(color: JColors.graphite, fontSize: 15),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: JColors.encre))),
                  child: const Row(children: [
                    Text('JALON', style: JText.monoLabel),
                    Spacer(),
                    Text('FEUILLE 01 / 01', style: JText.monoLabel),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GrillePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fin = Paint()..color = const Color(0xFFF0EEE7);
    final fort = Paint()..color = const Color(0xFFE4E1D7);
    for (double x = 0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), (x ~/ 12) % 5 == 0 ? fort : fin);
    }
    for (double y = 0; y < size.height; y += 12) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), (y ~/ 12) % 5 == 0 ? fort : fin);
    }
  }

  @override
  bool shouldRepaint(GrillePainter old) => false;
}

class _ReglePainter extends CustomPainter {
  const _ReglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final encre = Paint()
      ..color = JColors.encre
      ..strokeWidth = 1.2;
    final y = size.height - 24;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), encre);
    for (var i = 0; i <= 40; i++) {
      final x = size.width * i / 40;
      canvas.drawLine(Offset(x, y), Offset(x, y + (i % 10 == 0 ? 10 : (i % 5 == 0 ? 7 : 4))), encre..strokeWidth = 0.8);
    }
    const etapes = ['Envoyée', 'Entretien', 'Contrat signé'];
    for (var j = 0; j < 3; j++) {
      final x = size.width * (0.18 + 0.32 * j);
      final h = 70.0 + j * 18;
      const seg = 6;
      for (var k = 0; k < seg; k++) {
        canvas.drawRect(Rect.fromLTWH(x - 3, y - h + k * h / seg, 6, h / seg), Paint()..color = k.isEven ? JColors.rouge : Colors.white);
      }
      canvas.drawRect(Rect.fromLTWH(x - 3, y - h, 6, h), Paint()
        ..color = JColors.encre
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8);
      final tp = TextPainter(
        text: TextSpan(text: etapes[j].toUpperCase(), style: JText.monoLabel.copyWith(fontSize: 10.5, color: JColors.encre)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x + 8, y - h));
    }
  }

  @override
  bool shouldRepaint(_ReglePainter old) => false;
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
      await JalonRepository(ref.read(firestoreProvider), cred.user!.uid).creerProfilSiAbsent(email: cred.user!.email ?? _email.text.trim());
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) setState(() => _erreur = messageAuth(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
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
        if (_erreur != null) ...[const SizedBox(height: 12), _MessageErreur(_erreur!)],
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
  bool _accepte = false;
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _email, _mdp]) {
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
    } else if (_mdp.text.length < 8) {
      err = 'Le mot de passe doit faire au moins 8 caractères.';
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
      final cred = await ref.read(authProvider).createUserWithEmailAndPassword(email: _email.text.trim(), password: _mdp.text);
      await cred.user!.updateDisplayName('${_prenom.text.trim()} ${_nom.text.trim()}');
      await JalonRepository(ref.read(firestoreProvider), cred.user!.uid)
          .creerProfilSiAbsent(email: _email.text.trim(), prenom: _prenom.text.trim(), nom: _nom.text.trim());
      try {
        await cred.user!.sendEmailVerification();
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
    return _AuthLayout(
      titre: 'Créer un compte',
      sousTitre: 'Gratuit. Ton profil sert à générer chaque CV et chaque lettre.',
      children: [
        if (telephone) ...[noms[0], const SizedBox(height: 16), noms[1]] else Row(children: [Expanded(child: noms[0]), const SizedBox(width: 12), Expanded(child: noms[1])]),
        const SizedBox(height: 16),
        JTextField(label: 'Email', controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email]),
        const SizedBox(height: 16),
        JTextField(
          label: 'Mot de passe',
          controller: _mdp,
          obscure: true,
          helper: '8 caractères minimum.',
          autofillHints: const [AutofillHints.newPassword],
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
        if (_erreur != null) ...[const SizedBox(height: 12), _MessageErreur(_erreur!)],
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
    return _AuthLayout(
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
          if (_erreur != null) ...[const SizedBox(height: 12), _MessageErreur(_erreur!)],
          const SizedBox(height: 20),
          JButton(label: 'Envoyer le lien', onPressed: _envoyer, loading: _chargement, size: JButtonSize.large, expand: true),
        ],
        const SizedBox(height: 24),
        Center(child: JLink(label: 'Retour à la connexion', onTap: () => context.go('/connexion'))),
      ],
    );
  }
}

class _MessageErreur extends StatelessWidget {
  const _MessageErreur(this.message);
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
