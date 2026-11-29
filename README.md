# Jalon

Outil de recherche d'alternance et de stage pour étudiants ingénieurs : profil structuré, analyse notée d'une offre, CV et lettre adaptés, suivi des candidatures et des relances.

## Stack

- Flutter Web (Riverpod, go_router), design system maison dans `lib/ui/`
- Firebase : Auth, Firestore, Storage, Cloud Functions v2 (région `europe-west1`)
- IA : API Anthropic appelée uniquement depuis les Functions, sorties structurées par outils
- PDF générés côté client (`pdf`), cinq modèles de CV contrôlés ATS en CI

## Arborescence

```
lib/
  core/        démarrage, routes, formats, téléchargement
  data/        modèles, accès Firestore, appels aux Functions
  ui/          composants (boutons, champs, popovers, modales, toasts…)
  features/    écrans : auth, onboarding, dashboard, profil, candidatures, documents, settings
functions/src/ analyse d'offre, génération, import de CV, quotas, suppression de compte
test/          tests PDF (5 modèles, avec et sans photo, lettre)
tool/          ats_check.py : contrôle d'extraction texte des PDF
```

## Mise en route

1. Prérequis : Flutter stable 3.50 ou plus, Node 24, Firebase CLI connecté au projet `jallon`.
2. `flutter pub get` puis `cd functions && npm ci`.
3. Clé API Anthropic : `firebase functions:secrets:set ANTHROPIC_API_KEY`.
4. Déploiement :
   ```
   firebase deploy --only firestore:rules,firestore:indexes,storage,functions
   flutter build web --release && firebase deploy --only hosting
   ```
5. CORS du bucket Storage (nécessaire pour que la photo apparaisse dans les PDF) :
   ```
   gsutil cors set cors.json gs://jallon.appspot.com
   ```
   Adapte le nom du bucket s'il est en `.firebasestorage.app`.

## Développement local

- Émulateurs : `firebase emulators:start`, puis `flutter run -d chrome --dart-define=USE_EMULATORS=true`.
- Tests et contrôle ATS :
  ```
  flutter test
  python3 tool/ats_check.py build/test_pdfs
  ```

## CI

Chaque push lance l'analyse, les tests, le contrôle ATS des dix CV générés (une page, texte extractible par pdftotext, pdfminer et pypdf), le build web et le lint des Functions. Les aperçus PNG et texte des PDF sont publiés sur la branche `apercus-<branche>`.

## Limites mensuelles

30 analyses, 30 générations et 60 extractions par utilisateur et par mois (`functions/src/config.ts`).
