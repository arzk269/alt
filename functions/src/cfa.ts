import "./options";
import * as admin from "firebase-admin";
import {CallableRequest, HttpsError, onCall} from "firebase-functions/v2/https";
import {onDocumentCreated, onDocumentDeleted, onDocumentWritten} from "firebase-functions/v2/firestore";

type Donnees = Record<string, unknown>;

const db = () => admin.firestore();
const s = (v: unknown, max = 200): string => (typeof v === "string" ? v.trim().slice(0, max) : "");
const horodatage = () => admin.firestore.FieldValue.serverTimestamp();

function uidDe(req: CallableRequest): string {
  if (!req.auth) throw new HttpsError("unauthenticated", "Connexion requise.");
  return req.auth.uid;
}

function enDate(v: unknown): Date | null {
  if (v instanceof admin.firestore.Timestamp) return v.toDate();
  if (v instanceof Date) return v;
  if (typeof v === "string") {
    const d = new Date(v);
    return isNaN(d.getTime()) ? null : d;
  }
  return null;
}

const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

function nouveauCode(): string {
  let c = "";
  for (let i = 0; i < 8; i++) c += ALPHABET[Math.floor(Math.random() * ALPHABET.length)];
  return c;
}

async function codeLibre(): Promise<string> {
  for (let i = 0; i < 6; i++) {
    const c = nouveauCode();
    if (!(await db().collection("codes").doc(c).get()).exists) return c;
  }
  throw new HttpsError("internal", "Impossible de générer un code. Réessaie.");
}

async function exigerMembre(cfaId: string, uid: string, admin_ = false): Promise<Donnees> {
  const m = await db().doc(`cfas/${cfaId}/membres/${uid}`).get();
  if (!m.exists) throw new HttpsError("permission-denied", "Tu ne fais pas partie de l'équipe de ce CFA.");
  if (admin_ && m.data()?.role !== "admin") throw new HttpsError("permission-denied", "Réservé à l'administrateur du CFA.");
  return m.data() ?? {};
}

// ---------- Synthèse du suivi d'un apprenti ----------

const MOIS = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"];

function decrireRechercheCourte(profil: Donnees): string {
  const recherches = Array.isArray(profil.recherches) ? (profil.recherches as Donnees[]) : [];
  const r = recherches.find((x) => x.active !== false) ?? recherches[0];
  if (!r) return "";
  const type = r.type === "stage" ? "Stage" : "Alternance";
  const debut = enDate(r.dateDebut);
  const duree = typeof r.dureeMois === "number" ? ` de ${r.dureeMois} mois` : "";
  return `${type}${duree}${debut ? ` à partir de ${MOIS[debut.getMonth()]} ${debut.getFullYear()}` : ""}`;
}

function candidatureVisible(c: Donnees): Donnees {
  const analyse = (c.analyse ?? {}) as Donnees;
  return {
    entreprise: s(c.entreprise),
    poste: s(c.poste, 300),
    type: s(c.type) || "alternance",
    lieu: s(c.lieu),
    lien: s(c.lien, 2000),
    statut: s(c.statut) || "aPostuler",
    historique: Array.isArray(c.historique) ? c.historique : [],
    score: typeof analyse.score === "number" ? analyse.score : null,
    relanceLe: c.relanceLe ?? null,
    createdAt: c.createdAt ?? null,
    aCvEnvoye: false,
  };
}

function dateEvenement(e: Donnees): Date | null {
  return enDate(e.date);
}

export async function recalculerSuivi(uid: string): Promise<void> {
  const user = await db().doc(`users/${uid}`).get();
  const rattachement = (user.data()?.cfa ?? null) as Donnees | null;
  if (!rattachement || !rattachement.cfaId) return;
  const cfaId = s(rattachement.cfaId);
  const ref = db().doc(`cfas/${cfaId}/apprentis/${uid}`);
  const existant = await ref.get();
  if (!existant.exists) return;

  const profil = user.data() ?? {};
  const candidatures = (await db().collection(`users/${uid}/candidatures`).get()).docs.map((d) => d.data());

  let situation = candidatures.length === 0 ? "sansCandidature" : "enRecherche";
  let entrepriseSignee = "";
  let posteSigne = "";
  let signeLe: Date | null = null;
  let nbEnvoyees = 0;
  let nbEntretiens = 0;
  let nbRefus = 0;
  let derniere: Date | null = enDate(profil.updatedAt) ?? null;
  let dernierePourActivite: Date | null = null;

  for (const c of candidatures) {
    const historique = (Array.isArray(c.historique) ? c.historique : []) as Donnees[];
    if (c.statut !== "aPostuler") nbEnvoyees++;
    if (c.statut === "refusee") nbRefus++;
    if (c.statut === "entretien" || historique.some((e) => e.statut === "entretien")) nbEntretiens++;
    if (c.statut === "entretien" && situation !== "signe") situation = "entretien";
    if (c.statut === "signee") {
      situation = "signe";
      entrepriseSignee = s(c.entreprise);
      posteSigne = s(c.poste, 300);
      const ev = [...historique].reverse().find((e) => e.statut === "signee");
      signeLe = ev ? dateEvenement(ev) : enDate(c.updatedAt);
    }
    for (const d of [enDate(c.createdAt), enDate(c.updatedAt), ...historique.map(dateEvenement)]) {
      if (d && (!dernierePourActivite || d > dernierePourActivite)) dernierePourActivite = d;
    }
  }
  derniere = dernierePourActivite ?? derniere;

  await ref.set({
    prenom: s(profil.prenom),
    nom: s(profil.nom),
    email: s(profil.emailCompte),
    telephone: s(profil.telephone),
    ville: s(profil.ville),
    titre: s(profil.titre),
    recherche: decrireRechercheCourte(profil),
    situation,
    nbCandidatures: candidatures.length,
    nbEnvoyees,
    nbEntretiens,
    nbRefus,
    derniereActivite: derniere ?? existant.data()?.rejointLe ?? null,
    entrepriseSignee,
    posteSigne,
    signeLe,
    majLe: horodatage(),
  }, {merge: true});
}

async function rattachementDe(uid: string): Promise<string | null> {
  const user = await db().doc(`users/${uid}`).get();
  const cfaId = s((user.data()?.cfa as Donnees | undefined)?.cfaId);
  if (!cfaId) return null;
  const app = await db().doc(`cfas/${cfaId}/apprentis/${uid}`).get();
  return app.exists ? cfaId : null;
}

/** CV figé à l'envoi, accompagné de la lettre de motivation telle qu'elle était à ce moment. */
async function documentsEnvoyes(candidature: admin.firestore.DocumentReference, cv: Donnees): Promise<Donnees> {
  const lm = await candidature.collection("documents").doc("lm").get();
  const l = lm.data() ?? {};
  return {...cv, lettre: lm.exists ? {objet: s(l.objet, 300), destinataire: s(l.destinataire, 300), texte: s(l.texte, 8000)} : null};
}

async function copierCandidatures(uid: string, cfaId: string): Promise<void> {
  const snaps = await db().collection(`users/${uid}/candidatures`).get();
  const batch = db().batch();
  for (const d of snaps.docs) {
    batch.set(db().doc(`cfas/${cfaId}/apprentis/${uid}/candidatures/${d.id}`), candidatureVisible(d.data()));
    const envoye = await d.ref.collection("documents").doc("cv_envoye").get();
    if (envoye.exists) {
      batch.set(db().doc(`cfas/${cfaId}/apprentis/${uid}/documents/${d.id}`), await documentsEnvoyes(d.ref, envoye.data() ?? {}));
      batch.update(db().doc(`cfas/${cfaId}/apprentis/${uid}/candidatures/${d.id}`), {aCvEnvoye: true});
    }
  }
  await batch.commit();
}

// ---------- Fonctions appelées par l'application ----------

export const creerEspaceCfa = onCall(async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const nom = s(data.nom, 120);
  const ville = s(data.ville, 80);
  if (nom.length < 2) throw new HttpsError("invalid-argument", "Indique le nom du CFA.");
  const user = await db().doc(`users/${uid}`).get();
  if (user.data()?.accesCfa) throw new HttpsError("failed-precondition", "Ton compte fait déjà partie d'un CFA.");
  if (user.data()?.cfa) throw new HttpsError("failed-precondition", "Ce compte est rattaché à un CFA en tant qu'apprenti. Utilise une autre adresse pour l'équipe du CFA.");

  const cfa = db().collection("cfas").doc();
  const batch = db().batch();
  batch.set(cfa, {nom, ville, seuilInactiviteJours: 21, createdAt: horodatage(), createdBy: uid});
  batch.set(cfa.collection("membres").doc(uid), {
    role: "admin",
    prenom: s(user.data()?.prenom),
    nom: s(user.data()?.nom),
    email: s(user.data()?.emailCompte) || s(req.auth?.token.email),
    createdAt: horodatage(),
  });
  batch.set(db().doc(`users/${uid}`), {accesCfa: {cfaId: cfa.id, role: "admin", cfaNom: nom}, onboardingTermine: true}, {merge: true});
  await batch.commit();
  return {cfaId: cfa.id};
});

export const creerCodeInvitation = onCall(async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const cfaId = s(data.cfaId);
  const type = data.type === "equipe" ? "equipe" : "apprenti";
  await exigerMembre(cfaId, uid, type === "equipe");
  const cfa = await db().doc(`cfas/${cfaId}`).get();
  let promoId = "";
  let promoNom = "";
  if (type === "apprenti") {
    promoId = s(data.promoId);
    const promo = await db().doc(`cfas/${cfaId}/promos/${promoId}`).get();
    if (!promo.exists) throw new HttpsError("not-found", "Promo introuvable.");
    promoNom = s(promo.data()?.nom);
    const ancien = s(promo.data()?.code);
    if (ancien) await db().doc(`codes/${ancien}`).delete();
  }
  const code = await codeLibre();
  await db().doc(`codes/${code}`).set({
    cfaId,
    cfaNom: s(cfa.data()?.nom),
    type,
    promoId,
    promoNom,
    role: type === "equipe" ? (data.role === "admin" ? "admin" : "charge") : null,
    createdBy: uid,
    createdAt: horodatage(),
    expireLe: type === "equipe" ? admin.firestore.Timestamp.fromMillis(Date.now() + 14 * 86400000) : null,
  });
  if (type === "apprenti") await db().doc(`cfas/${cfaId}/promos/${promoId}`).update({code});
  return {code};
});

async function lireCode(codeBrut: unknown): Promise<{code: string; data: Donnees}> {
  const code = s(codeBrut, 20).toUpperCase().replace(/[^A-Z0-9]/g, "");
  if (code.length < 6) throw new HttpsError("invalid-argument", "Code d'invitation invalide.");
  const snap = await db().doc(`codes/${code}`).get();
  if (!snap.exists) throw new HttpsError("not-found", "Ce code d'invitation n'existe pas ou n'est plus valable.");
  const data = snap.data() ?? {};
  const expire = enDate(data.expireLe);
  if (expire && expire < new Date()) throw new HttpsError("failed-precondition", "Cette invitation a expiré. Demande un nouveau lien.");
  return {code, data};
}

export const apercuInvitation = onCall(async (req) => {
  uidDe(req);
  const {code, data} = await lireCode((req.data as Donnees | undefined)?.code);
  return {code, cfaNom: data.cfaNom, promoNom: data.promoNom, type: data.type, role: data.role};
});

export const rejoindreCfa = onCall(async (req) => {
  const uid = uidDe(req);
  const donnees = (req.data ?? {}) as Donnees;
  const {code, data} = await lireCode(donnees.code);
  const cfaId = s(data.cfaId);
  const userRef = db().doc(`users/${uid}`);
  const user = await userRef.get();
  const profil = user.data() ?? {};
  const email = (s(profil.emailCompte) || s(req.auth?.token.email)).toLowerCase();

  if (data.type === "equipe") {
    if (profil.cfa) throw new HttpsError("failed-precondition", "Ce compte est rattaché à un CFA en tant qu'apprenti. Utilise une autre adresse pour l'équipe.");
    if (profil.accesCfa && s((profil.accesCfa as Donnees).cfaId) !== cfaId) throw new HttpsError("failed-precondition", "Ce compte fait déjà partie de l'équipe d'un autre CFA.");
    const role = data.role === "admin" ? "admin" : "charge";
    const batch = db().batch();
    batch.set(db().doc(`cfas/${cfaId}/membres/${uid}`), {role, prenom: s(profil.prenom), nom: s(profil.nom), email, createdAt: horodatage()}, {merge: true});
    batch.set(userRef, {accesCfa: {cfaId, role, cfaNom: s(data.cfaNom)}, onboardingTermine: true}, {merge: true});
    batch.delete(db().doc(`codes/${code}`));
    await batch.commit();
    return {type: "equipe", cfaId};
  }

  if (donnees.consentement !== true) throw new HttpsError("failed-precondition", "Ton accord est nécessaire pour partager ton suivi avec le CFA.");
  if (profil.accesCfa) throw new HttpsError("failed-precondition", "Un compte de l'équipe d'un CFA ne peut pas être rattaché comme apprenti.");
  const actuel = s((profil.cfa as Donnees | undefined)?.cfaId);
  if (actuel && actuel !== cfaId) throw new HttpsError("failed-precondition", "Tu es déjà rattaché à un autre CFA. Retire d'abord ton accord dans tes réglages.");

  const invite = email ? await db().doc(`cfas/${cfaId}/invites/${email}`).get() : null;
  const chargeId = invite?.exists ? s(invite.data()?.chargeId) || null : null;
  const promoId = s(data.promoId) || s(invite?.data()?.promoId);

  const batch = db().batch();
  batch.set(db().doc(`cfas/${cfaId}/apprentis/${uid}`), {
    promoId,
    chargeId,
    rejointLe: horodatage(),
    consentementLe: horodatage(),
    situation: "sansCandidature",
    nonLuCfa: 0,
  }, {merge: true});
  batch.set(userRef, {cfa: {cfaId, cfaNom: s(data.cfaNom), promoId, promoNom: s(data.promoNom), rejointLe: horodatage()}}, {merge: true});
  if (invite?.exists) batch.update(invite.ref, {rejoint: true, uid, rejointLe: horodatage()});
  await batch.commit();

  await copierCandidatures(uid, cfaId);
  await recalculerSuivi(uid);
  const offres = await db().collection(`cfas/${cfaId}/offres`).where("destinataires", "array-contains", uid).get();
  for (const o of offres.docs) await db().doc(`users/${uid}/offres_cfa/${o.id}`).set({...o.data(), cfaId});
  return {type: "apprenti", cfaId};
});

export async function detacherApprenti(uid: string): Promise<void> {
  const userRef = db().doc(`users/${uid}`);
  const user = await userRef.get();
  const cfaId = s((user.data()?.cfa as Donnees | undefined)?.cfaId);
  if (cfaId) {
    await db().recursiveDelete(db().doc(`cfas/${cfaId}/apprentis/${uid}`));
    await db().recursiveDelete(db().doc(`cfas/${cfaId}/fils/${uid}`));
  }
  await db().recursiveDelete(db().collection(`users/${uid}/offres_cfa`));
  if (user.exists) await userRef.update({cfa: admin.firestore.FieldValue.delete()});
}

export const quitterCfa = onCall(async (req) => {
  const uid = uidDe(req);
  await detacherApprenti(uid);
  return {ok: true};
});

export const retirerMembre = onCall(async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const cfaId = s(data.cfaId);
  const cible = s(data.uid);
  await exigerMembre(cfaId, uid, true);
  if (cible === uid) throw new HttpsError("failed-precondition", "Tu ne peux pas te retirer toi-même.");
  await db().doc(`cfas/${cfaId}/membres/${cible}`).delete();
  await db().doc(`users/${cible}`).set({accesCfa: admin.firestore.FieldValue.delete()}, {merge: true});
  const suivis = await db().collection(`cfas/${cfaId}/apprentis`).where("chargeId", "==", cible).get();
  const batch = db().batch();
  suivis.docs.forEach((d) => batch.update(d.ref, {chargeId: null}));
  await batch.commit();
  return {ok: true};
});

export async function quitterEquipe(uid: string): Promise<void> {
  const user = await db().doc(`users/${uid}`).get();
  const cfaId = s((user.data()?.accesCfa as Donnees | undefined)?.cfaId);
  if (!cfaId) return;
  await db().doc(`cfas/${cfaId}/membres/${uid}`).delete();
}

// ---------- Déclencheurs : copie du suivi visible par le CFA ----------

export const syncCandidature = onDocumentWritten("users/{uid}/candidatures/{cid}", async (event) => {
  const {uid, cid} = event.params;
  const cfaId = await rattachementDe(uid);
  if (!cfaId) return;
  const apres = event.data?.after;
  const ref = db().doc(`cfas/${cfaId}/apprentis/${uid}/candidatures/${cid}`);
  if (!apres?.exists) {
    await ref.delete();
    await db().doc(`cfas/${cfaId}/apprentis/${uid}/documents/${cid}`).delete();
  } else {
    const envoye = await apres.ref.collection("documents").doc("cv_envoye").get();
    await ref.set({...candidatureVisible(apres.data() ?? {}), aCvEnvoye: envoye.exists});
  }
  await recalculerSuivi(uid);
});

export const syncCvEnvoye = onDocumentWritten("users/{uid}/candidatures/{cid}/documents/cv_envoye", async (event) => {
  const {uid, cid} = event.params;
  const cfaId = await rattachementDe(uid);
  if (!cfaId) return;
  const apres = event.data?.after;
  if (apres?.exists) {
    const candidature = db().doc(`users/${uid}/candidatures/${cid}`);
    await db().doc(`cfas/${cfaId}/apprentis/${uid}/documents/${cid}`).set(await documentsEnvoyes(candidature, apres.data() ?? {}));
    await db().doc(`cfas/${cfaId}/apprentis/${uid}/candidatures/${cid}`).set({aCvEnvoye: true}, {merge: true});
  } else {
    await db().doc(`cfas/${cfaId}/apprentis/${uid}/documents/${cid}`).delete();
  }
});

export const syncProfil = onDocumentWritten("users/{uid}", async (event) => {
  const avant = event.data?.before.data() ?? {};
  const apres = event.data?.after.data();
  if (!apres) return;
  const champs = ["prenom", "nom", "emailCompte", "telephone", "ville", "titre", "recherches"];
  if (champs.every((k) => JSON.stringify(avant[k]) === JSON.stringify(apres[k]))) return;
  await recalculerSuivi(event.params.uid);
  const acces = apres.accesCfa as Donnees | undefined;
  if (acces?.cfaId && (avant.prenom !== apres.prenom || avant.nom !== apres.nom)) {
    await db().doc(`cfas/${s(acces.cfaId)}/membres/${event.params.uid}`).set({prenom: s(apres.prenom), nom: s(apres.nom)}, {merge: true});
  }
});

// ---------- Messages, annonces, offres ----------

export const surMessage = onDocumentCreated("cfas/{cfaId}/fils/{apprentiUid}/messages/{mid}", async (event) => {
  const {cfaId, apprentiUid} = event.params;
  const m = event.data?.data() ?? {};
  if (m.seed === true) return;
  const deCfa = m.auteur === "cfa";
  const extrait = s(m.texte, 140);
  await db().doc(`cfas/${cfaId}/fils/${apprentiUid}`).set({
    dernierMessage: extrait,
    dernierAuteur: deCfa ? "cfa" : "apprenti",
    derniereActivite: horodatage(),
    nonLuApprenti: deCfa ? admin.firestore.FieldValue.increment(1) : 0,
    nonLuCfa: deCfa ? 0 : admin.firestore.FieldValue.increment(1),
  }, {merge: true});
  if (!deCfa) {
    await db().doc(`cfas/${cfaId}/apprentis/${apprentiUid}`).set({nonLuCfa: admin.firestore.FieldValue.increment(1)}, {merge: true});
  }
  await notifierParEmail(cfaId, apprentiUid, m);
});

/**
 * Notification par email via l'extension Firebase « Trigger Email » (collection `mail`).
 * Inactive tant que la variable EMAILS_ACTIFS n'est pas à "true".
 */
async function notifierParEmail(cfaId: string, apprentiUid: string, m: Donnees): Promise<void> {
  if (process.env.EMAILS_ACTIFS !== "true") return;
  const url = process.env.URL_APP ?? "";
  if (m.auteur === "cfa") {
    const user = await db().doc(`users/${apprentiUid}`).get();
    const email = s(user.data()?.emailCompte);
    if (!email) return;
    await db().collection("mail").add({
      to: email,
      message: {
        subject: `Nouveau message de ${s(m.auteurNom)} sur Jalon`,
        text: `${s(m.auteurNom)} t'a écrit :\n\n${s(m.texte, 4000)}\n\nRéponds depuis Jalon : ${url}/#/mon-cfa`,
      },
    });
  } else {
    const suivi = await db().doc(`cfas/${cfaId}/apprentis/${apprentiUid}`).get();
    const chargeId = s(suivi.data()?.chargeId);
    if (!chargeId) return;
    const membre = await db().doc(`cfas/${cfaId}/membres/${chargeId}`).get();
    const email = s(membre.data()?.email);
    if (!email) return;
    await db().collection("mail").add({
      to: email,
      message: {
        subject: `${s(m.auteurNom)} vous a répondu sur Jalon`,
        text: `${s(m.texte, 4000)}\n\nOuvrir la fiche : ${url}/#/cfa/apprentis/${apprentiUid}`,
      },
    });
  }
}

export const surLecture = onDocumentCreated("cfas/{cfaId}/annonces/{aid}/lectures/{uid}", async (event) => {
  if (event.data?.data()?.seed === true) return;
  await db().doc(`cfas/${event.params.cfaId}/annonces/${event.params.aid}`).update({nbLectures: admin.firestore.FieldValue.increment(1)});
});

export const surAnnonce = onDocumentCreated("cfas/{cfaId}/annonces/{aid}", async (event) => {
  if (process.env.EMAILS_ACTIFS !== "true") return;
  const a = event.data?.data() ?? {};
  if (a.seed === true) return;
  const cibles = Array.isArray(a.cibles) ? (a.cibles as string[]) : [];
  let suivis = db().collection(`cfas/${event.params.cfaId}/apprentis`) as admin.firestore.Query;
  if (cibles.length && !cibles.includes("toutes")) suivis = suivis.where("promoId", "in", cibles.slice(0, 30));
  const snaps = await suivis.get();
  const batch = db().batch();
  snaps.docs.forEach((d) => {
    const email = s(d.data().email);
    if (email) {
      batch.set(db().collection("mail").doc(), {
        to: email,
        message: {subject: s(a.titre, 150), text: `${s(a.texte, 6000)}\n\n${s(a.auteurNom)}, via Jalon`},
      });
    }
  });
  await batch.commit();
});

export const surOffre = onDocumentWritten("cfas/{cfaId}/offres/{oid}", async (event) => {
  const {cfaId, oid} = event.params;
  const avant = (event.data?.before.data()?.destinataires ?? []) as string[];
  const apres = event.data?.after.exists ? ((event.data.after.data()?.destinataires ?? []) as string[]) : [];
  const donnees = event.data?.after.data();
  const batch = db().batch();
  for (const uid of avant.filter((u) => !apres.includes(u))) batch.delete(db().doc(`users/${uid}/offres_cfa/${oid}`));
  if (donnees) {
    for (const uid of apres) batch.set(db().doc(`users/${uid}/offres_cfa/${oid}`), {...donnees, cfaId});
  }
  await batch.commit();
});

export const surSuppressionPromo = onDocumentDeleted("cfas/{cfaId}/promos/{promoId}", async (event) => {
  const code = s(event.data?.data()?.code);
  if (code) await db().doc(`codes/${code}`).delete();
});

/** Email d'invitation envoyé à chaque adresse importée par le CFA. */
export const surInvite = onDocumentCreated("cfas/{cfaId}/invites/{email}", async (event) => {
  if (process.env.EMAILS_ACTIFS !== "true") return;
  const {cfaId} = event.params;
  const invite = event.data?.data() ?? {};
  if (invite.seed === true) return;
  const email = s(invite.email);
  const promoId = s(invite.promoId);
  if (!email || !promoId) return;
  const [cfa, promo] = await Promise.all([db().doc(`cfas/${cfaId}`).get(), db().doc(`cfas/${cfaId}/promos/${promoId}`).get()]);
  const code = s(promo.data()?.code);
  if (!code) return;
  const url = process.env.URL_APP ?? "";
  const nomCfa = s(cfa.data()?.nom);
  await db().collection("mail").add({
    to: email,
    message: {
      subject: `${nomCfa} t'invite à suivre ta recherche sur Jalon`,
      text: `Bonjour,\n\n${nomCfa} utilise Jalon pour accompagner la promo ${s(promo.data()?.nom)} dans sa recherche d'entreprise.\n\n` +
        "Jalon t'aide à analyser les offres, adapter ton CV et ta lettre, et suivre tes candidatures. " +
        "Ton CFA ne voit que l'avancement de tes candidatures, jamais tes notes personnelles, et seulement si tu donnes ton accord.\n\n" +
        `Rejoindre : ${url}/#/rejoindre/${code}\nCode : ${code}\n\nÀ bientôt,\nL'équipe Jalon`,
    },
  });
});
