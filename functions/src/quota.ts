import * as admin from "firebase-admin";
import {HttpsError} from "firebase-functions/v2/https";

import {LIMITES} from "./config";

type TypeUsage = "analyses" | "generations" | "extractions";

const LIMITE: Record<TypeUsage, number> = {
  analyses: LIMITES.analysesParMois,
  generations: LIMITES.generationsParMois,
  extractions: LIMITES.extractionsParMois,
};

function moisCourant(): string {
  const d = new Date();
  return `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, "0")}`;
}

export async function consommerQuota(uid: string, type: TypeUsage): Promise<void> {
  const db = admin.firestore();
  const ref = db.collection("users").doc(uid).collection("prive").doc("usage");
  const mois = moisCourant();
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.data() ?? {};
    const memeMois = data.mois === mois;
    const limitePerso = typeof data.limite === "number" ? data.limite : LIMITE[type];
    const actuel = memeMois && typeof data[type] === "number" ? data[type] as number : 0;
    const limite = type === "analyses" ? limitePerso : LIMITE[type];
    if (actuel >= limite) {
      throw new HttpsError("resource-exhausted", `Tu as atteint la limite de ${limite} ${type} pour ce mois-ci. Elle se réinitialise le 1er du mois prochain.`);
    }
    const base = memeMois ? data : {mois, analyses: 0, generations: 0, extractions: 0, limite: limitePerso};
    tx.set(ref, {...base, mois, [type]: actuel + 1, majLe: admin.firestore.FieldValue.serverTimestamp()});
  });
}

export async function rembourserQuota(uid: string, type: TypeUsage): Promise<void> {
  const ref = admin.firestore().collection("users").doc(uid).collection("prive").doc("usage");
  await ref.set({[type]: admin.firestore.FieldValue.increment(-1)}, {merge: true}).catch(() => undefined);
}

export async function journaliser(
  uid: string, fonction: string, modele: string, usage: {input_tokens?: number; output_tokens?: number} | undefined, dureeMs: number,
): Promise<void> {
  await admin.firestore().collection("journal_ia").add({
    uid,
    fonction,
    modele,
    tokensEntree: usage?.input_tokens ?? 0,
    tokensSortie: usage?.output_tokens ?? 0,
    dureeMs,
    date: admin.firestore.FieldValue.serverTimestamp(),
  }).catch(() => undefined);
}
