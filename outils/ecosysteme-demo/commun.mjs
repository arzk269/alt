import admin from "firebase-admin";

import {apprentis, CFA_ID, DOMAINE, EQUIPE} from "./donnees.mjs";

export function initialiser() {
  if (admin.apps.length) return admin;
  const projectId = process.env.FIREBASE_PROJECT ?? "jallon";
  admin.initializeApp({projectId, credential: admin.credential.applicationDefault()});
  return admin;
}

/** Supprime tout ce qui appartient à l'écosystème de démonstration. */
export async function effacerTout() {
  const db = admin.firestore();
  const auth = admin.auth();
  let comptes = 0;
  let page;
  do {
    const r = await auth.listUsers(1000, page);
    const demo = r.users.filter((u) => (u.email ?? "").endsWith(`@${DOMAINE}`));
    for (const u of demo) {
      await db.recursiveDelete(db.doc(`users/${u.uid}`));
      await auth.deleteUser(u.uid);
      comptes++;
    }
    page = r.pageToken;
  } while (page);

  for (const uid of [...EQUIPE.map((m) => m.uid), ...apprentis().map((a) => a.uid)]) {
    await db.recursiveDelete(db.doc(`users/${uid}`));
  }
  await db.recursiveDelete(db.doc(`cfas/${CFA_ID}`));
  const codes = await db.collection("codes").where("cfaId", "==", CFA_ID).get();
  for (const c of codes.docs) await c.ref.delete();
  return {comptes, codes: codes.size};
}
