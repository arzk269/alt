// Supprime l'écosystème de démonstration (comptes @demo.jalon.fr, espace CFA, codes).
// Usage : node effacer.mjs
import {effacerTout, initialiser} from "./commun.mjs";

initialiser();
effacerTout()
  .then((r) => {
    console.log(`Écosystème supprimé : ${r.comptes} comptes, ${r.codes} codes d'invitation.`);
    process.exit(0);
  })
  .catch((e) => {
    console.error(e);
    process.exit(1);
  });
