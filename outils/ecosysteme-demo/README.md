# Écosystème de démonstration

Crée dans le projet Firebase un CFA fictif complet pour tester Jalon côté équipe et côté apprenti :

- le CFA Industrie Île-de-France, avec 1 administrateur du CFA et 2 chargés de relations entreprises ;
- 2 promos (BTS CPI 2026-2028, Ingénieur Mécanique 2027-2030) et 30 apprentis aux situations variées : contrat signé, entretiens, recherche active, inactivité, beaucoup de refus, aucune candidature ;
- des candidatures chez de vraies entreprises (Safran, Airbus, Thales, EDF, Alstom, Renault Group…) avec CV et lettres envoyés ;
- des échanges, des notes internes, des annonces avec suivi de lecture, des offres partagées et des invitations en attente.

Tous les comptes ont une adresse `@demo.jalon.fr`, déjà confirmée, et le même mot de passe : `JalonDemo2026!`.

## Identifiants Google

Le script écrit directement dans Firestore et Authentication avec le SDK administrateur. Il faut une clé de compte de service :

1. Console Firebase, Paramètres du projet, onglet Comptes de service, « Générer une nouvelle clé privée ».
2. Range le fichier JSON hors du dépôt, par exemple `~/.config/jalon/cle-admin.json`.
3. Dans le terminal : `export GOOGLE_APPLICATION_CREDENTIALS=~/.config/jalon/cle-admin.json`

Ne commite jamais cette clé.

## Utilisation

```bash
cd outils/ecosysteme-demo
npm install
npm run creer     # efface l'ancien écosystème puis recrée tout
npm run effacer   # supprime tout (comptes, espace CFA, codes)
```

Le script affiche les comptes à la fin. Les principaux :

| Compte | Rôle |
| --- | --- |
| nadia.benali@demo.jalon.fr | Administrateur du CFA |
| thomas.lefevre@demo.jalon.fr | Chargé de relations entreprises |
| sarah.haddad@demo.jalon.fr | Chargé de relations entreprises |
| ines.moreau@demo.jalon.fr | Apprentie BTS, contrat signé |
| lea.fontaine@demo.jalon.fr | Apprentie BTS, en entretien, messages non lus |
| yanis.belkacem@demo.jalon.fr | Apprenti BTS, aucune candidature |
| hugo.petit@demo.jalon.fr | Apprenti BTS, inactif depuis un mois |
| maelle.dubois@demo.jalon.fr | Apprentie BTS, beaucoup de refus |

Codes d'invitation des promos : `BTSCPI26` et `INGMEC27`.

Les données de démonstration portent la marque `seed` : elles ne déclenchent ni email ni compteur côté serveur.
