import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/json.dart';
import '../../data/models/profil.dart';
import '../../data/repository.dart';
import '../../ui/button.dart';
import '../../ui/controls.dart';
import '../../ui/field.dart';
import '../../ui/icons.dart';
import '../../ui/month_field.dart';
import '../../ui/tags_input.dart';
import '../../ui/toast.dart';
import '../../ui/tokens.dart';
import '../../ui/logo.dart';
import '../profil/profil_import.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _etape = 0;
  bool _enCours = false;

  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  bool _demanderIdentite = false;
  final _titre = TextEditingController();
  final _ville = TextEditingController();
  final _telephone = TextEditingController();
  final _rythme = TextEditingController();
  final _duree = TextEditingController(text: '24');
  Recherche _r = Recherche(id: newId(), type: TypeContrat.alternance);
  bool _prerempli = false;

  @override
  void dispose() {
    for (final c in [_prenom, _nom, _titre, _ville, _telephone, _rythme, _duree]) {
      c.dispose();
    }
    super.dispose();
  }

  @visibleForTesting
  void allerEtape(int etape) => setState(() => _etape = etape);

  void _preremplir(Profil p) {
    if (_prerempli) return;
    _prerempli = true;
    _prenom.text = p.prenom;
    _nom.text = p.nom;
    _demanderIdentite = _demanderIdentite || p.prenom.isEmpty || p.nom.isEmpty;
    _titre.text = p.titre;
    _ville.text = p.ville;
    _telephone.text = p.telephone;
    if (p.recherches.isNotEmpty) {
      _r = p.recherches.first;
      _rythme.text = _r.rythme;
      _duree.text = _r.dureeMois?.toString() ?? '';
    }
  }

  Future<void> _validerProfil() async {
    if (_prenom.text.trim().isEmpty || _nom.text.trim().isEmpty) {
      toastErreur('Indique ton prénom et ton nom.');
      return;
    }
    if (_titre.text.trim().isEmpty || _ville.text.trim().isEmpty) {
      toastErreur('Indique au moins ton titre et ta ville.');
      return;
    }
    setState(() => _enCours = true);
    await ref.read(repositoryProvider)!.majProfil({
      'prenom': _prenom.text.trim(),
      'nom': _nom.text.trim(),
      'titre': _titre.text.trim(),
      'ville': _ville.text.trim(),
      'telephone': _telephone.text.trim(),
    });
    if (mounted) setState(() {
      _enCours = false;
      _etape = 1;
    });
  }

  Future<void> _validerRecherche() async {
    if (_r.dateDebut == null) {
      toastErreur('Indique à partir de quand tu es disponible.');
      return;
    }
    final duree = int.tryParse(_duree.text.trim());
    final r = _r.copyWith(dureeMois: () => duree, rythme: _rythme.text.trim());
    final profil = ref.read(profilProvider).valueOrNull;
    final autres = (profil?.recherches ?? const <Recherche>[]).where((x) => x.id != r.id);
    setState(() => _enCours = true);
    await ref.read(repositoryProvider)!.sauverListe('recherches', [r.toJson(), ...autres.map((x) => x.toJson())]);
    if (mounted) setState(() {
      _enCours = false;
      _etape = 2;
    });
  }

  Future<void> _terminer(String destination) async {
    setState(() => _enCours = true);
    await ref.read(repositoryProvider)!.majProfil({'onboardingTermine': true});
    if (mounted) context.go(destination);
  }

  @override
  Widget build(BuildContext context) {
    final profil = ref.watch(profilProvider).valueOrNull;
    if (profil != null) _preremplir(profil);
    final prenom = profil?.prenom ?? '';

    final contenu = switch (_etape) {
      0 => _etapeProfil(prenom),
      1 => _etapeRecherche(),
      _ => _etapeOffre(),
    };

    return Scaffold(
      backgroundColor: JColors.papier,
      body: Stack(children: [
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const JalonLogo(),
                    const Spacer(),
                    Text('${_etape + 1} / 3', style: JText.monoSmall),
                  ]),
                  const SizedBox(height: 14),
                  JJalonBar(valeur: (_etape + 1) / 3, segments: 3),
                  const SizedBox(height: 28),
                  Container(
                    padding: EdgeInsets.all(context.estTelephone ? 20 : 32),
                    decoration: BoxDecoration(color: JColors.surface, borderRadius: JRadius.panel, border: Border.all(color: JColors.trait)),
                    child: AnimatedSwitcher(duration: JMotion.base, child: KeyedSubtree(key: ValueKey(_etape), child: contenu)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _entete(String titre, String texte) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(titre, style: JText.h1),
        const SizedBox(height: 6),
        Text(texte, style: JText.small.copyWith(fontSize: 14)),
        const SizedBox(height: 24),
      ]);

  Widget _etapeProfil(String prenom) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _entete(prenom.isEmpty ? 'Bienvenue' : 'Bienvenue $prenom', 'Trois questions pour que tes CV et tes lettres partent de la bonne base. Compte deux minutes.'),
      _Importer(onTermine: () => setState(() => _prerempli = false)),
      const SizedBox(height: 20),
      Row(children: [
        const Expanded(child: Divider()),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('ou l\'essentiel à la main', style: JText.monoSmall)),
        const Expanded(child: Divider()),
      ]),
      const SizedBox(height: 20),
      if (_demanderIdentite) ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: JTextField(label: 'Prénom', controller: _prenom, autofillHints: const [AutofillHints.givenName])),
          const SizedBox(width: 12),
          Expanded(child: JTextField(label: 'Nom', controller: _nom, autofillHints: const [AutofillHints.familyName])),
        ]),
        const SizedBox(height: 14),
      ],
      JTextField(label: 'Titre', controller: _titre, hint: 'Élève ingénieur en mécanique', helper: 'Il apparaît sous ton nom sur le CV.', autofocus: true),
      const SizedBox(height: 14),
      JTextField(label: 'Ville', controller: _ville, hint: 'Lyon', autofillHints: const [AutofillHints.addressCity]),
      const SizedBox(height: 14),
      JTextField(label: 'Téléphone', controller: _telephone, optional: true, keyboardType: TextInputType.phone, autofillHints: const [AutofillHints.telephoneNumber]),
      const SizedBox(height: 24),
      JButton(label: 'Continuer', icon: JIcons.flecheDroite, size: JButtonSize.large, loading: _enCours, onPressed: _validerProfil),
    ]);
  }

  Widget _etapeRecherche() {
    final alternance = _r.type == TypeContrat.alternance;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _entete('Ce que tu cherches', 'La note de chaque offre tient compte de tes dates, de ta durée et de ta zone.'),
      JSegmented<TypeContrat>(
        items: const [(TypeContrat.alternance, 'Alternance'), (TypeContrat.stage, 'Stage')],
        value: _r.type,
        onChanged: (t) => setState(() {
          _r = _r.copyWith(type: t, natureStage: () => t == TypeContrat.stage ? (_r.natureStage ?? NatureStage.finEtudes) : null);
          _duree.text = t == TypeContrat.stage ? '6' : '24';
        }),
      ),
      const SizedBox(height: 18),
      if (!alternance) ...[
        const JFieldLabel('Type de stage'),
        JSegmented<NatureStage>(
          items: [for (final n in NatureStage.values) (n, n.label)],
          value: _r.natureStage ?? NatureStage.finEtudes,
          onChanged: (n) => setState(() => _r = _r.copyWith(natureStage: () => n)),
        ),
        const SizedBox(height: 14),
      ],
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: JMonthField(label: 'Début', value: _r.dateDebut, min: DateTime(DateTime.now().year - 1), onChanged: (d) => setState(() => _r = _r.copyWith(dateDebut: () => d)))),
        const SizedBox(width: 12),
        Expanded(child: JTextField(label: 'Durée (mois)', controller: _duree, keyboardType: TextInputType.number)),
      ]),
      if (alternance) ...[
        const SizedBox(height: 14),
        JTextField(label: 'Rythme', controller: _rythme, optional: true, hint: '3 semaines entreprise / 1 semaine école'),
      ],
      const SizedBox(height: 14),
      JTagsInput(
        label: 'Zones acceptées',
        optional: true,
        valeurs: _r.zones,
        onChanged: (v) => setState(() => _r = _r.copyWith(zones: v)),
        hint: 'Île-de-France, Lyon…',
        suggestions: const ['Île-de-France', 'Toute la France', 'Lyon', 'Toulouse', 'Grenoble', 'Nantes', 'Bordeaux'],
      ),
      const SizedBox(height: 24),
      Row(children: [
        JButton.ghost(label: 'Retour', onPressed: () => setState(() => _etape = 0)),
        const Spacer(),
        JButton(label: 'Continuer', icon: JIcons.flecheDroite, size: JButtonSize.large, loading: _enCours, onPressed: _validerRecherche),
      ]),
    ]);
  }

  Widget _etapeOffre() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _entete('Ta première offre', 'Colle le texte d\'une annonce qui te plaît : tu obtiens une note, puis un CV et une lettre adaptés en moins d\'une minute.'),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: JColors.papier, borderRadius: JRadius.control, border: Border.all(color: JColors.trait)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, l) in const ['Analyse de l\'offre et note sur 100', 'CV et lettre rédigés à partir de ton profil, sans rien inventer', 'Relances rappelées au bon moment'].indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                Text('0${i + 1}', style: JText.monoSmall.copyWith(color: JColors.rouge)),
                const SizedBox(width: 12),
                Expanded(child: Text(l, style: JText.body.copyWith(fontSize: 14))),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 24),
      JButton(label: 'Analyser une offre', icon: JIcons.flecheDroite, size: JButtonSize.large, loading: _enCours, onPressed: () => _terminer('/candidatures/nouvelle')),
      const SizedBox(height: 10),
      JButton.ghost(label: 'Compléter d\'abord mon profil', onPressed: _enCours ? null : () => _terminer('/profil')),
    ]);
  }
}

class _Importer extends ConsumerWidget {
  const _Importer({required this.onTermine});
  final VoidCallback onTermine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: JColors.papier, borderRadius: JRadius.control, border: Border.all(color: JColors.traitFort)),
      child: Row(children: [
        const Icon(JIcons.fichier, size: 22, color: JColors.graphite),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Tu as déjà un CV ?', style: JText.bodyStrong),
            Text('Importe-le en PDF : formations, expériences et compétences sont reprises, tu valides avant.', style: JText.small),
          ]),
        ),
        const SizedBox(width: 12),
        JButton.secondary(
          label: 'Importer',
          onPressed: () async {
            await importerCv(context, ref);
            onTermine();
          },
        ),
      ]),
    );
  }
}
